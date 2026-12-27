extends SceneTree
## What the level itself adds to a physics tick, in thousandths of a second, late in a busy round.
## godot --headless --fixed-fps 60 --path godot -s tests/gravity_cost.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "gravity_cost")
	await kit.open_game()
	var at: int = load("res://front/match/match_setup.gd").level_named(&"gravity")
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true)
	var arena: Node = kit.main.game.arena
	arena.pull.phase = 2
	arena.pull.left = 3.0
	arena.gravity.pull = 1
	var parts: Array[Node] = [arena, arena.gravity, arena.pull, arena.orrery]
	var total := 0
	var worst := 0
	var ticks := 0
	for i in 240:
		await physics_frame
		var start := Time.get_ticks_usec()
		for part in parts:
			part._physics_process(0.0)
		var took := Time.get_ticks_usec() - start
		total += took
		worst = maxi(worst, took)
		ticks += 1
	kit.check(total / ticks < 400, "the level's own scripts take %.3f ms a tick, %.3f at worst" % [total / 1000.0 / ticks, worst / 1000.0])
	await kit.finish()
