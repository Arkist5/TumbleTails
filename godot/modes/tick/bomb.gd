class_name TailBomb
extends Node3D
## A grinning alarm-clock bomb that floats like a balloon on a string tied to somebody's tail.

const HIGH := 2.25
const FLY := 0.32
const COME := 1.1

var carrier: Fighter
## Who had it before, and since when it has been where it is.
var last: Fighter
var since := 0.0
var left := 0.0
var total := 1.0
## Coming down from the sky toward its first carrier.
var landing := 0.0
var passes := 0

var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _clock := 0.0
var _beat := 0.0
var _until_tick := 0.0
var _look: Node3D
var _hand: Node3D
var _hammer: Node3D
var _string: MeshInstance3D
var _twine := ShaderMaterial.new()
var _heat := StandardMaterial3D.new()
var _pop_in := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = (load("res://modes/tick/bomb.glb") as PackedScene).instantiate()
	add_child(_look)
	_hand = _look.find_child("hand", true, false)
	_hammer = _look.find_child("hammer", true, false)
	_heat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_heat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_heat.albedo_color = Color(1.0, 0.12, 0.05, 0.0)
	for mesh: MeshInstance3D in _look.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _heat
	_string = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 7
	tube.rings = 14
	_string.mesh = tube
	_string.top_level = true
	_string.custom_aabb = AABB(Vector3.ONE * -200.0, Vector3.ONE * 400.0)
	_twine.shader = load("res://modes/tick/string.gdshader")
	_string.material_override = _twine
	add_child(_string)


func come_to(fighter: Fighter, seconds: float) -> void:
	carrier = fighter
	total = seconds
	left = seconds
	landing = COME
	_at = fighter.center() + Vector3.UP * 11.0
	_speed = Vector3.ZERO


func pass_to(fighter: Fighter) -> void:
	last = carrier
	carrier = fighter
	since = 0.0
	passes += 1
	_pop_in = 1.0
	_speed += Vector3.UP * 5.0


func spot() -> Vector3:
	return _at


## Runs the fuse. True when it has run out. `tick` is told each time the clock ticks.
func burn(delta: float, tick: Callable) -> bool:
	since += delta
	if landing > 0.0:
		landing -= delta
		return false
	left -= delta
	_until_tick -= delta
	if _until_tick <= 0.0:
		_until_tick = clampf(left * 0.085, 0.11, 0.9)
		_beat = 1.0
		tick.call()
	return left <= 0.0


func _process(delta: float) -> void:
	if carrier == null or not is_instance_valid(carrier):
		return
	_clock += delta
	_beat = maxf(0.0, _beat - delta * 5.0)
	_pop_in = maxf(0.0, _pop_in - delta * 3.5)
	var hot := clampf(1.0 - left / 5.0, 0.0, 1.0)
	var tail := Anatomy.at(carrier, &"tail3")
	var goal := tail + Vector3(sin(_clock * 1.7) * 0.12, HIGH, cos(_clock * 1.3) * 0.12)
	var steps := maxi(1, ceili(minf(delta, 0.1) * 120.0))
	var dt := minf(delta, 0.1) / steps
	var stiff := 34.0 if landing <= 0.0 else 9.0
	for step in steps:
		_speed += ((goal - _at) * stiff - _speed * (6.0 if landing <= 0.0 else 4.6)) * dt
		_at += _speed * dt
	# A string only gives so much.
	var gap := _at - tail
	if landing <= 0.0 and since > FLY and gap.length() > HIGH * 1.35:
		_at = tail + gap.normalized() * HIGH * 1.35
	var view := get_viewport().get_camera_3d()
	var facing := view.global_position - _at if view else Vector3.BACK
	var size := (1.0 + 0.32 * hot + 0.16 * _beat * (0.5 + hot)) * (1.0 + 0.35 * sin(_pop_in * PI)) * 1.05
	var lean := Basis(Vector3.BACK, clampf(-_speed.x * 0.05, -0.5, 0.5) + sin(_clock * 31.0) * 0.07 * hot)
	var turn := Basis.looking_at(-facing.normalized(), Vector3.UP) * lean
	_look.global_transform = Transform3D(turn.scaled(Vector3.ONE * size), _at)
	_hand.rotation.z = -TAU * (1.0 - clampf(left / total, 0.0, 1.0))
	_hammer.rotation.z = sin(_clock * 46.0) * 0.42 * clampf(_beat * 1.5 + hot * 0.7, 0.0, 1.0)
	_heat.albedo_color.a = 0.5 * hot * (0.35 + 0.65 * _beat)
	var knot := _look.global_transform * Vector3(0, -0.44, 0)
	_twine.set_shader_parameter(&"from_point", tail)
	_twine.set_shader_parameter(&"to_point", knot)
	_twine.set_shader_parameter(&"bend", tail.lerp(knot, 0.5) - _speed * 0.05 + Vector3.UP * 0.1)
	_string.visible = landing < COME * 0.35 and carrier.skin.visible
