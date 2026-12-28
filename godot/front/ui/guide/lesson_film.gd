extends VideoStreamPlayer
## Only the open lesson holds a decoder. A film contains no sound. Its
## frame number drives the button lights even if the viewer pauses it.

const BASE := "res://front/practice/films/"
const FILM_SIZE := Vector2(704,396)
const RATE := 30.

var index := -1
var shots: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand = true
	loop = true
	volume_db = -80.
	size = FILM_SIZE
	hide()


func choose(take: int) -> void:
	if take == index:
		return
	if index>=0:
		stop()
		stream = null
		hide()
	index = take
	if take < 0:
		return
	if shots.is_empty():
		shots = JSON.parse_string(FileAccess.get_file_as_string(BASE+"moves.json"))
	var movie := BASE+"move_%d.ogv"%take
	if not ResourceLoader.exists(movie):
		return
	stream = load(movie) as VideoStream
	if not stream:
		return
	paused = false
	show()
	play()


func toggle() -> void:
	if visible and stream:
		paused = not paused


func frame() -> int:
	return roundi(maxf(.0,stream_position)*RATE) if stream else 0


func spans() -> Array:
	return shots[index].spans if index>=0 and index<shots.size() else []


func length_frames() -> int:
	return int(shots[index].frames) if index>=0 and index<shots.size() else 0


func mark() -> int:
	return int(shots[index].landed) if index>=0 and index<shots.size() else -1


func action_name(i: int) -> String:
	match index:
		0: return "First tap" if i==0 else "Second tap"
		1: return "Hold"
		2: return "Run" if i==0 else "Kick"
		3: return "Hold" if i==0 else "Throw"
		_: return "Block"
