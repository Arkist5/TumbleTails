extends SceneTree
## The paw rune: who it throws, who it spares, who gets the credit, and that it rests.
## godot --headless --fixed-fps 60 --path godot -s tests/earth_ripple.gd

var failures := 0
var world: Node3D
var level: Node3D
var hits := []


func _initialize() -> void:
	_run.call_deferred()


func _check(good: bool, what: String) -> void:
	print("  ok    " if good else "  FAIL  ", what)
	failures += 0 if good else 1


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _add(at: Vector3) -> Node:
	var fighter: Node = (load("res://fighter/fighter.gd") as GDScript).new()
	fighter.animal = world.get_child_count() % 6
	world.add_child(fighter)
	fighter.spawn(at, 0.0)
	return fighter


func _run() -> void:
	var bus := root.get_node("Bus")
	bus.connect(&"hit", func(target: Node, by: Node, move: StringName, power: float, _at: Vector3, _d: Vector3) -> void: hits.append([target, by, move, power]))
	world = Node3D.new()
	root.add_child(world)
	level = (load("res://levels/earth/earth.tscn") as PackedScene).instantiate()
	world.add_child(level)
	var map: RumbleMap = level.map
	var middle: Node3D = level.columns[map.by_cell[Vector2i.ZERO]]
	var beside: Node3D = level.columns[map.by_cell[Vector2i(1, 0)]]
	var second: Node3D = level.columns[map.by_cell[Vector2i(0, 2)]]
	var outside: Node3D = level.columns[map.by_cell[Vector2i(-3, 3)]]
	var stomper := _add(middle.position)
	var near := _add(beside.position)
	var further := _add(second.position)
	var far := _add(outside.position)
	level.begin_round()
	await _ticks(60)
	_check(not level.waves.stomp(middle.position, stomper, stomper), "no rune answers in the first moments of a round")
	await _ticks(int(level.waves.DAWN * 120.0))
	_check(stomper.is_grounded() and near.is_grounded(), "everybody stands")
	stomper.intent.jump = true
	await _ticks(12)
	stomper.intent.jump = false
	var waited := 0
	while level.waves.runes[middle.index] == 0.0 and waited < 200:
		await physics_frame
		waited += 1
	_check(level.waves.runes[middle.index] > 0.0, "a plain jump on the spot sets the rune off")
	await _ticks(100)
	_check(not level.is_safe(beside.position, 0.9), "bots are told the column beside it is about to go")
	_check(level.is_safe(middle.position, 0.9), "and that the rune itself is safe")
	var top: float = near.center().y
	var ticks := 100
	while hits.is_empty() and ticks < 240:
		await physics_frame
		ticks += 1
	_check(ticks / 120.0 >= 1.2, "there is time to see it coming: %.2f s" % (ticks / 120.0))
	var peak := 0.0
	for i in 90:
		await physics_frame
		peak = maxf(peak, near.center().y - top)
	_check(peak > 1.8 and peak < 6.0, "the neighbour goes flying: %.1f m up" % peak)
	var thrown := hits.filter(func(hit: Array) -> bool: return hit[2] == &"ripple").map(func(hit: Array) -> Node: return hit[0])
	_check(thrown.has(near) and thrown.has(further), "both rings throw whoever stands there")
	_check(not thrown.has(stomper) and not thrown.has(far), "the stomper and the rim are spared")
	_check(hits.all(func(hit: Array) -> bool: return hit[1] == stomper), "the stomper gets the credit")
	_check(not level.waves.stomp(middle.position, stomper, stomper), "the rune rests")
	await _ticks(int(level.waves.REST * 120.0))
	_check(level.waves.runes[middle.index] == 0.0, "and wakes up again")

	# In the air when the wave goes by: nothing happens.
	hits.clear()
	near.spawn(beside.position + Vector3.UP * 0.02, 0.0)
	await _ticks(60)
	level.waves.stomp(middle.position, stomper, stomper)
	await _ticks(int((level.waves.FUSE - middle.RISE - 0.25) * 120.0))
	near.intent.jump = true
	await _ticks(60)
	near.intent.jump = false
	_check(not hits.any(func(hit: Array) -> bool: return hit[0] == near), "a well timed jump clears the wave")
	print("earth_ripple: ", "passed" if failures == 0 else "%d failed" % failures)
	world.queue_free()
	await _ticks(3)
	quit(1 if failures else 0)
