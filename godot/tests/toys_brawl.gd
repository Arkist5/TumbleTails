extends SceneTree
## Eight bots and far too many toys, until every kind has been fetched and used, and nothing is left behind.
## godot --headless --fixed-fps 60 --path godot -s tests/toys_brawl.gd -- [level=ruins] [seed=1] [seconds=150]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {level = "ruins", seed = "1", seconds = "150"}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "toys_brawl_" + args.level)
	await kit.open_game()
	seed(args.seed.to_int())
	var bus := root.get_node("Bus")
	var taken := {}
	var used := {}
	var hit := {}
	var moments := {}
	var alone := []
	bus.connect(&"grabbed", func(_who: Node, what: Node) -> void:
		if &"kind" in what and &"uses" in what:
			taken[what.kind] = taken.get(what.kind, 0) + 1)
	bus.connect(&"swung", func(_who: Node, move: StringName) -> void:
		if move.begins_with("toy_"):
			used[move] = used.get(move, 0) + 1)
	bus.connect(&"hit", func(_t: Node, _b: Node, move: StringName, _p: float, _at: Vector3, _d: Vector3) -> void:
		if move.begins_with("toy_"):
			hit[move] = hit.get(move, 0) + 1)
	bus.connect(&"arena_moment", func(id: StringName, _at: Vector3, _power: float) -> void:
		if id.begins_with("toy_"):
			moments[id] = moments.get(id, 0) + 1)
	bus.connect(&"fell_out", func(who: Node, by: Node) -> void:
		alone.append("%s%s" % [who.animal, "" if by else " alone"]))
	var at: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	kit.check(await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at, level = 2}, true), "a match starts")
	var game: Node = kit.main.game
	var drops: Node = game.get_children().filter(func(node: Node) -> bool: return node.has_method(&"find_spot"))[0]
	var slowest := 0
	var nowhere := 0
	var sent := 0
	for frame in args.seconds.to_int() * 60:
		await process_frame
		if taken.size() == 12 and used.size() >= 10 and hit.size() >= 9:
			print("  all of them within %d s" % (frame / 60))
			break
		if frame % 100 != 0 or game.phase != 3:
			continue
		var spot: Vector3 = drops.find_spot()
		var before := Time.get_ticks_usec()
		drops.call(&"_try_somewhere")
		slowest = maxi(slowest, Time.get_ticks_usec() - before)
		if spot == Vector3.INF:
			nowhere += 1
			continue
		sent += 1
		drops.send(drops.draw(), spot)
	print("  sent %d, nowhere to land %d times, one look took at most %.1f ms" % [sent, nowhere, slowest / 1000.0])
	print("  taken ", taken)
	print("  used ", used)
	print("  hits ", hit)
	print("  moments ", moments)
	print("  out ", alone)
	kit.check(taken.size() >= 11, "bots fetch %d kinds" % taken.size())
	# In the temple the floor is under water half of the time: fewer toys come down, and one kind may stay unused.
	var wet: bool = args.level == "water"
	kit.check(used.size() >= (7 if wet else 8), "and use %d of the ten that are swung or shot" % used.size())
	kit.check(hit.size() >= (5 if wet else 7), "and hit somebody with %d" % hit.size())
	kit.check(nowhere <= sent * (2 if wet else 1), "there is mostly somewhere to land")
	kit.main.leave_match() if kit.main.has_method("leave_match") else kit.main.call(&"_end_match")
	await kit.frames(10)
	kit.check(root.find_children("*", "Toy", true, false).is_empty(), "nothing is left behind")
	await kit.finish()
