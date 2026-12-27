extends SceneTree
## Shared camera and pad inputs. Open the marked wall without special test
## damage, walk through it and let a real defender chase the thief up it.

var kit: RefCounted
var game: Node
var mode: Node
var arena: Node3D
var a: Node3D
var b: Node3D
var out := ""
var z := -4.925


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			out = argument.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_breach")
	await kit.open_game()
	Settings.lineup.camera = 1
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "Crumblecake Castles")
	game = kit.main.game
	mode = game.mode
	arena = game.arena
	a = game.fighters[0]
	b = game.fighters[1]
	await _slice()
	await _chase()
	await _other_side()
	await _raid()
	await kit.finish()


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%s.jpg" % tag), 0.94)


func _path(side: int) -> PackedVector3Array:
	var start := CastleMap.at(side, Vector3(10.6, 0, z))
	var goal := CastleMap.at(side, Vector3(21.8, 3, z))
	return NavigationServer3D.map_get_path(arena._nav, start, goal, true)


func _direct(side: int) -> bool:
	var path := _path(side)
	print("  side ", side, " path ", path)
	for point in path:
		if absf(point.z - z) > 1.25:
			return false
	return path.size() >= 2


func _slice() -> void:
	var wall: Node3D = arena.walls[1]
	var slice: Node3D = wall.sections[0]
	a.spawn(Vector3(10.4, 0.1, z), PI * 0.5)
	b.spawn(Vector3(8.9, 0.1, -2.85), -0.35)
	await kit.seconds(0.65)
	await _photo("01_sealed")
	kit.check(not wall.is_open() and not _direct(1), "bot map requires a detour")
	kit.axis(JOY_AXIS_LEFT_X, 1.0)
	await kit.seconds(0.8)
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	kit.check(a.global_position.x < 12.52 and a.global_position.x > 11.4 and a.global_position.y < 0.3, "cake stops a running player")
	kit.check(mode.prompt(a) == &"punch", "show a player how to break in")
	var last: float = slice.left
	for index in 3:
		await kit.pad(JOY_BUTTON_X)
		await kit.frames(4)
		kit.check(slice.left < last, "punch %d took a bite, %.1f left" % [index + 1, slice.left])
		last = slice.left
		await _photo("0%d_hit" % (index + 2))
		await kit.seconds(0.39)
	kit.check(wall.is_open() and slice.collision_layer == 0 and mode.count("breaches") == 1, "third punch opens a real side entrance")
	kit.check(mode.prompt(a) != &"punch", "retire the hint after the break")
	kit.check(not arena.walls[0].is_open() and not _direct(0), "the other side is still sealed")
	kit.check(wall.entrance.enabled and _direct(1), "the route opened for bots")
	await _photo("05_open")
	kit.axis(JOY_AXIS_LEFT_X, 1.0)
	var up: bool = await kit.until(func() -> bool: return a.global_position.x > 14.7, 1.4)
	kit.check(up and absf(a.global_position.y - CastleMap.floor_at(a.global_position.x, z)) < 0.2, "feet meet the visible wafer")
	await _photo("06_wafer")
	var through: bool = await kit.until(func() -> bool: return a.global_position.x > 18.0, 1.7)
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	kit.check(through and absf(a.global_position.y - CastleMap.HIGH) < 0.25, "on the deck without a jump")
	await _photo("07_top")


func _chase() -> void:
	var king: Node3D = mode.kings[1]
	a.spawn(king.home + Vector3(-1.22, 0.12, 0), PI * 0.5)
	b.spawn(Vector3(9.4, 0.1, z), PI * 0.5)
	await kit.seconds(0.45)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	kit.check(await kit.until(func() -> bool: return a.holding() == king, 1.0), "a thief with the king")
	b.is_bot = true
	var brain: RefCounted = load("res://front/bots/bot.gd").new(b, game, 2)
	game.bots.append(brain)
	brain.begin_round()
	var used := false
	var pursued := false
	for frame in 300:
		await process_frame
		if frame % 24 == 0:
			print("  chase ", frame, " ", b.global_position.snapped(Vector3.ONE * 0.05))
		if b.global_position.x > 13.6 and b.global_position.x < 15.9 and absf(b.global_position.z - z) < 1.4:
			used = true
		if b.global_position.x > 18.0 and b.global_position.y > 2.7:
			pursued = true
			break
	kit.check(used and pursued, "defender chases the thief up the new ramp")
	await _photo("08_chase")
	game.bots.clear()
	b.is_bot = false
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)


func _other_side() -> void:
	var left: Node3D = arena.walls[0]
	var bomb: RigidBody3D = mode.pumpkins()[0]
	bomb.global_position = Vector3(-11.72, 0.58, z)
	bomb.linear_velocity = Vector3.ZERO
	bomb.light(b)
	bomb._lit = 4.85
	await kit.seconds(0.6)
	kit.check(left.is_open() and _direct(0), "a live pumpkin opens the mirrored route")
	kit.check(mode.count("breaches") == 2, "one breach per castle")
	arena.begin_round()
	await kit.frames(5)
	kit.check(not _direct(0) and not _direct(1), "rematch shuts both routes")
	for side in 2:
		for section in arena.walls[side].sections:
			kit.check(section.left == section.maximum and section.collision_layer != 0, "wall %d/%d restored" % [side, section.index])


func _raid() -> void:
	mode.kings[1].reset()
	a.spawn(Vector3(-21.4, 3.2, 0), PI * 0.5)
	a.team = 1
	b.spawn(Vector3(9.4, 0.1, z), PI * 0.5)
	b.team = 0
	b.is_bot = true
	mode._bots.reset()
	mode._bots.jobs[b] = 0
	mode._bots._until[b] = mode.played + 9.0
	var brain: RefCounted = load("res://front/bots/bot.gd").new(b, game, 2)
	game.bots.append(brain)
	brain.begin_round()
	var opened: bool = await kit.until(func() -> bool: return arena.walls[1].is_open(), 6.0)
	print("  raid ", b.global_position, " cake left ", arena.walls[1].sections[0].left)
	kit.check(opened, "a bot raider knows how to break in")
	if opened:
		kit.check(await kit.until(func() -> bool: return b.global_position.x > 18.0 and b.global_position.y > 2.8, 3.5), "the raider takes the new route immediately")
		var down: Vector3 = arena.path_step(Vector3(14.8, 1.6, z), Vector3(-20, 3, -2))
		kit.check(down.x < 12.5 and absf(down.z - z) < 0.2, "the shortcut works both ways")
