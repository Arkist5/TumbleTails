extends SceneTree
## Bots play whole games of Paw Ball: no errors, goals at both ends, the winner is the side with more.
## godot --headless --fixed-fps 60 --path godot -s tests/ball_match.gd -- [seed=1] [games=1] [people=0] [bots=8] [level=1]
## watch=60 only watches a minute of play and prints what happened.

var args := {seed = "1", games = "1", people = "0", bots = "8", level = "1", teams = "0", wins = "3", watch = "0"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "ball_match_" + args.seed)
	await kit.open_game()
	seed(args.seed.to_int())
	var people: Array = range(args.people.to_int())
	var bots: Array = range(2, 2 + args.bots.to_int())
	var started: bool = await kit.fight(people, bots, {mode = &"ball", wins = args.wins.to_int(), level = args.level.to_int(), teams = args.teams == "1"}, true)
	kit.check(started, "a game starts")
	var game: Node = kit.main.game
	var mode: Node = game.mode
	var moments := {}
	var outs := [0]
	var kos := [0]
	var shots := [{}]
	var bus := root.get_node("Bus")
	bus.connect(&"mode_moment", func(id: StringName, _at: Vector3, _power: float) -> void: moments[id] = moments.get(id, 0) + 1)
	bus.connect(&"fell_out", func(_who: Node, _by: Node) -> void: outs[0] += 1)
	bus.connect(&"knocked_out", func(_who: Node, _by: Node, _s: float) -> void: kos[0] += 1)
	mode.ball.kicked.connect(func(_by: Node, move: StringName, _speed: float) -> void: shots[0][move] = shots[0].get(move, 0) + 1)
	if args.has("shots"):
		mode.ball.kicked.connect(func(by: Node, move: StringName, speed: float) -> void:
			var at: Vector3 = mode.ball.global_position
			var go: Vector3 = mode.ball.linear_velocity
			var line := ParkMap.goal_way(by.team) * ParkMap.line
			var toward: bool = go.x * signf(line) > 1.0
			print("    %5.1f %d %-9s job %s at (%5.1f, %4.1f) y %.1f speed %4.1f up %4.1f %s" % [mode._played, by.team, move, mode._bots.jobs.get(by, -1), at.x, at.z, at.y, speed, go.y, "crosses z %.1f" % (at.z + go.z / go.x * (line - at.x)) if toward else "BACK"]))
	var total := [0, 0]
	for index in args.games.to_int():
		var frames := 0
		var far := 0.0
		var time_at := [0, 0, 0]
		while game.winner == null and frames < 60 * (args.watch.to_int() if args.watch != "0" else 400):
			await process_frame
			frames += 1
			var x: float = mode.ball.global_position.x
			time_at[0 if x < -3.7 else 2 if x > 3.7 else 1] += 1
			far += mode.ball.linear_velocity.length()
		if args.watch == "0":
			kit.check(game.winner != null, "game %d ends by itself after %.0f s, %d - %d%s" % [index + 1, frames / 60.0, mode.score[0], mode.score[1], " in golden goal" if mode.golden else ""])
		if game.winner:
			var team: int = game.winner.team
			kit.check(mode.score[team] > mode.score[1 - team], "the side with more goals wins")
			kit.check(mode.goals_made.size() == mode.score[0] + mode.score[1], "every goal counted once")
			kit.check(mode.headline() != "", mode.headline())
		for side in 2:
			total[side] += mode.score[side]
		print("  goals ", mode.goals_made.map(func(goal: Dictionary) -> String: return "%d%s %s @%.0f" % [goal.team, " OWN" if goal.own else "", game.name_of(goal.by) if goal.by else "-", goal.at]))
		print("  ball thirds %s, mean speed %.1f, outs %d, knock-outs %d, shots %s" % [time_at.map(func(n: int) -> int: return roundi(100.0 * n / maxf(1, frames))), far / maxf(1, frames), outs[0], kos[0], shots[0]])
		print("  moments ", moments)
		if args.watch == "0":
			print("  emotes ", game.tally.counts.map(func(count: Dictionary) -> int: return int(count.get("emotes", 0))), " saves ", game.tally.counts.map(func(count: Dictionary) -> int: return int(count.get("saves", 0))))
		if index + 1 < args.games.to_int():
			kit.check(await kit.until(func() -> bool: return kit.page() == "results", 10.0), "the podium follows")
			await kit.seconds(1.5)
			await kit.pad(JOY_BUTTON_A)
			kit.check(await kit.until(func() -> bool: return kit.main.place == 1 and game.phase == 3, 8.0), "a rematch starts")
			kit.check(mode.score == [0, 0] and not mode.golden and game.winner == null, "from nil - nil")
	print("  total ", total)
	await kit.finish()
