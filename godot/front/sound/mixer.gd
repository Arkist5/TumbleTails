class_name Mixer
extends Node
## The voices and the buses. It plays one trimmed recording at a time on request, and keeps the
## pile-up under control: a gap per sound, a ceiling per group, and a ceiling overall.

const VOICES := 26
## Most of one group sounding at once. A louder newcomer may replace the quietest.
const GROUPS := {
	&"impact": 9, &"move": 7, &"voice": 4, &"crowd": 2, &"arena": 5, &"ui": 4,
	&"boss": 1, &"cue": 1, &"warning": 3, &"progress": 3,
}
const HEADROOM := 0.62
const FADE := 0.012
const BUSES := {&"Music": &"music", &"Ambience": &"ambience", &"Effects": &"effects", &"Voices": &"voices", &"Announcer": &"announcer"}

class Voice:
	var flat: AudioStreamPlayer
	var placed: AudioStreamPlayer3D
	var group: StringName
	var ends := 0.0
	var loud := 0.0
	var busy := false

var played := 0
var dropped := 0
var heard: Dictionary[String, int] = {}

var _voices: Array[Voice] = []
var _last_at: Dictionary[String, float] = {}
var _now := 0.0
var _later: Array[Array] = []
var _duck := 1.0
var _duck_to := 1.0
var _duck_until := 0.0
var _line_until := 0.0
var _speech := 0.0
var _heat := 0.0
var _heat_to := 0.0
var _shelf: AudioEffectHighShelfFilter
var _muffle: AudioEffectLowPassFilter
var _muffled := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	SoundBank.open()
	_make_buses()
	for index in VOICES:
		var voice := Voice.new()
		voice.flat = AudioStreamPlayer.new()
		voice.placed = AudioStreamPlayer3D.new()
		# Everybody shares one far-away camera, so distance is judged in play(), not here.
		voice.placed.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.placed.panning_strength = 0.75
		voice.placed.max_polyphony = 1
		add_child(voice.flat)
		add_child(voice.placed)
		_voices.append(voice)
	Settings.on_change(apply)
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_linear(0, Settings.volume("master"))
	for bus: StringName in BUSES:
		if bus != &"Music":
			AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), Settings.volume(BUSES[bus]))


## Play one take of a family. `at` places it in the world; leave it out for interface sounds.
## Returns the recording's length, or 0 when it was held back.
func play(family: String, volume := 1.0, group: StringName = &"impact", at := Vector3.INF, pitch := 1.0, gap := 0.05, delay := 0.0) -> float:
	if not SoundBank.has(family):
		return 0.0
	if _now + delay - _last_at.get(family, -9.0) < gap:
		dropped += 1
		return 0.0
	_last_at[family] = _now + delay
	var id := SoundBank.pick(family)
	if delay > 0.0:
		_later.append([_now + delay, id, volume, group, at, pitch])
	else:
		_start(id, volume, group, at, pitch)
	return SoundBank.length(id) / pitch


static func vary(cents := 55.0) -> float:
	return pow(2.0, SoundBank.dice.randf_range(-cents, cents) / 1200.0)


## Pull the music down so a big moment reads.
func duck(depth: float, seconds: float) -> void:
	_duck_to = minf(depth, _duck_to) if _now < _duck_until else depth
	_duck_until = maxf(_duck_until, _now + seconds)


## Make room for a spoken word even when the animals are yelling.
## This envelope is independent of big impacts, and tracks the announcer
## slider. Muting the commentator leaves the rest of the mix alone.
func commentary(seconds: float) -> void:
	_line_until = _now + seconds


func _dialogue(step: float) -> void:
	if _now >= _line_until and _speech == 0.0:
		return
	var target := minf(1., Settings.volume("announcer") / .7) if _now < _line_until else 0.
	_speech = lerpf(_speech, target, 1. - exp(-(43. if _speech < target else 6.) * step))
	if _speech < .001 and target == 0.:
		_speech = 0.
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Voices"), Settings.volume("voices") * (1. - .47 * _speech))
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Effects"), Settings.volume("effects") * (1. - .205 * _speech))


## 0 calm .. 1 the last stretch. This controls colour and loudness. Bed handles tempo.
func heat(amount: float) -> void:
	_heat_to = clampf(amount, 0.0, 1.0)


