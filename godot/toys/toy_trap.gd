class_name ToyTrap
extends RigidBody3D
## Something with an animal shut up inside it: a bubble or a block of ice. Blows meant for the animal
## land on this instead.


func struck(_who: Fighter, _move: StringName, _power: float, _point: Vector3, _direction: Vector3) -> void:
	pass


func pop(_quiet := false) -> void:
	pass
