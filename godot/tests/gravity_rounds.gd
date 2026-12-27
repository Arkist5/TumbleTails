extends SceneTree
## Whole rounds with a bot in every seat, people's included: how long they last and what knocks animals out.
## godot --headless --fixed-fps 60 --path godot -s tests/gravity_rounds.gd -- [seed=1] [rounds=2] [level=gravity]

var args := {seed = "1", rounds = "2", level = "gravity"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "gravity_rounds" + args.seed)
	await kit.open_game()
	seed(args.seed.to_int())
	var bus := root.get_node("Bus")
	var outs: Array[String] = []
	var alone := [0]
	var hits := {}
	var last := {}
	var ended := [0]
	var arena: Node
	bus.connect(&"hit", func(target: Node, _by: Node, move: StringName, _p: float, _a: Vector3, _d: Vector3) -> void:
		hits[move] = hits.get(move, 0) + 1
		last[target] = move)
	bus.connect(&"fell_out", func(who: Node, by: Node) -> void:
		alone[0] += 1 if by == null else 0
		outs.append("%.0fs %s%s" % [kit.main.game.arena.map.clock, last.get(who, &"-"), "" if by else " alone"]))
	bus.connect(&"round_ended", func(_w: Node) -> void: ended[0] += 1)
	var at: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true)
	var game: Node = kit.main.game
	arena = game.arena
	for seat in 2:
		kit.main.players.sit(seat, null)
		game.drive_seat(seat, 2)
	var rounds: int = args.rounds.to_int()
	for index in rounds:
		var goal: int = ended[0] + 1
		var frames := 0
		var before := outs.size()
		while ended[0] < goal and frames < 60 * 125:
			await process_frame
			frames += 1
		print("  round %d: %.0f s, out: %s" % [index + 1, frames / 60.0, ", ".join(outs.slice(before))])
		kit.check(ended[0] >= goal, "the round ends")
		await kit.until(func() -> bool: return kit.main.game == null or kit.main.game.phase == 3, 12.0)
	print("  hits ", hits)
	kit.check(alone[0] * 3 <= outs.size() + 2, "%d of %d went alone" % [alone[0], outs.size()])
	await kit.finish()
