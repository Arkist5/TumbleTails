extends SceneTree
## Bots play the castle battle: no errors, kings get stolen, rescued, fed and flown, and somebody wins.
## godot --headless --fixed-fps 60 --path godot -s tests/castle_match.gd -- [seed=1] [people=0] [bots=6] [level=1] [wins=2]
## Add overtime=1 to start level with six seconds left. Use say=1 for a trace.

var args := {seed = "1", people = "0", bots = "6", level = "1", teams = "0", wins = "2", say = "0"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "castle_match_" + args.seed)
	await kit.open_game()
	seed(args.seed.to_int())
	var people: Array = range(args.people.to_int())
	var bots: Array = range(2, 2 + args.bots.to_int())
	var started: bool = await kit.fight(people, bots, {mode = &"castle", wins = args.wins.to_int(), level = args.level.to_int(), teams = args.teams == "1"}, true)
	kit.check(started, "a match starts")
	var game: Node = kit.main.game
	var mode: Node = game.mode
	var overtime: bool = args.get("overtime", "0") == "1"
	if overtime:
		game.clock = 6.0
	var tally := {outs = 0, kos = 0, falls = 0}
	var moments := {}
	var bus := root.get_node("Bus")
	bus.connect(&"mode_moment", func(id: StringName, _at: Vector3, _power: float) -> void: moments[id] = moments.get(id, 0) + 1)
	bus.connect(&"fell_out", func(_who: Node, _by: Node) -> void: tally.outs += 1)
	bus.connect(&"knocked_out", func(_who: Node, _by: Node, _s: float) -> void: tally.kos += 1)
	var lost := 0
	var peak := 0.0
	var steep := 0.0
	var launch := {}
	var began := Time.get_ticks_msec()
	var frames := 0
	var stuck := {}
	var spots := {}
	var worst := 0.0
	while game.winner == null and frames < 60 * 420:
		await process_frame
		frames += 1
		for king in mode.kings:
			var height: float = king.global_position.y
			if height > peak:
				peak = height
			if king.linear_velocity.y > steep:
				steep = king.linear_velocity.y
			if args.say == "1" and (height > 9.0 or absf(king.linear_velocity.y) > 20.0) and mode.played >= launch.get(king, 0.0):
				launch[king] = mode.played + 0.1
				print("    %5.2f king%d at %s speed %s flying %.2f carrier %s last %s" % [mode.played, king.side, king.global_position, king.linear_velocity, king._flying, king.carrier(), king.by])
			if not king.global_position.is_finite() or king.global_position.y > 16.0:
				lost += 1
		if frames % 120 == 0:
			for fighter in game.living():
				if spots.has(fighter) and fighter.global_position.distance_to(spots[fighter]) < 0.3 and not fighter.is_limp():
					stuck[fighter] = stuck.get(fighter, 0) + 1
					worst = maxf(worst, stuck[fighter] * 2.0)
					if args.say == "1" and stuck[fighter] > 2:
						print("    %5.1f %s side %d stands at %s, job %s, goal %s, holds %s" % [mode.played, game.name_of(fighter), fighter.team, fighter.global_position.snapped(Vector3.ONE * 0.1), mode._bots.jobs.get(fighter, -1), game.bots.filter(func(bot: RefCounted) -> bool: return bot.me == fighter).map(func(bot: RefCounted) -> int: return bot.goal), fighter.holding()])
				else:
					stuck[fighter] = 0
				spots[fighter] = fighter.global_position
		if args.say == "1" and frames % 300 == 0:
			print("    %5.1f  %s  kings %s  jobs %s" % [mode.played, mode.score, mode.kings.map(func(king: Node) -> String: return "%s b%d %s" % [king.global_position.snapped(Vector3.ONE * 0.1), king.bites, king.carrier() and king.carrier().team]), mode._bots.jobs.values()])
	kit.check(game.winner != null, "it ends by itself after %.0f s, %d - %d%s" % [frames / 60.0, mode.score[0], mode.score[1], " with golden king" if mode.golden else ""])
	if game.winner:
		var team: int = game.winner.team
		kit.check(mode.score[team] > mode.score[1 - team], "the side with more kings wins")
		kit.check(mode.headline() != "", mode.headline())
	kit.check(lost == 0, "no king was ever lost in space (peak %.2f m, climb %.2f m/s)" % [peak, steep])
	kit.check(worst < 16.0, "nobody stands about for long (longest %.0f s)" % worst)
	if overtime:
		kit.check(mode.golden and mode.count("points") == 1 and mode.count("steals") > 0, "tie settled by a single capture")
		print("  overtime seconds held ", mode.held)
	else:
		kit.check(mode.count("steals") > 0 and mode.count("cakes") > 0 and mode.count("shots") > 0, "kings stolen, fed, and catapults fired")
	print("  %.1f times as fast as life" % (frames / 60.0 * 1000.0 / (Time.get_ticks_msec() - began)))
	print("  counts ", mode.counts)
	print("  ", tally, " jobs ", mode._bots.dealt)
	print("  moments ", moments)
	await kit.finish()
