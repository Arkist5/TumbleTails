extends SceneTree
## One round with eight bots, told second by second: who swims, who goes out and what a tick costs.
## godot --headless --fixed-fps 60 --path godot -s tests/water_bots.gd -- [seed=1] [from=0] [until=95]

var args := {seed = "1", from = "0", until = "95"}
var ended := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "water_bots")
	await kit.open_game()
	seed(args.seed.to_int())
	var bus := root.get_node("Bus")
	var arena: Node
	bus.connect(&"round_ended", func(_winner: Node) -> void: ended = true)
	var at: int = load("res://front/match/match_setup.gd").level_named(&"water")
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true)
	arena = kit.main.game.arena
	bus.connect(&"fell_out", func(who: Node, by: Node) -> void: print("    %5.1f out seat %d by %s at %s" % [arena.map.clock, who.seat, by.seat if by else -1, who.center().snapped(Vector3.ONE * 0.1)]))
	# Jump ahead to look at the end of a round without waiting for the start of it.
	arena.map.clock = maxf(arena.map.clock, args.from.to_float())
	var started := Time.get_ticks_msec()
	var last := -10.0
	while not ended and arena.map.clock < args.until.to_float():
		await process_frame
		if arena.map.clock - last >= 5.0:
			last = arena.map.clock
			var swimming := 0
			var limp := 0
			for fighter in kit.main.game.living():
				swimming += 1 if arena.sea.in_water(fighter) else 0
				limp += 1 if fighter.is_limp() else 0
			var eye: Vector3 = root.get_camera_3d().global_position
			print("        camera %s, people %s" % [eye.snapped(Vector3.ONE * 0.1), kit.main.game.fighters.slice(0, 2).map(func(f: Node) -> Array: return [f.state, f.center().snapped(Vector3.ONE * 0.1), f.velocity().snapped(Vector3.ONE * 0.1)])])
			print("  %5.1f tide %.2f alive %d swimming %d limp %d  wall %.1f s" % [last, arena.map.level(), kit.main.game.living().size(), swimming, limp, (Time.get_ticks_msec() - started) / 1000.0])
	kit.check(ended, "the round ends by itself, at %.0f s" % arena.map.clock)
	await kit.finish()
