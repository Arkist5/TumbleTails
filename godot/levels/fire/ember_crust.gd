class_name EmberCrust
extends AnimatableBody3D
## A cooled plate floating on the lava. It carries you for a breath or two, then goes under.

const FLOAT := 0.2
const SINK := 0.42
const RISE := 0.3
const DEEPEST := -0.9

var arena: Ember
var radius := 0.8
var _home := Vector3.ZERO
var _low := 0.0
var _seed := 0.0


func setup(in_arena: Ember, at: Vector2, wide: float, art: Node3D) -> void:
	arena = in_arena
	radius = wide
	_home = Vector3(at.x, 0, at.y)
	_seed = at.x * 1.7 + at.y
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	var holder := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = wide
	shape.height = 0.3
	holder.shape = shape
	holder.position.y = -0.15
	add_child(holder)
	add_child(art)


func reset() -> void:
	_low = 0.0
	_settle()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var loaded := false
	for fighter in Fighter.all:
		if fighter.driver.ground == self and fighter.is_grounded():
			loaded = true
	_low = move_toward(_low, DEEPEST - FLOAT if loaded else 0.0, (SINK if loaded else RISE) * delta)
	_settle()


func _settle() -> void:
	var t: float = arena.map.clock
	position = _home + Vector3.UP * (arena.lava + FLOAT + _low + sin(t * 1.3 + _seed) * 0.03)
	rotation = Vector3(sin(t * 0.9 + _seed) * 0.025, 0, cos(t * 0.8 + _seed) * 0.025)
