extends SceneTree
## How often rounds between good bots would be shown again, and why. Numbers, not a pass/fail test.
## -- [level=ruins] [rounds=4] [mode=stand] [bots=8] [seed=1]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {level = "ruins", rounds = "4", mode = "stand", bots = "8", seed = "1"}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "often")
	await kit.open_game()
	seed(args.seed.to_int())
	var main: Node = kit.main
	var place: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	await kit.fight([], range(args.bots.to_int()), {wins = 99, arena = place, level = 2, mode = StringName(args.mode)})
	var shown := 0
	var played := 0
	var told: Array[String] = []
	while played < args.rounds.to_int():
		var game: Node = main.game
		if not await kit.until(func() -> bool: return game.phase == 4, 180.0):
			print("  a round went on for ever")
			break
		played += 1
		var show: Node = main._replay_show
		var wanted: bool = show.is_wanted()
		shown += 1 if wanted else 0
		told.append("%s %.1f%s" % [show.moment.move, show.moment.points, "*" if wanted else ""] if show.moment else "nothing")
		print("  round %d: %s, %d s" % [played, told[-1], 100 - int(game.clock)])
		await kit.until(func() -> bool: return game.phase == 3, 20.0)
	print("%s %s: %d of %d rounds shown again. %s" % [args.level, args.mode, shown, played, told])
	await kit.finish()
