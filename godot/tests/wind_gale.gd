extends SceneTree
## Does Galesail's weather do what it shows? Real fighters in the real level, one check after another.
## godot --headless --fixed-fps 60 --path godot -s tests/wind_gale.gd [-- part=wind|air|round]

var arena: Node
var failed := 0
var part := ""
var hits: Array = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part="):
			part = arg.trim_prefix("part=")
	_run.call_deferred()


func check(good: bool, what: String) -> void:
	print("  ok    " if good else "  FAIL  ", what)
	failed += 0 if good else 1


func wait(seconds: float) -> void:
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await physics_frame


func animal(at: Vector3) -> Node:
	var fighter: Node = load("res://fighter/fighter.gd").new()
	fighter.is_bot = true
	fighter.kill_height = -9.0
	root.add_child(fighter)
	fighter.spawn(at, 0.0)
	return fighter


func gust(angle: float) -> void:
	arena.wind.call_gust(angle)
	arena.wind.time = 0.0


func _run() -> void:
	arena = load("res://levels/wind/wind.tscn").instantiate()
	root.add_child(arena)
	await wait(0.3)
	root.get_node("Bus").connect(&"hit", func(target: Node, by: Node, _m: StringName, power: float, _p: Vector3, _d: Vector3) -> void: hits.append([target, by, power]))
	if part in ["", "wind"]:
		await _wind()
	if part in ["", "air"]:
		await _air()
	if part in ["", "round"]:
		await _round()
	print("FAILED %d" % failed if failed else "wind_gale: passed")
	quit(1 if failed else 0)


## Runs one animal along x for a while and says how far it got.
func _dash(angle: float, stick: float, limp := false, at := Vector3(0, 0.05, 3.2)) -> float:
	arena.begin_round()
	arena.wind.time = 99.0
	var one := animal(at)
	await wait(0.5)
	if angle > -9.0:
		gust(angle)
		await wait(0.5)
	if limp:
		one.take_hit(null, &"prop", 9.6, one.center(), Vector3.UP)
	var from: float = one.center().x
	one.intent.move = Vector2(stick, 0)
	one.intent.run = stick != 0.0
	await wait(0.55 if not limp else 1.6)
	var gone: float = one.center().x - from
	one.free()
	return gone


func _wind() -> void:
	var still := await _dash(-10.0, 1.0, false, Vector3(-2.2, 0.05, 3.3))
	var with := await _dash(0.0, 1.0, false, Vector3(-2.2, 0.05, 3.3))
	var against := await _dash(PI, 1.0, false, Vector3(-2.2, 0.05, 3.3))
	check(with > still * 1.2 and against < still * 0.8 and against > 0.3, "with the wind is a sprint, against it a trudge: %.1f, calm %.1f, %.1f m" % [with, still, against])
	var idle := await _dash(0.0, 0.0, false, Vector3(-1.5, 0.05, 3.3))
	check(idle > 0.1 and idle < 1.0, "standing still you slide, slowly: %.1f m" % idle)
	var open := await _dash(0.0, 0.0, true, Vector3(-1.5, 0.05, 3.3))
	var none := await _dash(-10.0, 0.0, true, Vector3(-1.5, 0.05, 3.3))
	check(open > none + 1.0, "a knocked-out animal is carried: %.1f m, %.1f in still air" % [open, none])
	arena.begin_round()
	gust(0.0)
	await wait(0.6)
	var wall: Dictionary = arena.map.data.blocks.filter(func(b: Dictionary) -> bool: return b.id == "wall_right")[0]
	var behind := Vector3(wall.x + 0.7, 0.15, wall.z)
	var before := Vector3(wall.x - 0.9, 0.15, wall.z)
	check(arena.wind.exposure(behind) < 0.2 and arena.wind.exposure(before) > 0.95, "calm behind the wall (%.2f), not in front of it (%.2f)" % [arena.wind.exposure(behind), arena.wind.exposure(before)])
	check(not arena.is_safe(Vector3(5.6, 0.0, 4.9), 0.5) and arena.is_safe(Vector3(-2.0, 0, -0.5), 0.5), "bots are told which edge is dangerous")
	var crate: Node = arena.props[0]
	arena.begin_round()
	await wait(0.2)
	var home: Vector3 = crate.global_position
	gust(0.0)
	await wait(2.4)
	check(crate.global_position.x - home.x > 0.4, "it shifts a crate: %.1f m" % (crate.global_position.x - home.x))
	arena.begin_round()
	await wait(0.1)
	check(crate.global_position.distance_to(home) < 0.08 and arena.wind.lees.is_empty(), "a new round puts it back")


