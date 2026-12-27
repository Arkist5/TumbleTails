extends RefCounted
## Pass radio=<empty folder> to a film using --audio-driver Dummy --max-fps 60
## instead of --fixed-fps. Only the game's own output bus. Also produces a
## timecode log so a buried warning or interrupted line is easy to find.

var kit: RefCounted
var stream: AudioEffectRecord
var events: Array = []
var folder := ""
var slot := -1
var start := 0
var track := ""
var calls := 0
var played := 0
var heard: Dictionary = {}
var tracks: Dictionary[int, AudioEffectRecord] = {}
var levels: Array = []
var _next := .0


func listen(driver: RefCounted) -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("radio="):
			folder = word.trim_prefix("radio=")
	if not folder:
		return
	kit = driver
	var ok := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if ok != OK or FileAccess.file_exists(folder.path_join("game.wav")):
		kit.check(false, "Choose a fresh writable folder for radio=")
		return
	var bus := (kit.tree as SceneTree).root.get_node("Bus")
	bus.mode_moment.connect(_note)
	bus.arena_moment.connect(_note)
	kit.tree.process_frame.connect(_log)
	stream = AudioEffectRecord.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	slot = AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,stream)
	if "stems" in OS.get_cmdline_user_args():
		for index in range(1, AudioServer.bus_count):
			var stem := AudioEffectRecord.new()
			stem.format = AudioStreamWAV.FORMAT_16_BITS
			AudioServer.add_bus_effect(index,stem)
			tracks[index] = stem
			stem.set_recording_active(true)
		var names := ["seconds"]
		for i in AudioServer.bus_count:
			names.append(String(AudioServer.get_bus_name(i)))
		levels.push_back(names)
	start = Time.get_ticks_msec()
	stream.set_recording_active(true)


func _time() -> float:
	return (Time.get_ticks_msec()-start)*.001


func _note(id: StringName, _at: Vector3, force: float) -> void:
	events.append([_time(),"event",id,snappedf(force,.01)])


func _log() -> void:
	var sound: Node = kit.main.sound
	if tracks and _time() >= _next:
		_next = _time() + .04
		var row := [_time()]
		for i in AudioServer.bus_count:
			var peak := maxf(AudioServer.get_bus_peak_volume_left_db(i,0),AudioServer.get_bus_peak_volume_right_db(i,0))
			row.append([snappedf(peak,.01),snappedf(AudioServer.get_bus_volume_linear(i),.0001)])
		levels.push_back(row)
	if track!=sound.music.track:
		track = sound.music.track
		events.append([_time(),"score",track])
	while calls<sound.announcer.said.size():
		events.append([_time(),"say",sound.announcer.said[calls]])
		calls+=1
	if played==sound.mixer.played:
		return
	played = sound.mixer.played
	for id: String in sound.mixer.heard:
		if heard.get(id,0)!=sound.mixer.heard[id]:
			heard[id] = sound.mixer.heard[id]
			events.append([_time(),"play",id])


func close() -> void:
	if not stream:
		return
	var length := _time()
	_log()
	stream.set_recording_active(false)
	kit.tree.process_frame.disconnect(_log)
	var bus := (kit.tree as SceneTree).root.get_node("Bus")
	bus.mode_moment.disconnect(_note)
	bus.arena_moment.disconnect(_note)
	var recording := stream.get_recording()
	AudioServer.remove_bus_effect(0,slot)
	for index: int in tracks:
		tracks[index].set_recording_active(false)
	for index: int in tracks:
		var path := folder.path_join(String(AudioServer.get_bus_name(index))+".wav")
		var take := tracks[index].get_recording()
		kit.check(take and take.save_to_wav(path)==OK,"recorded "+path.get_file())
		AudioServer.remove_bus_effect(index,AudioServer.get_bus_effect_count(index)-1)
	if levels:
		var meter := FileAccess.open(folder.path_join("levels.json"),FileAccess.WRITE)
		meter.store_string(JSON.stringify(levels))
		meter.close()
	tracks.clear()
	kit.check(recording and absf(recording.get_length()-length)<maxf(.55,.06*length),"game mix follows the wall clock")
	if recording:
		kit.check(recording.save_to_wav(folder.path_join("game.wav"))==OK,"recorded game mix")
		print("Radio %.2f s in %.2f s. %d sounds, %d lines, %d interruptions."%[recording.get_length(),length,played,calls,kit.main.sound.announcer.cut])
	var log := FileAccess.open(folder.path_join("events.json"),FileAccess.WRITE)
	if log:
		log.store_string(JSON.stringify(events))
		log.close()
	else:
		kit.check(false,"writable timecode log")
	stream = null
