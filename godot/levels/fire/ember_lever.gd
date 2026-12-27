class_name EmberLever
extends StaticBody3D
## Hit it and the bellows blow: every grate on the far side lights up at once, on your account.

const REST := 6.5

var side: StringName
var fires: StringName
var arena: Ember
var chunk: StringName
## Seconds until it can be used again.
var wait := 0.0
## 1 when just struck, easing to 0: the look squeezes the bellows with it.
var squeeze := 0.0


func setup(in_arena: Ember, data: Dictionary) -> void:
	arena = in_arena
	side = data.side
	fires = data.fires
	chunk = data.side
	name = "Lever_" + side
	position = Vector3(data.at[0], data.at[1], data.at[2])
	collision_layer = 1
	collision_mask = 0
	var holder := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.5
	shape.height = 1.5
	holder.shape = shape
	holder.position.y = 0.75
	add_child(holder)


func reset() -> void:
	wait = 0.0
	squeeze = 0.0


func is_ready() -> bool:
	return wait <= 0.0 and arena.map.clock < float(arena.map.falls[chunk])


func struck(by: Fighter, _move: StringName, _power: float, point: Vector3, _direction: Vector3) -> void:
	if not is_ready() or not arena.running:
		return
	wait = REST
	squeeze = 1.0
	Bus.arena_moment.emit(&"steam_pump", point, 0.5)
	arena.look.puff(global_position + Vector3.UP * 0.8, 1.2)
	arena.grates.fire_side(fires, by)


func _physics_process(delta: float) -> void:
	wait = maxf(0.0, wait - delta)
	squeeze = maxf(0.0, squeeze - delta * 0.9)
	# It goes down with its floor.
	var stone: Node3D = arena.stones[chunk]
	visible = stone.state < RuinsStone.State.FALLING
	collision_layer = 1 if visible else 0


func chance() -> Chance:
	var inward := Vector3(-signf(position.x), 0, 0.6).normalized()
	var out := Chance.make(name, &"kick", position + inward * 1.0, position)
	out.delay = EmberGrates.LEVER_TELL
	out.catches = func(at: Vector3, _after: float) -> float: return 0.7 if arena.grates.would_catch(at, fires) else 0.0
	return out
