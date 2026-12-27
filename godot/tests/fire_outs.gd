extends SceneTree
## Where and why animals leave a level, one line each, and how long rounds last.
## godot --headless --fixed-fps 60 --path godot -s tests/fire_outs.gd -- level=fire seed=1 [rounds=2]

var args := {level = "fire", seed = "1", rounds = "2"}
var ended := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "outs_%s%s" % [args.level, args.seed])
	await kit.open_game()
	seed(args.seed.to_int())
	var bus := root.get_node("Bus")
	var last := {}
	bus.connect(&"hit", func(who: Node, by: Node, move: StringName, power: float, _p: Vector3, _d: Vector3) -> void:
		last[who] = "%s %.1f by %s at %s" % [move, power, by.seat if by else "-", who.center().snapped(Vector3.ONE * 0.1)])
	bus.connect(&"fell_out", func(who: Node, _by: Node) -> void:
		print("  %5.1f s seat %d out at %s  last: %s" % [kit.main.game.arena.map.clock, who.seat, who.center().snapped(Vector3.ONE * 0.1), last.get(who, "nothing")]))
	bus.connect(&"round_ended", func(_winner: Node) -> void:
		ended += 1
		print("round ended at %.0f s" % kit.main.game.arena.map.clock))
	var at: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true)
	for frame in 60 * 170:
		if ended >= args.rounds.to_int():
			break
		await process_frame
	quit()
