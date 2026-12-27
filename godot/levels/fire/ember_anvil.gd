class_name EmberAnvil
extends StaticBody3D
## Hit the anvil and it rings, and the steam hammer answers.

var hammer: EmberHammer


func struck(by: Fighter, _move: StringName, _power: float, _point: Vector3, _direction: Vector3) -> void:
	hammer.ring(by)
