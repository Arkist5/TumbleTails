class_name SoundBank
## Every recording in audio/, by family. "bonk" plays bonk_1 or bonk_2, never the same twice running.

const FOLDER := "res://audio/"

static var info: Dictionary = {}
static var _takes: Dictionary[String, Array] = {}
static var _last: Dictionary[String, String] = {}
static var _streams: Dictionary[String, AudioStream] = {}
## A new cymbal crash should never change the next bot's choice of target.
static var dice := RandomNumberGenerator.new()


static func open() -> void:
	if not info.is_empty():
		return
	info = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "sounds.json"))
	var numbered := RegEx.create_from_string("^(.+)_(\\d)$")
	for id: String in info:
		# Recordings are mp3, the ones art/audio/make_sounds.py computes are wav.
		var path := FOLDER + id + (".mp3" if ResourceLoader.exists(FOLDER + id + ".mp3") else ".wav")
		if not ResourceLoader.exists(path):
			continue
		_streams[id] = load(path)
		var found := numbered.search(id) if not id.begins_with("say_") else null
		var family := found.get_string(1) if found else id
		_takes.get_or_add(family, []).append(id)


static func has(family: String) -> bool:
	return _takes.has(family)


static func pick(family: String) -> String:
	var takes: Array = _takes.get(family, [])
	if takes.is_empty():
		return ""
	var id: String = takes[dice.randi_range(0, takes.size() - 1)]
	if takes.size() > 1 and id == _last.get(family, ""):
		id = takes[(takes.find(id) + 1) % takes.size()]
	_last[family] = id
	return id


static func stream(id: String) -> AudioStream:
	return _streams.get(id)


static func gain(id: String) -> float:
	return info[id].gain


static func start(id: String) -> float:
	return info[id].start


static func length(id: String) -> float:
	return info[id].end - info[id].start


## Where a tune begins the first time. After that it loops between start and end.
static func opening(id: String) -> float:
	return info[id].get("opening", info[id].start)
