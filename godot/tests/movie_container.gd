extends SceneTree
## Encode a tiny seekable test pattern without a GPU. Verify the packet
## offsets and sample counts independently, including a rate that does not
## divide evenly into 30 frames. Try cancelling and losing a name first.
const Writer := preload("res://front/replay/movie/clip_file.gd")
const SIZE := Vector2i(224, 126)
const LENGTH := 46
var errors := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	var folder := out if out else ProjectSettings.globalize_path("user://clips_%d" % Time.get_ticks_usec())
	var writer := Writer.new()
	_check(not writer.begin("relative", SIZE, 44100, 30), "no relative destination")
	_check(not writer.begin(folder, Vector2i.ZERO, 44100, 30), "reject an empty screen")
	_check(not writer.begin(folder, SIZE, 0, 30), "reject an invalid sound rate")
	_check(writer.begin(folder, SIZE, 44100, 10), "reserve a free name")
	var path := writer.path
	writer.cancel()
	_check(not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".part"), "cancel leaves no movie")
	_check(writer.begin(folder, SIZE, 44100, 10), "another try")
	path = writer.path
	_check(not writer.append(PackedByteArray(), PackedByteArray()) and not FileAccess.file_exists(path + ".part"), "discard broken data")
	var bars := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	bars.fill(Color("9c002c"))
	var jpeg := bars.save_jpg_to_buffer(0.9)
	var silence := PackedByteArray()
	silence.resize(44100 * 4 / Writer.FPS)
	_check(writer.begin(folder, SIZE, 44100, 10, "Trouble / : \\ with a name?"), "safe name")
	path = writer.path
	_check(writer.append(jpeg, silence), "first packet")
	var other := FileAccess.open(path, FileAccess.WRITE)
	other.store_string("another movie")
	other.close()
	_check(not writer.finish() and FileAccess.get_file_as_string(path) == "another movie" and not FileAccess.file_exists(path + ".part"), "protect an existing movie")
	DirAccess.remove_absolute(path)
	for rate: int in [44100, 48000, 32000]:
		if not writer.begin(folder, SIZE, rate, LENGTH, "test %d" % rate):
			_check(false, writer.why)
			continue
		for i in LENGTH:
			var red := i < 20
			bars.fill(Color("dd0022") if red else Color("1055cb"))
			bars.fill_rect(Rect2i(4 * i, 8, 23, 110), Color("ffea4b"))
			jpeg = bars.save_jpg_to_buffer(0.92)
			var before := roundi(float(i) * rate / 30.0)
			var until := roundi(float(i + 1) * rate / 30.0)
			var pcm := PackedByteArray()
			pcm.resize(4 * (until - before))
			for s in until - before:
				var wave := roundi(12000.0 * sin(TAU * (440.0 if red else 220.0) * (before + s) / rate))
				pcm.encode_s16(s * 4, wave)
				pcm.encode_s16(s * 4 + 2, -wave)
			if not writer.append(jpeg, pcm):
				_check(false, writer.why)
				break
		if writer.finish():
			print("FILE ", writer.path)
			_validate(writer.path, rate)
			if not out:
				DirAccess.remove_absolute(writer.path)
		else:
			_check(false, writer.why)
	if not out:
		DirAccess.remove_absolute(folder)
	print("movie_container: ", "passed" if errors == 0 else ("%d failed" % errors))
	quit(1 if errors else 0)


func _validate(path: String, rate: int) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	var index := bytes.size() - LENGTH * 32 - 8
	_check(bytes.decode_u32(4) == bytes.size() - 8 and bytes.slice(8, 12).get_string_from_ascii() == "AVI ", "whole file")
	_check(bytes.decode_u32(48) == LENGTH and bytes.decode_u32(56) == 2 and bytes.decode_u32(64) == SIZE.x and bytes.decode_u32(68) == SIZE.y, "stream count, picture size, frames")
	_check(bytes.slice(index, index + 4).get_string_from_ascii() == "idx1" and bytes.decode_u32(index + 4) == LENGTH * 32, "index")
	var start := 320
	_check(bytes.slice(start, start + 4).get_string_from_ascii() == "movi" and start + bytes.decode_u32(start - 4) == index, "precise end of data")
	var offset := start + 4
	var audio_length := 0
	for chunk in 2 * LENGTH:
		var item := index + 8 + chunk * 16
		var size := bytes.decode_u32(item + 12)
		var valid := offset == start + bytes.decode_u32(item + 8) and bytes.decode_u32(offset + 4) == size
		valid = valid and bytes.decode_u32(item) == bytes.decode_u32(offset) and bytes.decode_u32(item + 4) == 16
		if chunk % 2 == 1:
			audio_length += size
		else:
			valid = valid and bytes.decode_u16(offset + 8) == 0xd8ff and bytes.decode_u16(offset + size + 6) == 0xd9ff
		if not valid:
			_check(false, "packet %d" % chunk)
			return
		offset += size + (size & 1) + 8
	_check(offset == index and audio_length == 4 * roundi(float(rate) * LENGTH / 30.0), "seek to any frame, exact duration at %d Hz" % rate)


func _check(ok: bool, name: String) -> void:
	if not ok:
		errors += 1
	print("  ok    " if ok else "  FAIL  ", name)
