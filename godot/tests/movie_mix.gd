extends SceneTree
## Synchronized playback without the microphone, the UI, or the machine's
## output. The dummy audio driver is enough to make a full stereo mix.

var _errors := 0
var _settings: GDScript
var _mix: RefCounted


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var bank := load("res://front/sound/bank.gd") as GDScript
	_settings = load("res://front/app/settings.gd")
	bank.open()
	_mix = load("res://front/replay/movie/clip_mix.gd").new()
	var reaction: RefCounted = load("res://front/replay/cues.gd").new()
	_check(reaction.CONTACT.values().all(func(family: String) -> bool: return bank.has(family)), "all the contact sounds exist")
	_settings.values.master = 10
	_settings.values.effects = 10
	_mix.start(null, 64)
	var max_level := 0
	var samples := 0
	var at := 0
	var peaks := [0, 0, 0]
	for i in 64:
		if i == 10:
			_mix._add("king_catch", 0.7, 1.0, &"effects")
		if i == 33:
			_mix._add("parry", 0.7, 0.83, &"effects")
		if i == 52:
			# Overlap at maximum for headroom.
			for family: String in ["goal", "crowd_goal", "ball_smash", "thud", "bomb_bang"]:
				_mix._add(family, 1.0, 1.0, &"effects")
		var data: PackedByteArray = _mix.frame(i)
		if i < 10 and _peak(data) > 0:
			_check(false, "sound before the cue")
		var loud := _peak(data)
		var section := 0 if i < 33 else (1 if i < 52 else 2)
		peaks[section] = maxi(peaks[section], loud)
		max_level = maxi(max_level, loud)
		samples += data.size() / 4
		at = data.decode_s16(data.size() - 2)
	_check(peaks.min() > 1000, "each cue is audible (catch, parry, goal) %s" % [peaks])
	_check(max_level <= 30000 and max_level > 6000 and at == 0, "strong, clean and ends in silence (peak %d)" % max_level)
	_check(samples == roundi(_mix.rate * 64.0 / 30.0), "two whole channels of exactly the right length")
	_mix.stop()
	_check(_mix._layers.is_empty(), "no more decoders")
	for muted: String in ["master", "voices", "effects", "ambience", "music"]:
		_settings.values = _settings.DEFAULTS.duplicate()
		_settings.values[muted] = 0
		_mix.start(null, 12)
		_mix._add("bomb_bang", 1.0, 1.0, "effects" if muted == "master" else muted)
		_check(_peak(_mix.frame(0)) == 0 and _mix._layers.is_empty(), muted + " mute")
		_mix.stop()
	print("movie_mix: ", "passed" if _errors == 0 else ("%d failed" % _errors))
	quit(1 if _errors else 0)


func _peak(data: PackedByteArray) -> int:
	var n := 0
	for sample in data.size() / 2:
		n = maxi(n, absi(data.decode_s16(sample * 2)))
	return n


func _check(ok: bool, what: String) -> void:
	if not ok:
		_errors += 1
	print("  ok    " if ok else "  FAIL  ", what)
