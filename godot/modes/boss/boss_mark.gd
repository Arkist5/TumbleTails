class_name BossMark
extends MeshInstance3D
## A painted warning on the floor: a disc, a lane or an arc. Fades itself in and out.

var fill := 0.0
var _seen := 0.0
var _wanted := 0.0


func _init(paint: Material) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 2.0
	mesh = quad
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sorting_offset = 3.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func is_free() -> bool:
	return _wanted <= 0.0 and _seen <= 0.01


func _show(kind: float) -> void:
	_wanted = 1.0
	fill = 0.0
	visible = true
	set_instance_shader_parameter(&"kind", kind)
	set_instance_shader_parameter(&"fill", 0.0)


func disc(at: Vector3, radius: float) -> void:
	_show(0.0)
	transform = Transform3D(Basis.from_scale(Vector3(radius, 1, radius)), at + Vector3.UP * 0.04)


func disc_to(at: Vector3) -> void:
	position = at + Vector3.UP * 0.04


func lane(from: Vector3, way: Vector3, far: float, half: float) -> void:
	if _wanted <= 0.0:
		_show(1.0)
	var flat := Vector3(way.x, 0, way.z).normalized()
	var turn := Basis(Vector3.UP.cross(-flat), Vector3.UP, -flat)
	transform = Transform3D(turn * Basis.from_scale(Vector3(half, 1, far * 0.5)), from + flat * far * 0.5 + Vector3.UP * 0.045)
	set_instance_shader_parameter(&"size", Vector2(half, far * 0.5))


func arc(at: Vector3, outer: float, inner: float, start: float, end: float) -> void:
	_show(2.0)
	transform = Transform3D(Basis.from_scale(Vector3(outer, 1, outer)), at + Vector3.UP * 0.045)
	set_instance_shader_parameter(&"arc", Vector4(start, end, inner / outer, 0))


func leave() -> void:
	_wanted = 0.0


func clear() -> void:
	_wanted = 0.0
	_seen = 0.0
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_seen = move_toward(_seen, _wanted, delta * 7.0)
	set_instance_shader_parameter(&"seen", _seen)
	set_instance_shader_parameter(&"fill", clampf(fill, 0.0, 1.0))
	visible = _seen > 0.005 or _wanted > 0.0
