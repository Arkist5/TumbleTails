extends SceneTree
## Bots play the modes that share the ordinary arenas among themselves. godot -s tests/mode_bots.gd -- [arena] [bots] [mode]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var place := StringName(args[0]) if args else &"ruins"
	var count := int(args[1]) if args.size() > 1 else 4
	var way := StringName(args[2]) if args.size() > 2 else &"tick"
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "bots")
	await kit.open_game()
	var main: Node = kit.main
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people = [] as Array[int]
	setup.bots.assign(range(count))
	setup.wins = 3
	setup.level = 2
	setup.mode = way
	setup.arena = setup.level_named(place)
	var moments := {}
	root.get_node("Bus").mode_moment.connect(func(id: StringName, _point: Vector3, _power: float) -> void: moments[id] = moments.get(id, 0) + 1)
	main.start_match(setup)
	for number in 1:
		await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and main.game.round_number == number + 1)
		var began: int = Engine.get_process_frames()
		moments.clear()
		await kit.until(func() -> bool: return main.game.phase > 3, 130.0)
		print("  %s %s, %d bots: %.0f s %s" % [way, place, count, (Engine.get_process_frames() - began) / 60.0, moments])
		kit.check(main.game.phase > 3, "round %d finishes" % (number + 1))
	await kit.finish()
