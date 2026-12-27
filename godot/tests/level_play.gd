extends SceneTree
## Plays whole rounds of any level with eight bots and says whether it works as a level.
## godot --headless --fixed-fps 60 --path godot -s tests/level_play.gd -- level=wind [seed=1] [rounds=2]

var args := {level = "ruins", seed = "1", rounds = "2"}
var outs := 0
var alone := 0
var moments := {}
var ended := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "level_" + args.level)
	await kit.open_game()
	seed(args.seed.to_int())
	var bus := root.get_node("Bus")
	bus.connect(&"fell_out", func(_who: Node, by: Node) -> void:
		outs += 1
		alone += 1 if by == null else 0)
	bus.connect(&"arena_moment", func(id: StringName, _at: Vector3, _power: float) -> void: moments[id] = moments.get(id, 0) + 1)
	bus.connect(&"round_ended", func(_winner: Node) -> void: ended += 1)
	var at: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	var nodes_before := get_node_count()
	kit.check(await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true), "a match starts")
	var arena: Node = kit.main.game.arena
	kit.check(arena.title != "" and String(arena.scene_file_path).contains(args.level), "it is the right level: %s" % arena.title)
	var standing := 0
	for spot: Transform3D in arena.spawn_points():
		var ray := PhysicsRayQueryParameters3D.create(spot.origin + Vector3.UP * 0.5, spot.origin + Vector3.DOWN * 0.6, 1)
		standing += 1 if root.world_3d.direct_space_state.intersect_ray(ray) and arena.is_safe(spot.origin, 1.0) else 0
	kit.check(arena.spawn_points().size() >= 8 and standing == arena.spawn_points().size(), "eight or more places to start, all on safe ground")
	var lengths: Array[float] = []
	var duels: Array[float] = []
	for index in args.rounds.to_int():
		var frames := 0
		var duel := 0
		var goal := ended + 1
		while ended < goal and frames < 60 * 130:
			await process_frame
			frames += 1
			if kit.main.game.phase == 3 and kit.main.game.living().size() == 2:
				duel += 1
		lengths.append(frames / 60.0)
		duels.append(duel / 60.0)
		kit.check(ended >= goal, "round %d ends by itself, after %.0f s" % [index + 1, frames / 60.0])
		await kit.until(func() -> bool: return kit.main.game == null or kit.main.game.phase == 3, 12.0)
	kit.check(outs >= 3 * args.rounds.to_int(), "animals go out: %d" % outs)
	kit.check(alone * 3 <= outs + 2, "most of them because of somebody else: %d of %d went alone" % [alone, outs])
	print("  rounds ", lengths, " s, of which the last two alone ", duels, " s")
	print("  moments ", moments)
	kit.main.leave_match() if kit.main.has_method("leave_match") else kit.main.call(&"_end_match")
	await kit.frames(10)
	kit.check(get_node_count() < nodes_before + 60, "nothing is left behind: %d nodes, %d before" % [get_node_count(), nodes_before])
	await kit.finish()