## Slow motion and the pause menu put the world behind a pillow.
func muffle(on: bool) -> void:
	_muffled = on


func live(group: StringName = &"") -> int:
	return _voices.filter(func(voice: Voice) -> bool: return voice.busy and (group == &"" or voice.group == group)).size()


func _process(delta: float) -> void:
	var step := Tempo.real(delta)
	_now += step
	for entry in _later.duplicate():
		if _now >= entry[0]:
			_later.erase(entry)
			_start(entry[1], entry[2], entry[3], entry[4], entry[5])
	for voice in _voices:
		if not voice.busy:
			continue
		var left := voice.ends - _now
		if left <= 0.0:
			voice.flat.stop()
			voice.placed.stop()
			voice.busy = false
		elif left < FADE * 3.0:
			_set_volume(voice, voice.loud * left / (FADE * 3.0))
	if _now > _duck_until:
		_duck_to = 1.0
	_duck = lerpf(_duck, _duck_to, 1.0 - exp(-(22.0 if _duck_to < _duck else 2.6) * step))
	_heat = lerpf(_heat, _heat_to, 1.0 - exp(-1.2 * step))
	_dialogue(step)
	var level := Settings.volume("music") * .62 * minf(_duck, 1. - .5 * _speech) * (1. + .24 * _heat)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Music"), level)
	_shelf.gain = 1.0 + 0.55 * _heat
	_muffle.cutoff_hz = lerpf(_muffle.cutoff_hz, 750.0 if _muffled else 20000.0, 1.0 - exp(-9.0 * step))


func _start(id: String, volume: float, group: StringName, at: Vector3, pitch: float) -> void:
	var loud := SoundBank.gain(id) * volume * HEADROOM
	var voice := _free_voice(group, loud)
	if voice == null:
		dropped += 1
		return
	voice.group = group
	voice.loud = loud
	voice.ends = _now + SoundBank.length(id) / pitch
	voice.busy = true
	var player: Node = voice.flat if at == Vector3.INF else voice.placed
	player.set(&"stream", SoundBank.stream(id))
	player.set(&"pitch_scale", pitch)
	player.set(&"bus", &"Voices" if group in [&"voice", &"boss"] else &"Effects")
	if at != Vector3.INF:
		voice.placed.global_position = at
	_set_volume(voice, loud)
	player.call(&"play", SoundBank.start(id))
	played += 1
	heard[id] = heard.get(id, 0) + 1


func _free_voice(group: StringName, loud: float) -> Voice:
	var same := _voices.filter(func(voice: Voice) -> bool: return voice.busy and voice.group == group)
	var pool := same if same.size() >= GROUPS.get(group, 6) else _voices
	var weakest: Voice
	for voice: Voice in pool:
		if not voice.busy:
			return voice
		if weakest == null or voice.loud * maxf(0.1, voice.ends - _now) < weakest.loud * maxf(0.1, weakest.ends - _now):
			weakest = voice
	# A group of one is somebody talking: the new line cuts the old one off.
	if weakest.loud > loud * 1.2 and GROUPS.get(group, 6) > 1:
		return null
	weakest.flat.stop()
	weakest.placed.stop()
	return weakest


func _set_volume(voice: Voice, volume: float) -> void:
	voice.flat.volume_linear = volume
	voice.placed.volume_linear = volume


func _make_buses() -> void:
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, &"Master")
	var music := AudioServer.get_bus_index(&"Music")
	if AudioServer.get_bus_effect_count(music) == 0:
		var shelf := AudioEffectHighShelfFilter.new()
		shelf.cutoff_hz = 2600.0
		AudioServer.add_bus_effect(music, shelf)
		var muffler := AudioEffectLowPassFilter.new()
		muffler.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(music, muffler)
	_shelf = AudioServer.get_bus_effect(music, 0)
	_muffle = AudioServer.get_bus_effect(music, 1)
	if AudioServer.get_bus_effect_count(0) == 0:
		var glue := AudioEffectCompressor.new()
		glue.threshold = -14.0
		glue.ratio = 3.5
		glue.attack_us = 4000.0
		glue.release_ms = 180.0
		AudioServer.add_bus_effect(0, glue)
		var wall := AudioEffectHardLimiter.new()
		wall.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, wall)
