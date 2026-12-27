class_name CounterBell
extends StrikeTarget
## Two-tone service bell. The button travels, the dome rocks on a little
## spring, then the lamp turns from a blinking red to a steady jade.

signal rung(who: Fighter)

var ready_lamp := false
var _button: Node3D
var _dome: Node3D
var _glow: MeshInstance3D
var _brim: MeshInstance3D
var _chord: Node3D
var _hit_dir := Vector3.ZERO
var _pulse := 0.0


func build() -> void:
	size_disc(0.79, 1.42, Vector3.UP * 0.71)
	var ink := Trinkets.paint(Color("153357"), 0.39)
	var sky := Trinkets.paint(Color("249990"), 0.31)
	var rib := Trinkets.paint(Color("ffb152"), 0.30, 0.62)
	var gold := Trinkets.paint(Color("ffc64e"), 0.28, 0.53)
	var shine := Trinkets.paint(Color("ffe2a1"), 0.24, 0.38)
	var button := Trinkets.paint(Color.WHITE, 0.28)
	Trinkets.disc(self, Vector3.UP * 0.105, 0.87, 0.21, ink, 0.93)
	Trinkets.ring(self, Vector3.UP * 0.11, 0.825, 0.042, rib)
	Trinkets.disc(self, Vector3.UP * 0.27, 0.78, 0.27, sky, 0.90)
	Trinkets.ring(self, Vector3.UP * 0.36, 0.74, 0.054, ink)
	_glow = Trinkets.ring(self, Vector3.UP * 0.269, 0.755, 0.058, Trinkets.paint(Color.WHITE, 0.36, 0.0, 0.14))
	_dome = Playset.root(self, Vector3.UP * 0.59, "Bell")
	Trinkets.bead(_dome, Vector3.ZERO, Vector3(0.71, 0.65, 0.71), gold, 40)
	Trinkets.disc(_dome, Vector3.DOWN * 0.045, 0.768, 0.17, rib, 0.93)
	Trinkets.ring(_dome, Vector3.DOWN * 0.113, 0.764, 0.042, gold)
	Trinkets.ring(_dome, Vector3.UP * 0.06, 0.707, 0.021, shine)
	Trinkets.ring(_dome, Vector3.UP * 0.546, 0.39, 0.028, rib)
	Trinkets.ring(_dome, Vector3.UP * 0.63, 0.185, 0.058, ink)
	_button = Playset.root(_dome, Vector3.ZERO, "Knob")
	Trinkets.disc(_button, Vector3.UP * 0.745, 0.112, 0.28, rib)
	_brim = Trinkets.bead(_button, Vector3.UP * 0.878, Vector3(0.30, 0.15, 0.30), button, 24)
	Trinkets.ring(_button, Vector3.UP * 0.851, 0.292, 0.024, shine)
	_chord = Trinkets.ring(self, Vector3.UP * 1.21, 0.875, 0.025, Trinkets.paint(Color("ffddb4"), 0.74, 0.0, 1.4))
	pressed.connect(_press)
	reset()


func reset() -> void:
	enabled = true
	ready_lamp = true
	_hit_dir = Vector3.ZERO
	_pulse = 0.0
	_chord.hide()
	_brim.set_instance_shader_parameter(&"glow", Color(0.93, 0.29, 0.26, 0.0))
	update_bell(0.0, 0.0)


func _press(who: Fighter, _move: StringName, _power: float, _point: Vector3, way: Vector3) -> void:
	if not ready_lamp:
		return
	enabled = false
	_pulse = 0.73
	_hit_dir = Vector3(way.z, 0.0, -way.x)
	_brim.set_instance_shader_parameter(&"glow", Color(0.16, 0.82, 0.66, 0.36))
	rung.emit(who)


func update_bell(dt: float, time: float) -> void:
	_pulse = maxf(0.0, _pulse - dt)
	var t := 0.73 - _pulse
	var warm := 0.5 + 0.5 * sin(time * 6.8)
	var travel := warm * 0.045 if enabled and ready_lamp else -0.095
	var lamp := Color(0.94, 0.15, 0.035, 0.16 + 0.65 * warm) if enabled else Color(0.07, 0.84, 0.52, 0.49)
	_glow.set_instance_shader_parameter(&"glow", lamp if ready_lamp else Color(0.3, 0.32, 0.38, 0.0))
	_button.position.y = travel - 0.11 * sin(47.0 * t) * _pulse
	_dome.rotation = _hit_dir * _pulse * sin(46.0 * t) * 0.17
	_chord.visible = _pulse > 0.18
	if _chord.visible:
		_chord.scale = Vector3.ONE * (1.0 + t * 2.72)
		_chord.position.y = 0.94 + t * 2.6
