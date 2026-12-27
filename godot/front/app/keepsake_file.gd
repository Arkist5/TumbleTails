class_name KeepsakeFile
extends RefCounted
## A small, local, versioned JSON save beside the current settings file.
## Keep the last verified copy until the next one has survived a read back.
## Neither a future game nor a second running copy may lose progress here.

const LIMIT := 262144
const VERSION := 1
const BIGGEST := 999999999
const COPIES := ["", ".new", ".prev"]

var path := ""
var revision := 0
var read_only := false
var recovered := false
var write_failed := false

var _check: Callable
var _latest := ""
var _format := ""


func _init(name: String, check: Callable) -> void:
	_format = name
	path = ProjectSettings.globalize_path(Settings.file.get_basename() + "_" + name + ".json")
	_check = check


static func whole(n: Variant, biggest := BIGGEST) -> bool:
	return (n is float or n is int) and n >= 0 and n <= biggest and float(n) == floorf(float(n))


## JSON.parse_string logs to the game console for a malformed save. Use
## a parser instance so a power interruption can be recovered quietly.
func _copy(suffix: String) -> Dictionary:
	var source := FileAccess.open(path + suffix, FileAccess.READ)
	if not source or source.get_length() > LIMIT or source.get_length() == 0:
		return {}
	var parser := JSON.new()
	if parser.parse(source.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	var record: Dictionary = parser.data
	if record.get("format") != _format or not whole(record.get("version")):
		return {}
	if int(record.version) > VERSION:
		read_only = true
	if int(record.version) != VERSION or not whole(record.get("revision")) or record.revision < 1:
		return {}
	if not record.get("data") is Dictionary or not _check.call(record.data):
		return {}
	return record


func _scan() -> Dictionary:
	var best := {}
	var found := false
	_latest = ""
	for suffix: String in COPIES:
		if FileAccess.file_exists(path + suffix):
			found = found or suffix != ".new"
			var copy := _copy(suffix)
			if copy and (not best or copy.revision > best.revision):
				_latest = suffix
				best = copy
	if found and not best:
		# Do not overwrite a broken primary that might still be repairable.
		read_only = true
	return best


func load_data() -> Dictionary:
	var latest := _scan()
	revision = int(latest.get("revision", 0))
	recovered = _latest != ""
	return latest.get("data", {})


func save(data: Dictionary) -> bool:
	if read_only or Bench.wanted():
		return false
	write_failed = not _save(data)
	return not write_failed


func _save(data: Dictionary) -> bool:
	var latest := _scan()
	if int(latest.get("revision", 0)) != revision or revision >= BIGGEST or read_only:
		read_only = true
		return false
	if not _check.call(data):
		return false
	# If a crash left a complete new file, make it the primary before
	# touching that staging path again. Preserve a good previous copy.
	if _latest == ".new":
		if not _promote():
			return false
		_latest = ""
	var next := path + ".new"
	var file := FileAccess.open(next, FileAccess.WRITE)
	if not file:
		return false
	var text := JSON.stringify({format = _format, version = VERSION, revision = revision + 1, data = data})
	var written := file.store_string(text)
	file.close()
	var verified := _copy(".new")
	if not written or not verified or int(verified.revision) != revision + 1:
		return false
	if not _promote():
		# A complete .new will still be picked up on the next launch.
		revision += 1
		return false
	recovered = false
	revision += 1
	return true


func _promote() -> bool:
	var primary := _copy("")
	if primary and primary.revision >= _copy(".prev").get("revision", 0):
		if DirAccess.rename_absolute(path, path + ".prev") != OK:
			return false
	return DirAccess.rename_absolute(path + ".new", path) == OK
