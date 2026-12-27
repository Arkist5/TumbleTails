class_name BossPart
extends AnimatableBody3D
## A solid piece of Grumblegear. Paws and thrown things tell it, it tells him.

signal bonked(part: BossPart, by: Fighter, move: StringName, power: float, point: Vector3, way: Vector3)

var id: StringName
var _shape: CollisionShape3D


static func make(which: StringName, shape: Shape3D, at := Vector3.ZERO) -> BossPart:
	var part := BossPart.new()
	part.id = which
	part.name = String(which).capitalize()
	part.sync_to_physics = false
	part.collision_layer = Layers.WORLD
	part.collision_mask = 0
	part._shape = CollisionShape3D.new()
	part._shape.shape = shape
	part._shape.position = at
	part.add_child(part._shape)
	return part


func struck(by: Fighter, move: StringName, power: float, point: Vector3, way: Vector3) -> void:
	bonked.emit(self, by, move, power, point, way)


## Solid only while it is slow: something flying through a crowd decides for itself whom it hits.
func set_solid(on: bool) -> void:
	if _shape.disabled == on:
		_shape.disabled = not on


func is_solid() -> bool:
	return not _shape.disabled
