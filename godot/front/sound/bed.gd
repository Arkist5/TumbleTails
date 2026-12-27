class_name Bed
extends Node
## One looping layer, music or ambience. Follow the sound card, which
## keeps playing through a long first draw or a low frame rate.

const FADE := 0.9
## A third deck can catch a request in the middle of another transition.
const DECKS := 3

var bus: StringName
var track := ""

var _players: Array[AudioStreamPlayer] = []
var _levels: Array[float] = []
var _from: Array[float] = []
var _gains: Array[float] = []
var _on := 0
var _handover := 0.0
var _fade := FADE
var _blend := 1.0
var _rate := 1.0


## In the last minute of a siege the whole band speeds up.
func speed(rate: float) -> void:
	rate = clampf(rate, 0.75, 1.25)
	if is_equal_approx(_rate, rate):
		return
	_rate = rate
	for player in _players:
		player.pitch_scale = rate


func _init(on_bus: StringName) -> void:
	bus = on_bus
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	for index in DECKS:
		var player := AudioStreamPlayer.new()
		player.bus = bus
		player.volume_linear = 0.0
		add_child(player)
		_players.append(player)
		_levels.append(0.0)
		_gains.append(1.0)


func play(id: String) -> void:
	if id == track:
		return
	speed(1.0)
	track = id if SoundBank.stream(id) else ""
	if not track:
		_transition(FADE)
		return
	var fade := minf(FADE, SoundBank.length(track) / 4.0)
	_handover = SoundBank.start(track) + SoundBank.length(track) - fade
	# Came straight back from another page. Keep the part of the tune
	# that is still audible rather than starting at the first bar.
	for i in DECKS:
		var deck := _players[i]
		if deck.playing and deck.stream == SoundBank.stream(track) and deck.get_playback_position() < _handover:
			_on = i
			_transition(fade)
			return
	_begin(SoundBank.opening(track), fade)


func _begin(offset: float, duration: float) -> void:
	_on = _levels.find(_levels.min())
	var deck := _players[_on]
	_levels[_on] = 0.0
	_gains[_on] = SoundBank.gain(track)
	deck.volume_linear = 0.0
	deck.stream = SoundBank.stream(track)
	deck.play(offset)
	_transition(duration)


func _transition(duration: float) -> void:
	_from.assign(_levels)
	_blend = 0.0
	_fade = maxf(0.035, duration)


func _loop() -> void:
	var deck := _players[_on]
	var fade := minf(FADE, SoundBank.length(track) / 4.0)
	if not deck.playing:
		# Even a stall longer than the entire overlap cannot strand a bed.
		_begin(SoundBank.start(track), 0.08)
	elif deck.get_playback_position() >= _handover:
		# Hold still between measuring and starting. If we got here 16 ms
		# into the next bar, the new deck needs to be 16 ms in as well.
		AudioServer.lock()
		var late := clampf(deck.get_playback_position() - _handover, 0.0, fade)
		_begin(SoundBank.start(track) + late, fade - late)
		AudioServer.unlock()


## Beats since the recording began, for things that dance. Below zero when there is nothing to dance to.
func beat() -> float:
	var bpm: float = SoundBank.info[track].get("bpm", 0.0) if track else 0.0
	if bpm <= 0.0 or not _players[_on].playing:
		return -1.0
	var heard := _players[_on].get_playback_position() + (AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()) * _rate
	return maxf(0.0, heard) * bpm / 60.0


func _process(delta: float) -> void:
	if track:
		_loop()
	if _blend >= 1.0:
		return
	_blend = minf(1.0, _blend + Tempo.real(delta) * _rate / _fade)
	var out := cos(_blend * PI * 0.5) if _blend < 1.0 else 0.0
	var into := sin(_blend * PI * 0.5)
	var power := 0.0
	for i in DECKS:
		_levels[i] = _from[i] * out + (into if track and i == _on else 0.0)
		power += _levels[i] * _levels[i]
	# A reversed fade has the same deck on both sides. Keep the power
	# level even then, and each take's own gain until the very end.
	var trim := 1.0 / sqrt(maxf(1.0, power))
	for i in DECKS:
		_levels[i] *= trim
		_players[i].volume_linear = _levels[i] * _gains[i] * 0.7
		if _levels[i] <= 0.0 and _players[i].playing:
			_players[i].stop()
