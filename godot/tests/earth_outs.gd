extends SceneTree
## Plays rounds with eight bots and says when and why everybody went out, to tune the mountain.
## godot --headless --fixed-fps 60 --path godot -s tests/earth_outs.gd -- [seed=1] [rounds=3]

var args := {seed = "1", rounds = "3"}
var last := {}
var why := {}
var ended := 0
var stomps := 0
var thrown := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "earth_outs" + args.seed)
	await kit.open_game()
	seed(args.seed.to_int())
	var bus := root.get_node("Bus")
	var at: int = load("res://front/match/match_setup.gd").level_named(&"earth")
	bus.connect(&"hit", func(target: Node, _by: Node, move: StringName, _p: float, _at: Vector3, _d: Vector3) -> void:
		last[target] = move
		thrown += 1 if move == &"ripple" else 0)
	bus.connect(&"fell_out", func(who: Node, by: Node) -> void:
		var key := "%s%s" % [last.get(who, "walked"), "" if by else " alone"]
		why[key] = why.get(key, 0) + 1
		print("    %5.1f s  %s" % [kit.main.game.arena.map.clock, key]))
	bus.connect(&"arena_moment", func(id: StringName, _at: Vector3, _power: float) -> void: stomps += 1 if id == &"rumble_stomp" else 0)
	bus.connect(&"round_ended", func(_winner: Node) -> void: ended += 1)
	kit.check(await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true), "a match starts")
	var total := 0.0
	for index in args.rounds.to_int():
		last.clear()
		var frames := 0
		while ended <= index and frames < 60 * 130:
			await process_frame
			frames += 1
		total += frames / 60.0
		print("  round %d: %.0f s" % [index + 1, frames / 60.0])
		await kit.until(func() -> bool: return kit.main.game.phase == 3, 12.0)
	print("  average %.0f s, %d stomps threw %d, outs %s" % [total / args.rounds.to_int(), stomps, thrown, why])
	kit.check(total / args.rounds.to_int() > 25.0, "rounds last long enough to enjoy")
	await kit.finish()
