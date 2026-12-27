extends SceneTree
## The forge does what it says: fair tells, hot tails that pass on, credited bellows, a hammer you
## can jump, crusts that sink, lava that agrees with the floors, and a clean start every round.
## godot --headless --fixed-fps 60 --path godot -s tests/fire_gimmick.gd

var arena: Node
var fighters: GDScript
var failed := 0
var moments := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	fighters = load("res://fighter/fighter.gd")
	arena = (load("res://levels/fire/fire.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	root.get_node("Bus").connect(&"arena_moment", func(id: StringName, _p: Vector3, _s: float) -> void: moments[id] = moments.get(id, 0) + 1)
	await _wait(0.2)
	for part: Callable in [_floors, _tells, _tails, _bellows, _hammer, _crusts, _clean]:
		arena.begin_round()
		await part.call()
		for fighter: Node in fighters.all.duplicate():
			fighter.free()
	await _cost()
	print("FAILED %d" % failed if failed else "fire_gimmick: ok")
	quit(1 if failed else 0)


func _check(good: bool, what: String) -> void:
	print("  ok    " if good else "  FAIL  ", what)
	failed += 0 if good else 1


func _wait(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame


func _animal(at: Vector3) -> Node:
	var fighter: Node = fighters.new()
	fighter.seat = fighters.all.size()
	root.add_child(fighter)
	fighter.spawn(at, 0.0)
	return fighter


func _grate(id: StringName) -> RefCounted:
	for grate: RefCounted in arena.grates.all:
		if grate.id == id:
			return grate
	return null


func _floors() -> void:
	var good := true
	for chunk: Dictionary in arena.map.data.chunks:
		if chunk.drowns and absf(arena.map.lava_at(chunk.fall) - chunk.y) > 0.02:
			good = false
	_check(good, "low floors are given up exactly when the lava reaches them")
	arena.map.clock = 89.0
	_check(arena.map.lava_at(200.0) < arena.map.data.chunks[0].y - 0.3, "the lava stops below the anvil deck")
	_check(arena.is_safe(Vector3(1.9, 1.1, 2.2), 0.1), "there is always somewhere left to stand")
	_check(not arena.is_safe(Vector3(0, -0.15, 5.0), 0.1), "a drowned floor is not safe")


func _tells() -> void:
	var grate := _grate(&"w_core")
	arena.grates.light(grate, 1.7)
	var spot: Vector3 = grate.at
	_check(not arena.is_safe(spot, 1.5), "bots keep off a grate that is lighting up")
	var one := _animal(spot)
	var waited := 0.0
	while not arena.heat.is_hot(one) and waited < 3.0:
		await physics_frame
		waited += 1.0 / 120.0
	_check(waited > 1.2 and waited < 2.2, "the tell lasts %.2f s before it hurts" % waited)
	var top := spot.y
	for i in 70:
		await physics_frame
		top = maxf(top, one.global_position.y)
	_check(top > spot.y + 0.7, "caught animals pop up %.1f m" % (top - spot.y))
	await _wait(3.2)
	_check(not arena.heat.is_hot(one), "a hot tail cools off")


func _tails() -> void:
	var one := _animal(Vector3(-3.7, 1.12, 0.7))
	var two := _animal(Vector3(1.6, 1.12, 0.7))
	await _wait(0.4)
	arena.heat.catch_fire(one, null)
	one.intent.move = Vector2(1, 0)
	one.intent.run = true
	var fast := 0.0
	var waited := 0.0
	while not arena.heat.is_hot(two) and waited < 3.0:
		await physics_frame
		waited += 1.0 / 120.0
		fast = maxf(fast, one.velocity().x)
	_check(arena.heat.is_hot(two) and not arena.heat.is_hot(one), "running into somebody passes it on")
	_check(two.last_hit_by == one, "and it counts as theirs")
	_check(fast > 7.2, "a hot tail runs at %.1f m/s, faster than anyone" % fast)
	var peak := 0.0
	var high := 0.0
	for i in 60:
		await physics_frame
		peak = maxf(peak, Vector2(two.velocity().x, two.velocity().z).length())
		high = maxf(high, two.center().y)
	_check(peak > 3.5 and high > 2.2, "the new owner is launched: %.1f m/s, chest up to %.1f m" % [peak, high])


func _bellows() -> void:
	var lever: Node = arena.levers[0]
	var puller := _animal(lever.global_position + Vector3(0, 0.02, 1.1))
	var far := _grate(&"e_core")
	var victim := _animal(far.at)
	await _wait(0.3)
	lever.struck(puller, &"kick", 8.0, lever.global_position, Vector3.BACK)
	_check(far.state == 1 and _grate(&"w_high").state == 0, "the west bellows light the east side only")
	await _wait(1.5)
	_check(victim.last_hit_by == puller and arena.heat.is_hot(victim), "and whoever hit it gets the credit")
	_check(not lever.is_ready(), "then it needs a rest")


func _hammer() -> void:
	var under := _animal(arena.hammer.middle + Vector3(0.2, 0.97, 0.2))
	var stands := _animal(Vector3(-2.2, 1.12, 1.9))
	var jumps := _animal(Vector3(2.2, 1.12, 1.9))
	arena.hammer.due = 1.5
	await _wait(0.1)
	_check(not arena.is_safe(arena.hammer.middle, 1.0), "bots stay off the anvil when it is due")
	await _wait(1.25)
	jumps.intent.jump = true
	await _wait(0.2)
	var stood: float = stands.velocity().y
	_check(stood > 3.0, "the deck bounces whoever stands on it: %.1f m/s" % stood)
	_check(jumps.velocity().y < 5.5 and not jumps.is_grounded(), "a jump in time beats it")
	_check(under.is_limp(), "whoever is on the anvil is knocked out")
	await process_frame
	await process_frame
	_check(under.skin.scale.y < 0.5, "and squashed flat: %.2f" % under.skin.scale.y)
	await _wait(2.0)
	_check(is_equal_approx(under.skin.scale.y, 1.0), "for a moment only")
	_check(under.global_position.is_finite() and under.global_position.y > 0.0, "without being flung away")


func _crusts() -> void:
	var crust: Node = arena.crusts[2]
	var one := _animal(crust.global_position + Vector3.UP * 0.05)
	one.safe = 0.0
	var held := 0.0
	while one.state != 5 and held < 8.0:
		await physics_frame
		held += 1.0 / 120.0
	_check(held > 1.0 and held < 7.0, "a crust carries you for %.1f s" % held)
	_check(moments.get(&"lava_plop", 0) > 0, "and then: plop")


func _clean() -> void:
	arena.map.clock = 75.0
	for prop: Node in arena.props:
		prop.linear_velocity = Vector3(2, 6, 1)
	await _wait(4.0)
	arena.begin_round()
	arena.end_round()
	var good: bool = arena.map.clock == 0.0
	for stone: Node in arena.stones.values():
		good = good and stone.state == 0 and stone.visible
	for prop: Node in arena.props:
		good = good and not prop.is_gone()
	for grate: RefCounted in arena.grates.all:
		good = good and grate.state == 0
	_check(good, "a new round puts everything back")
	_check(arena.heat.hot.is_empty() and absf(arena.lava + 2.0) < 0.01, "heat and lava as well")


## The arena's own scripts, eight animals about, everything alight.
func _cost() -> void:
	arena.begin_round()
	for i in 8:
		_animal(arena.spawn_points()[i].origin)
	for grate: RefCounted in arena.grates.all:
		arena.grates.light(grate, 0.1)
	await _wait(0.3)
	var from := Time.get_ticks_usec()
	for i in 600:
		arena._physics_process(0.0)
		arena.heat._physics_process(0.0)
		for thing: Node in arena.crusts + arena.levers + arena.props:
			thing._physics_process(0.0)
	print("  arena scripts: %.3f ms a tick" % ((Time.get_ticks_usec() - from) / 600000.0))
