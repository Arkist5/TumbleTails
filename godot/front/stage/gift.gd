class_name Gift
extends Node3D
## The present after a match: it drops in, can hardly wait, pops open and holds up what was inside.

## Seconds after the podium appears.
const DROPS := 1.3
const LANDS := 1.62
const OPENS := 2.75
const SIZE := 0.85
const SHOWN_AT := 1.2

var piece: StringName
var effects: Effects

var _box: Node3D
var _lid: Node3D
var _prize := Node3D.new()
var _lid_home := Vector3.ZERO
var _clock := 0.0
var _opened := false


func _init(what: StringName) -> void:
	piece = what
	var model := Wardrobe.model(&"gift")
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	_box = model
	_lid = model.find_child("lid*", true, false)
	_lid_home = _lid.position
	var inside := Wardrobe.model(piece)
	var bounds := _bounds(inside)
	inside.position = -bounds.get_center()
	_prize.add_child(inside)
	add_child(_prize)
	_prize.scale = Vector3.ONE * 0.01
	# Things for the back look best from behind.
	_prize.rotation.y = PI if Wardrobe.PIECES[piece].slot == &"back" else 0.0
	_prize.set_meta(&"full", 1.05 / maxf(bounds.get_longest_axis_size(), 0.35))
	_prize.hide()
	hide()


func _process(delta: float) -> void:
	_clock += Tempo.real(delta)
	visible = _clock > DROPS
	if _clock < DROPS:
		return
	var squash := 0.0
	if _clock < LANDS:
		var t := (_clock - DROPS) / (LANDS - DROPS)
		_box.position.y = 5.0 * (1.0 - t * t)
		squash = -0.10
	else:
		_box.position.y = 0.0
		var since := _clock - LANDS
		squash = 0.26 * exp(-since * 7.0) * cos(since * 21.0)
		if not _opened:
			# Two rumbles, the second one bigger.
			for beat: Array in [[1.95, 0.10], [2.32, 0.19]]:
				var t: float = clampf((_clock - beat[0]) / 0.3, 0.0, 1.0)
				var shake := sin(t * PI)
				squash += -shake * beat[1] * 0.5
				_box.rotation.z = sin(t * TAU * 1.5) * beat[1] * (1.0 - t) if t > 0.0 and t < 1.0 else 0.0 if t >= 1.0 else _box.rotation.z
				_box.position.y += shake * beat[1] * 0.6
	if _clock >= OPENS:
		if not _opened:
			_open()
		var since := _clock - OPENS
		squash += -0.24 * exp(-since * 8.0) * cos(since * 19.0)
		_lid.position = _lid_home + Vector3(since * 1.5, since * 4.4 - 6.5 * since * since, -since * 1.7)
		_lid.rotation = Vector3(-since * 4.0, since, -since * 3.0)
		_lid.visible = _lid.position.y > -0.3
		var up := clampf(since / 0.55, 0.0, 1.0)
		var full: float = _prize.get_meta(&"full")
		_prize.scale = Vector3.ONE * maxf(0.01, full * Look.ease_back(up))
		_prize.position.y = lerpf(0.4, SHOWN_AT, Look.ease_back(up)) + sin(since * 2.1) * 0.05 * up
		_prize.rotation.y += Tempo.real(delta) * (1.0 + 9.0 * exp(-since * 2.5))
	_box.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6) * SIZE


func _open() -> void:
	_opened = true
	_box.rotation.z = 0.0
	_prize.show()
	if effects:
		effects.confetti(global_position + Vector3.UP * 1.3, 60, 1.6)
		effects.bursts.spray(Bursts.Kind.STAR, Effects.GOLD, 16, global_position + Vector3.UP * 0.9, Vector3.UP * 2.0, 3.0, 4.2, 0.8, {size = 0.15, gravity = 6.0, spin = 8.0})


static func _bounds(model: Node3D) -> AABB:
	var all := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := part.transform * part.get_aabb()
		all = box if all.size == Vector3.ZERO else all.merge(box)
	return all
