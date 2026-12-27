class_name ClipMix
extends RefCounted
## Offline stereo. A frame always receives exactly its own samples,
## even if the GPU takes longer than 1/30 s. Only the scoring play and
## the sounds of its arena go into the file. Respect muted channels.

class Layer:
	var player: AudioStreamPlayback
	var pitch: float
	var gain: float
	var left: int

var rate := 0
var length := 0
var _layers: Array[Layer] = []
# Recorded clips play on their own outside the game's master limiter.
# Bring the isolated mix up to listening level before rounding peaks.
const LEVEL := 1.85

var _master := 1.0
var _fade := 0.0


func start(stage: Arena, frames: int, score_track := "") -> void:
	stop()
	rate = roundi(AudioServer.get_mix_rate())
	length = ClipFile.samples(frames, rate)
	_master = Settings.volume("master")
	_fade = float(rate) * 0.22
	if stage:
		_add(score_track if score_track else stage.music, 0.29, 1.0, &"music")
		_add(stage.ambience, 0.19, 1.0, &"ambience")


func stop() -> void:
	for layer in _layers:
		layer.player.stop()
	_layers.clear()


func play(note: ReplayCues.Note) -> void:
	_add(note.family, note.volume, note.pitch, &"voices" if note.bus == &"voice" else &"effects")


func _add(family: String, volume: float, pitch: float, group: StringName) -> void:
	if not family or not SoundBank.has(family):
		return
	var level := volume * Settings.volume(group) * _master
	if level <= 0.0:
		return
	var id := SoundBank.pick(family)
	var layer := Layer.new()
	layer.player = SoundBank.stream(id).instantiate_playback()
	if not layer.player:
		return
	layer.pitch = pitch
	layer.gain = SoundBank.gain(id) * level * LEVEL
	layer.left = ceili(SoundBank.length(id) * rate / pitch)
	layer.player.start(SoundBank.start(id))
	_layers.append(layer)


func frame(index: int) -> PackedByteArray:
	var first := ClipFile.samples(index, rate)
	var size := ClipFile.samples(index + 1, rate) - first
	var mixed := PackedVector2Array()
	mixed.resize(size)
	var smooth := float(rate) * 0.024
	for voice in range(_layers.size() - 1, -1, -1):
		var layer := _layers[voice]
		var portion := mini(layer.left, size)
		var data := layer.player.mix_audio(layer.pitch, portion)
		for i in mini(portion, data.size()):
			var blend := minf(1.0, (layer.left - i) / smooth)
			mixed[i] += data[i] * (layer.gain * blend)
		layer.left -= portion
		if layer.left <= 0 or data.size() < portion:
			layer.player.stop()
			_layers.remove_at(voice)
	var pcm := PackedByteArray()
	pcm.resize(ClipFile.STRIDE * size)
	for i in size:
		var at := first + i
		var gain := minf(1.0, minf(at / smooth, (length - at - 1) / _fade))
		# Round off the rare overlap of an impact and a loud voice.
		var sample := mixed[i]
		pcm.encode_s16(i * 4, roundi(30000.0 * gain * tanh(sample.x)))
		pcm.encode_s16(i * 4 + 2, roundi(30000.0 * gain * tanh(sample.y)))
	return pcm
