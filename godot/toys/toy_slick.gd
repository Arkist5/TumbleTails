class_name ToySlick
extends Node3D
## A patch of ice on the floor. Feet on it have next to no say in where they go.

static var _paint: ShaderMaterial

var _on: Node3D
var _on_at := Vector3.ZERO
var _normal := Vector3.UP
var _age := 0.0
var _fall := 0.0
var _look: MeshInstance3D


func _init(floor_: Dictionary) -> void:
	_on = floor_.collider
	_on_at = _on.global_transform.affine_inverse() * (floor_.position as Vector3)
	position = floor_.position
	_normal = floor_.normal
	add_to_group(&"toy_bits")


static func make_look() -> MeshInstance3D:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://toys/slick.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * ToyTuning.SLICK.radius * 2.3
	var look := MeshInstance3D.new()
	look.mesh = plane
	look.material_override = _paint
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return look


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = make_look()
	add_child(_look)
	_look.set_instance_shader_parameter(&"twist", randf() * TAU)
	ToyFx.frost(global_position, 0.8)


func _physics_process(dt: float) -> void:
	_age += dt
	if _age > ToyTuning.SLICK.lasts:
		queue_free()
		return
	if is_instance_valid(_on) and _on.is_inside_tree() and not (_on is RigidBody3D and not (_on as RigidBody3D).freeze):
		global_position = _on.global_transform * _on_at
	else:
		_fall += 20.0 * dt
		global_position.y -= _fall * dt
		return
	for other in Fighter.all:
		if not other.is_grounded():
			continue
		var gap := other.global_position - global_position
		if absf(gap.y) < 0.4 and Vector2(gap.x, gap.z).length() < ToyTuning.SLICK.radius:
			other.hand.slick = 0.06


func _process(_delta: float) -> void:
	var side := _normal.cross(Vector3.BACK).normalized()
	# By its size and not by a number of the shader: that is what a replay remembers.
	var grown := maxf(0.05, smoothstep(0.0, 0.35, _age) * smoothstep(0.0, 1.6, ToyTuning.SLICK.lasts - _age))
	_look.global_transform = Transform3D(Basis(side, _normal, side.cross(_normal)) * Basis.from_scale(Vector3.ONE * grown), global_position + _normal * 0.025)
