class_name RuinsStone
extends RigidBody3D
## One tower of the ruins. Solid ground until its time comes, then a real falling body.

enum State { STANDING, SHAKING, FALLING, GONE }

const WORLD := 1
const PROP := 8

var id: StringName
var state := State.STANDING
## Horizontal direction it topples in.
var lean := Vector3.BACK
var _art: Array[Node3D] = []
var _home: Transform3D
var _age := 0.0
var _warn := 0.0
var _seed := 0.0
var _sink := 10.0


func setup(stone_id: StringName, middle: Vector3, outward: Vector3, shapes: Array[Shape3D], art: Array[Node3D]) -> void:
	id = stone_id
	name = stone_id
	lean = outward.normalized() if outward.length() > 0.1 else Vector3.BACK
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	position = middle
	mass = 900.0
	linear_damp = 0.0
	angular_damp = 0.4
	collision_layer = WORLD
	collision_mask = 0
	_seed = float(hash(stone_id) % 100)
	var grip := PhysicsMaterial.new()
	grip.friction = 0.9
	physics_material_override = grip
	for shape in shapes:
		var holder := CollisionShape3D.new()
		holder.shape = shape
		add_child(holder)
	for piece in art:
		add_child(piece)
		_art.append(piece)
	_home = transform


## Convex column of stone below a flat or sloping top, centred on `middle`.
static func prism(poly: PackedVector2Array, middle: Vector3, height_at: Callable, bottom: float, taper := 1.0) -> ConvexPolygonShape3D:
	var cloud := PackedVector3Array()
	var centre := Vector2(middle.x, middle.z)
	for p in poly:
		cloud.append(Vector3(p.x, height_at.call(p), p.y) - middle)
		var low := centre + (p - centre) * taper
		cloud.append(Vector3(low.x, bottom, low.y) - middle)
	var shape := ConvexPolygonShape3D.new()
	shape.points = cloud
	return shape


func stand() -> void:
	state = State.STANDING
	_age = 0.0
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	transform = _home
	collision_layer = WORLD
	visible = true
	reset_physics_interpolation()
	_set_warn(0.0)
	for piece in _art:
		piece.position = Vector3.ZERO
		piece.rotation = Vector3.ZERO


## 0 calm .. 1 about to go.
func shake(amount: float) -> void:
	if state == State.STANDING:
		state = State.SHAKING
	if state != State.SHAKING:
		return
	_set_warn(amount)
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var size := 0.012 + 0.03 * amount * amount
	for piece in _art:
		piece.position = Vector3(sin(t * 47.0), sin(t * 61.0) * 0.6, sin(t * 53.0 + 1.0)) * size
		piece.rotation = Vector3(sin(t * 43.0), 0, sin(t * 39.0 + 2.0)) * size * 0.12


func fall() -> void:
	if state >= State.FALLING:
		return
	state = State.FALLING
	_age = 0.0
	collision_layer = PROP
	freeze = false
	gravity_scale = 0.25
	# Lean out over the drop: the axis is level and at right angles to the way it topples.
	angular_velocity = Vector3.UP.cross(lean) * 0.16 + Vector3.UP * (0.08 if int(_seed) % 2 else -0.08)
	linear_velocity = lean * 0.35 + Vector3.DOWN * 0.5


func _physics_process(delta: float) -> void:
	if state != State.FALLING:
		return
	_age += delta
	# It hangs for a moment, so anyone aboard has one last jump.
	gravity_scale = lerpf(0.22, 0.95, smoothstep(0.25, 1.1, _age))
	angular_velocity += Vector3.UP.cross(lean) * 0.55 * delta
	_set_warn(maxf(0.0, _warn - delta * 0.7))
	if position.y < _home.origin.y - _sink:
		state = State.GONE
		visible = false
		freeze = true
		collision_layer = 0


func _set_warn(amount: float) -> void:
	if is_equal_approx(amount, _warn):
		return
	_warn = amount
	for piece in _art:
		for mesh: MeshInstance3D in ([piece] if piece is MeshInstance3D else piece.find_children("*", "MeshInstance3D", true, false)):
			mesh.set_instance_shader_parameter(&"warn", amount)
