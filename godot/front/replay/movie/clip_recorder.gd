class_name ClipRecorder
extends RefCounted
## Replay once onto a 30 Hz timeline. Read back only on request while
## the match is safely parked on its podium. One worker receives bounded
## snapshots and writes independent JPEG frames with the game's own mix.

const BAR := 70
const MAX_SIZE := Vector2i(1920, 1080)
const QUEUE := 2
const SHADE := Color("0b101e")

var name := ""
var why := ""
var size := Vector2i.ZERO
var frames := 0
var requested := 0
var peak_queue := 0
var active := false
var _movie := ClipFile.new()
var _mix := ClipMix.new()
var _player: Replay
var _clip: ReplayCut
var _was_at := 0.0
var _was_paused := false
var _was_done := false
var _times := PackedFloat64Array()
var _port: Viewport
var _source_size := Vector2i.ZERO
var _bar_pixels := 0
var _waiting := false
var _pcm := PackedByteArray()
var _worker := Thread.new()
var _lock := Mutex.new()
var _wake := Semaphore.new()
var _queue: Array[Array] = []
var _stop := false


func start(player: Replay, folder: String) -> bool:
	if active or not player.cut:
		return false
	_port = player.get_viewport()
	if DisplayServer.get_name() == "headless" or not _port or not _port.get_texture():
		why = "A game window is needed to save a clip"
		return false
	_source_size = _resolution()
	if mini(_source_size.x, _source_size.y) < 120:
		why = "Make the window larger to save a clip"
		return false
	var factor := minf(1.0, minf(float(MAX_SIZE.x) / _source_size.x, float(MAX_SIZE.y) / _source_size.y))
	size = Vector2i(floori(factor * _source_size.x) & ~1, floori(factor * _source_size.y) & ~1)
	_bar_pixels = ceili(size.y * (BAR + 4.0) / _port.get_visible_rect().size.y)
	_times = player.frame_times(ClipFile.FPS)
	frames = _times.size()
	_mix.start(player.cut.stage, frames, player.moment.score_track)
	if not _movie.begin(folder, size, _mix.rate, frames, player.moment.caption):
		why = _movie.why
		_mix.stop()
		return false
	if _worker.start(_encode, Thread.PRIORITY_LOW) != OK:
		why = "Couldn't start recording"
		_movie.cancel()
		_mix.stop()
		return false
	active = true
	_player = player
	_clip = player.cut
	_was_at = player._at
	_was_paused = player.frozen
	_was_done = player.ended
	player.cues.record = _mix.play
	player.play_cut(_clip)
	player.frozen = true
	return true


## With canvas stretch the texture advertises a logical design size.
## Its image comes back in physical pixels, including at 720p and 4K.
func _resolution() -> Vector2i:
	return (_port as Window).size if _port is Window else Vector2i(_port.get_texture().get_size())


func progress() -> float:
	return minf(1.0, requested / float(maxi(1, frames)))


## True when the UI can go back to the selected clip.
func advance() -> bool:
	if not active:
		return true
	if not _worker.is_alive():
		return _end(false, true)
	if not is_instance_valid(_player) or _player.cut != _clip or not is_instance_valid(_port):
		return _end(true, false)
	if _waiting or requested == frames:
		return false
	_lock.lock()
	var full := _queue.size() >= QUEUE
	_lock.unlock()
	if full:
		return false
	_player.print_frame(_times[requested])
	_pcm = _mix.frame(requested)
	_waiting = true
	RenderingServer.frame_post_draw.connect(_capture, CONNECT_ONE_SHOT)
	return false


func _capture() -> void:
	_waiting = false
	if not active:
		return
	var stream := _port.get_texture() if is_instance_valid(_port) else null
	if not stream or _resolution() != _source_size:
		why = "Window changed size. Try again"
		_halt()
		return
	var picture := stream.get_image()
	if not picture or picture.is_empty() or picture.get_size() != _source_size:
		why = "Couldn't read the picture"
		_halt()
		return
	_lock.lock()
	if not _stop:
		_queue.append([picture, _pcm])
		peak_queue = maxi(peak_queue, _queue.size())
		requested += 1
	_lock.unlock()
	_wake.post()


## The worker owns each image after handoff. It never touches the
## scene or the audio server. At most two more pictures can queue.
func _encode() -> void:
	for i in frames:
		_wake.wait()
		_lock.lock()
		if _stop:
			_lock.unlock()
			return
		var job: Array = _queue.pop_front()
		_lock.unlock()
		var image: Image = job[0]
		if image.get_size() != size:
			image.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		# Only the user watching the process sees the progress strip.
		image.fill_rect(Rect2i(0, 0, size.x, _bar_pixels), SHADE)
		image.fill_rect(Rect2i(0, size.y - _bar_pixels, size.x, _bar_pixels), SHADE)
		var jpeg := image.save_jpg_to_buffer(0.90)
		if not _movie.append(jpeg, job[1]):
			return


func _halt() -> void:
	_lock.lock()
	_stop = true
	_lock.unlock()
	_wake.post()


func cancel(resume := true) -> void:
	if active:
		_end(true, resume)


func _end(cancelled: bool, resume: bool) -> bool:
	active = false
	if RenderingServer.frame_post_draw.is_connected(_capture):
		RenderingServer.frame_post_draw.disconnect(_capture)
	_halt()
	_worker.wait_to_finish()
	_queue.clear()
	_mix.stop()
	if cancelled or why or _movie.why or requested != frames:
		_movie.cancel()
		if not why:
			why = _movie.why if _movie.why else "Clip cancelled"
	elif _movie.finish():
		name = _movie.path
	else:
		why = _movie.why
	if is_instance_valid(_player):
		_player.cues.record = Callable()
		if resume and _player.cut == _clip and is_instance_valid(_clip):
			_player.return_to(_clip, _was_at, _was_paused or not name.is_empty(), _was_done)
	return true
