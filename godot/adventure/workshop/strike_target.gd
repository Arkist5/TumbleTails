class_name StrikeTarget
extends StaticBody3D
## A bell, lever, pump, weak spot or switch. Uses the existing physical sweep
## so a paw, foot or head has to reach it. A fighter can pull it only once
## per swing, even if two limbs touch.

signal pressed(who: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3)

var enabled := true
var hostiles := false


func _init() -> void:
	collision_layer = Layers.PROP
	collision_mask = 0


func size_box(size: Vector3, shift := Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_mount(shape, shift)


func size_disc(radius: float, height: float, shift := Vector3.ZERO) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_mount(shape, shift)


func _mount(shape: Shape3D, shift: Vector3) -> void:
	var part := CollisionShape3D.new()
	part.shape = shape
	part.position = shift
	add_child(part)


func struck(who: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	if enabled and who and (hostiles or who.team == 0):
		pressed.emit(who, move, power, point, direction)