func _air() -> void:
	arena.begin_round()
	arena.wind.time = 99.0
	var one := animal(Vector3(2.3, 0.05, -2.72))
	await wait(1.2)
	check(one.center().y > 3.6, "a vent floats you above the loft: %.1f m up" % one.center().y)
	one.intent.move = Vector2(0, -1)
	await wait(0.45)
	one.intent.move = Vector2.ZERO
	await wait(1.3)
	check(one.is_grounded() and one.global_position.y > 3.0, "and you step off onto it, at %s" % one.global_position)
	one.free()
	var hitter := animal(Vector3(0, 0.05, 2.0))
	var target := animal(Vector3(0, 0.05, -2.5))
	await wait(0.3)
	arena.cannon.yaw = PI - 0.1
	hits.clear()
	arena.cannon.struck(hitter, &"punch", 5.0, Vector3.ZERO, Vector3.FORWARD)
	await wait(0.6)
	check(hits.size() == 1 and hits[0][0] == target and hits[0][1] == hitter, "the cannon hits who is in front, for whoever set it off: %d hit" % hits.size())
	arena.cannon.struck(hitter, &"punch", 5.0, Vector3.ZERO, Vector3.FORWARD)
	await wait(0.4)
	check(hits.size() == 1, "and has to breathe in before it fires again")
	hitter.free()
	target.free()


func _round() -> void:
	arena.begin_round()
	arena.wind.time = 999.0
	var calls := 0
	var spent := 0.0
	arena.map.clock = 24.0
	await wait(3.0)
	var kite: Node = arena.stones[&"kite"]
	check(kite.state == 2 and kite.linear_velocity.length() > 0.5, "Kite Island drifts away")
	check(not arena.is_safe(Vector3(-7, -0.3, 6), 0.5), "and nobody is sent there")
	arena.map.clock = 73.5
	await wait(1.5)
	for x in 5:
		for z in 5:
			var start := Time.get_ticks_usec()
			arena.is_safe(Vector3(x * 4 - 8, 0, z * 3 - 6), 1.0)
			arena.path_step(Vector3(x * 4 - 8, 0, z * 3 - 6), Vector3(2, 0, 2))
			spent += Time.get_ticks_usec() - start
			calls += 1
	check(arena.focus().size.x < 23.0 and arena.is_safe(Vector3(2.0, 0, 2.0), 1.0), "only the middle is left at the end")
	arena.begin_round()
	await wait(0.2)
	var back := true
	for stone: Node in arena.stones.values():
		back = back and stone.state == 0 and stone.visible and stone.collision_layer == 1
	check(back and arena.is_safe(Vector3(-7, -0.3, 6), 0.5), "a new round has every island back")
	var start := Time.get_ticks_usec()
	var crowd: Array = []
	for i in 8:
		crowd.append(animal(arena.spawn_points()[i].origin))
	arena.wind.call_gust(0.0)
	arena.wind.time = 0.0
	await wait(0.6)
	start = Time.get_ticks_usec()
	for i in 240:
		arena.wind.time = 2.0
		arena.wind.advance(0.0, arena.props)
	var tick := (Time.get_ticks_usec() - start) / 240000.0
	print("  wind for eight animals: %.3f ms a tick; a bot's question: %.3f ms" % [tick, spent / calls / 1000.0])
	for one: Node in crowd:
		one.free()
