class_name ToyRig
extends FightRig
## Base for the toy tests: a yard, somebody with a toy, and an ear on the Bus.

var heard := {}
var hits: Array[Dictionary] = []


func _ready() -> void:
	Bus.arena_moment.connect(func(id: StringName, _at: Vector3, _power: float) -> void: heard[id] = heard.get(id, 0) + 1)
	Bus.hit.connect(func(target: Fighter, attacker: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
		hits.append({by = attacker, on = target, move = move, power = power, point = point, way = direction}))
	super()


func scene() -> void:
	await fresh()
	heard.clear()
	hits.clear()


func hits_by(move: StringName) -> int:
	return hits.filter(func(hit: Dictionary) -> bool: return hit.move == move).size()


## Somebody holding a toy, settled.
func holder(kind: StringName, at := Vector3.ZERO, yaw := 0.0) -> Fighter:
	var f := fighter(at, yaw)
	await step(0.3)
	give(f, kind)
	await step(0.7)
	return f


func give(f: Fighter, kind: StringName) -> Toy:
	var toy := lay(kind, f.global_position + f.forward() * 0.5)
	f.hand.take(toy)
	return toy


func lay(kind: StringName, at: Vector3) -> Toy:
	var toy := Toy.make(kind)
	toy.position = at
	world.add_child(toy)
	return toy


## Press a button for a moment.
func press(f: Fighter, button: int, seconds := 0.05) -> void:
	match button:
		Fighter.PUNCH: f.intent.punch = true
		Fighter.GRAB: f.intent.grab = true
		Fighter.KICK: f.intent.kick = true
	await step(seconds)
	match button:
		Fighter.PUNCH: f.intent.punch = false
		Fighter.GRAB: f.intent.grab = false
		Fighter.KICK: f.intent.kick = false
