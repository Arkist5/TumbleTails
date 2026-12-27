class_name RuinsBellBody
extends RigidBody3D
## The part of the bell you can touch. Passes blows on and keeps it under its top speed.

var bell: RuinsBell


func struck(by: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	bell.struck(by, move, power, point, direction)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	state.linear_velocity = state.linear_velocity.limit_length(RuinsBell.TOP_SPEED)
	state.angular_velocity = state.angular_velocity.limit_length(5.0)
