class_name ClipFile
extends RefCounted
## Small indexed AVI files. Each frame is a complete JPEG followed by
## exactly its part of a stereo PCM soundtrack. No desktop capture,
## executable, network service or machine-specific encoder.

const FPS := 30
const CHANNELS := 2
const STRIDE := 4  # two signed 16-bit samples
const LIMIT := 160 * 1024 * 1024
const RESERVE := 24 * 1024 * 1024

var path := ""
var why := ""
var _work := ""
var _stream: FileAccess
var _sizes: Array[int] = []
var _index := PackedInt32Array()
var _origin := 0
var _size := Vector2i.ZERO
var _rate := 0
var _count := 0
var _biggest := 0
var _bytes := 0
var _planned := 0


static func samples(frames: int, rate: int) -> int:
	return roundi(frames * float(rate) / FPS)


static func directory() -> String:
	var folder := OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
	if folder.is_empty() or folder == "/":
		return ProjectSettings.globalize_path("user://Clips")
	return folder.path_join("Tumble Tails")


## Reserve a new name before the camera rolls. Do not replace any
## earlier movie, even after a power cut or two saves in one second.
func begin(folder: String, picture: Vector2i, rate: int, estimate: int, title := "") -> bool:
	if _stream:
		return false
	path = ""
	why = ""
	_sizes.clear()
	_index.clear()
	_size = picture
	_rate = rate
	_count = 0
	_biggest = 0
	_bytes = 0
	_planned = estimate
	if mini(picture.x, picture.y) < 2 or maxi(picture.x, picture.y) > 4096 or rate < 8000 or rate > 192000 or estimate < 1 or estimate > FPS * 12:
		return fail("Couldn't read the clip")
	if not folder.is_absolute_path() or DirAccess.make_dir_recursive_absolute(folder) != OK:
		return fail("Couldn't open the video folder")
	var dir := DirAccess.open(folder)
	if not dir:
		return fail("Couldn't open the video folder")
	var available := dir.get_space_left()
	var average := int(picture.x * picture.y * 0.26) + STRIDE * samples(1, _rate)
	if available > 0 and available < RESERVE + mini(LIMIT, average * estimate):
		return fail("Free up some space and try again")
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-")
	var base := "Tumble Tails " + stamp
	if title:
		base += " - " + title.validate_filename().strip_edges().left(48)
	for i in 1000:
		var candidate := folder.path_join(base + ("" if i == 0 else " (%d)" % (i + 1)) + ".avi")
		if FileAccess.file_exists(candidate) or FileAccess.file_exists(candidate + ".part") or DirAccess.dir_exists_absolute(candidate):
			continue
		var writer := FileAccess.open(candidate + ".part", FileAccess.WRITE)
		if not writer:
			return fail("Couldn't write to the video folder")
		path = candidate
		_work = candidate + ".part"
		_stream = writer
		_header()
		_origin = _stream.get_position() - 4
		if _stream.get_error() != OK:
			return fail("Couldn't start the clip")
		return true
	return fail("Couldn't find a free clip name")


## An entire packet is handed over at once by the encoder.
func append(jpeg: PackedByteArray, pcm: PackedByteArray) -> bool:
	if not _stream:
		return false
	var needed := STRIDE * (samples(_count + 1, _rate) - samples(_count, _rate))
	if jpeg.size() < 4 or jpeg[0] != 0xff or jpeg[1] != 0xd8 or jpeg[-2] != 0xff or jpeg[-1] != 0xd9 or pcm.size() != needed:
		return fail("Couldn't encode a frame")
	_bytes += jpeg.size() + pcm.size()
	if _bytes > LIMIT or _count >= _planned:
		return fail("Clip too large to save")
	_biggest = maxi(_biggest, jpeg.size())
	_packet("00dc", jpeg)
	_packet("01wb", pcm)
	if _stream.get_error() != OK:
		return fail("Couldn't write the clip")
	_count += 1
	return true


