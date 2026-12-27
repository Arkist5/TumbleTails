extends RefCounted
## The photo is taken at the resolution of the real viewport. Use the
## central 16:9 card even on an ultrawide screen or a tall window.
## Only the readback touches the viewport. Printing runs on a worker.

var folder := ""
var path := ""
var why := ""
var _worker: Thread


static func directory() -> String:
	var here := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if here.is_empty() or here=="/":
		return ProjectSettings.globalize_path("user://Photos")
	return here.path_join("Tumble Tails")


static func crop(size: Vector2i) -> Rect2i:
	var unit := mini(size.x / 16, size.y / 9)
	var paper := Vector2i(16,9)*unit
	return Rect2i((size-paper)/2,paper)


func start(image: Image) -> bool:
	if _worker:
		return false
	path = ""
	why = ""
	if not image or image.is_empty() or mini(image.get_width(),image.get_height())<48:
		why = "Couldn’t read the picture"
		return false
	var here := directory() if folder.is_empty() else folder
	var date := Time.get_datetime_string_from_system(false,true).replace(":","-")
	_worker = Thread.new()
	if _worker.start(_print.bind(image,here,date),Thread.PRIORITY_LOW) != OK:
		_worker = null
		why = "Couldn’t start the print"
		return false
	return true


func pending() -> bool:
	return _worker != null


func ready() -> bool:
	return _worker and not _worker.is_alive()


func collect() -> void:
	if not _worker:
		return
	var report: Dictionary = _worker.wait_to_finish()
	_worker = null
	path = report.get("path","")
	why = report.get("why","")


static func _print(image: Image, here: String, stamp: String) -> Dictionary:
	if not here.is_absolute_path() or DirAccess.make_dir_recursive_absolute(here) != OK:
		return {why="Couldn’t open the photo folder"}
	var dir := DirAccess.open(here)
	if not dir:
		return {why="Couldn’t open the photo folder"}
	var bounds := crop(image.get_size())
	var left := dir.get_space_left()
	if left>0 and left<bounds.get_area()*4+8388608:
		return {why="Make some space for your photos"}
	var photo := image.get_region(bounds)
	photo.convert(Image.FORMAT_RGB8)
	# Keep a partially written photo out of the album. Check both
	# names, even if a previous attempt ended partway through.
	for n in 1000:
		var suffix := " (%d)"%(n+1) if n else ""
		var name := here.path_join("Tumble Tails "+stamp+suffix+".png")
		var work := name+".part"
		if FileAccess.file_exists(name) or FileAccess.file_exists(work) or dir.dir_exists(name) or dir.dir_exists(work):
			continue
		var stream := FileAccess.open(work,FileAccess.WRITE)
		if not stream:
			return {why="Couldn’t write to the photo folder"}
		var bytes := photo.save_png_to_buffer()
		stream.store_buffer(bytes)
		stream.flush()
		var written := stream.get_error()==OK and not bytes.is_empty() and stream.get_position()==bytes.size()
		stream.close()
		if written and not FileAccess.file_exists(name) and DirAccess.rename_absolute(work,name)==OK:
			return {path=name}
		DirAccess.remove_absolute(work)
		return {why="Couldn’t finish the postcard"}
	return {why="Couldn’t find a free photo name"}
