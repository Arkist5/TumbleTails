class_name TideRaft
extends RigidBody3D
## Bamboo raft on a long mooring rope. Lies on the court at low tide, floats at high.

const HALF := 1.15
const MOORING := 1.1

var _home: Transform3D


func setup(at: Transform3D, art: Node3D) -> void:
	_home = at
	transform = at
	mass = 150.0
	collision_layer = 8
	collision_mask = 1 | 8
	can_sleep = false
	angular_damp = 1.6
	linear_damp = 0.2
	var rough := PhysicsMaterial.new()
	rough.friction = 0.9
	physics_material_override = rough
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF * 2.0, 0.26, HALF * 2.0)
	holder.shape = shape
	add_child(holder)
	add_child(art)


func reset() -> void:
	transform = _home
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()


func ride(level: float, flow: Vector3, delta: float) -> void:
	var here := global_position
	var wet := 0
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.95, 0.95]:
			var corner := global_basis * Vector3(x, 0, z)
			var deep := level + sin(Time.get_ticks_msec() * 0.0016 + here.x + corner.x * 1.3 + corner.z) * 0.05 - here.y - corner.y + 0.24
			if deep <= 0.0:
				continue
			wet += 1
			var speed := (linear_velocity + angular_velocity.cross(corner)).y
			apply_force(Vector3.UP * mass * 0.25 * clampf(20.0 * deep * 7.0 - speed * 6.0, -20.0, 75.0), corner)
	if wet == 0:
		return
	var away := here - _home.origin
	away.y = 0.0
	var pull := (flow - linear_velocity) * 1.4
	if away.length() > MOORING:
		pull -= away.normalized() * (away.length() - MOORING) * 14.0
	pull.y = 0.0
	linear_velocity += pull * delta
	angular_velocity.y -= angle_difference(_home.basis.get_euler().y, global_basis.get_euler().y) * 0.8 * delta


func struck(_by: Fighter, _move: StringName, power: float, _point: Vector3, direction: Vector3) -> void:
	linear_velocity += Vector3(direction.x, 0, direction.z) * power * 0.2