func finish() -> bool:
	if not _stream:
		return false
	if _count < 1:
		return fail("No frames to save")
	_end()  # movi
	_chunk("idx1")
	_stream.store_buffer(_index.to_byte_array())
	_end()
	_end()  # RIFF
	var written := _stream.get_position()
	# All fields are fixed-width. Replace the provisional frame count,
	# buffer sizes and sample count, keeping the two final chunk sizes.
	var movi_size := written - 8 - _index.size() * 4 - _origin
	_stream.seek(0)
	_header()
	_stream.seek(_origin - 4)
	_stream.store_32(movi_size)
	_stream.seek(4)
	_stream.store_32(written - 8)
	_stream.flush()
	if _stream.get_error() != OK or _stream.get_length() != written:
		return fail("Couldn't finish writing the clip")
	_stream.close()
	_stream = null
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path) or DirAccess.rename_absolute(_work, path) != OK:
		return fail("Couldn't save the clip under that name")
	_work = ""
	return true


func fail(reason: String) -> bool:
	why = reason
	cancel()
	return false


func cancel() -> void:
	if _stream:
		_stream.close()
		_stream = null
	if not _work.is_empty():
		DirAccess.remove_absolute(_work)
		_work = ""


func _chunk(label: String, name := "") -> void:
	_stream.store_buffer(label.to_ascii_buffer())
	_sizes.append(_stream.get_position())
	_stream.store_32(0)
	if name:
		_stream.store_buffer(name.to_ascii_buffer())


func _end() -> void:
	var last := _stream.get_position()
	var address: int = _sizes.pop_back()
	_stream.seek(address)
	_stream.store_32(last - address - 4)
	_stream.seek(last)
	if last & 1:
		_stream.store_8(0)


func _packet(label: String, payload: PackedByteArray) -> void:
	var tag := label.to_ascii_buffer()
	_index.append(tag.decode_s32(0))
	_index.append(0x10)  # each frame is seekable
	_index.append(_stream.get_position() - _origin)
	_index.append(payload.size())
	_stream.store_buffer(tag)
	_stream.store_32(payload.size())
	_stream.store_buffer(payload)
	if payload.size() & 1:
		_stream.store_8(0)


func _fields(values: Array[int]) -> void:
	for value in values:
		_stream.store_32(value)


func _header() -> void:
	_sizes.clear()
	var audio_frame := STRIDE * ceili(float(_rate) / FPS)
	_chunk("RIFF", "AVI ")
	_chunk("LIST", "hdrl")
	_chunk("avih")
	_fields([roundi(1000000.0 / FPS), _biggest * FPS + _rate * STRIDE, 0, 0x110,
			_count, 0, 2, maxi(_biggest, audio_frame), _size.x, _size.y, 0, 0, 0, 0])
	_end()
	_chunk("LIST", "strl")
	_chunk("strh")
	_stream.store_buffer("vidsMJPG".to_ascii_buffer())
	_fields([0, 0, 0, 1, FPS, 0, _count, _biggest, -1, 0, 0, _size.x | (_size.y << 16)])
	_end()
	_chunk("strf")
	_fields([40, _size.x, _size.y, 1 | (24 << 16)])
	_stream.store_buffer("MJPG".to_ascii_buffer())
	_fields([_size.x * _size.y * 3, 0, 0, 0, 0])
	_end()
	_end()
	_chunk("LIST", "strl")
	_chunk("strh")
	_stream.store_buffer("auds".to_ascii_buffer())
	_fields([0, 0, 0, 0, STRIDE, _rate * STRIDE, 0, samples(_count, _rate), audio_frame, -1, STRIDE, 0, 0])
	_end()
	_chunk("strf")
	_fields([1 | (CHANNELS << 16), _rate, _rate * STRIDE, STRIDE | (16 << 16)])
	_end()
	_end()
	_end()
	_chunk("LIST", "movi")
