extends SceneTree
## Bots fight, spread out, and only leave the arena when somebody helps them.

const LENGTH := 70.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "bots")
	await kit.open_game()
	var main: Node = kit.main
	var alone := []
	var falls := []
	var moves := {}
	var hits := [0]
	var bus := root.get_node("Bus")
	bus.fell_out.connect(func(fighter: Node, by: Node) -> void:
		falls.append(fighter)
		if by == null:
			alone.append("%s at %.0f s, %s" % [fighter.animal, main.game.clock, fighter.center().snapped(Vector3.ONE * 0.1)]))
	bus.swung.connect(func(_fighter: Node, move: StringName) -> void: moves[move] = moves.get(move, 0) + 1)
	bus.hit.connect(func(_t: Node, _b: Node, _m: StringName, _p: float, _at: Vector3, _d: Vector3) -> void: hits[0] += 1)
	bus.grabbed.connect(func(_f: Node, _t: Node3D) -> void: moves[&"grab"] = moves.get(&"grab", 0) + 1)
	bus.thrown.connect(func(_f: Node, _t: Node3D, _p: float) -> void: moves[&"throw"] = moves.get(&"throw", 0) + 1)
	await kit.fight([], [0, 1, 2, 3, 4, 5, 6, 7], {wins = 9, level = 1})
	var crowd := 0
	var looks := 0
	var high := 0
	for tick in int(LENGTH * 2.0):
		await kit.frames(30)
		if main.game == null or main.game.phase != 3:
			continue
		looks += 1
		var living: Array = main.game.living()
		if living.any(func(a: Node) -> bool: return a.is_grounded() and a.global_position.y > 1.2):
			high += 1
		if living.size() >= 6:
			for a: Node3D in living:
				if living.filter(func(b: Node3D) -> bool: return a.center().distance_to(b.center()) < 2.4).size() >= 5:
					crowd += 1
					break
	print("  %d falls, %d hits, moves %s, up high %d of %d looks" % [falls.size(), hits[0], moves, high, looks])
	kit.check(hits[0] > LENGTH * 0.25, "they hit each other")
	kit.check(falls.size() >= 5, "they knock each other out of the arena")
	kit.check(alone.size() <= maxi(1, falls.size() / 12), "nobody walks off by themselves %s" % [alone])
	kit.check(moves.get(&"throw", 0) > 0 and moves.size() >= 5, "they use their whole bag of tricks")
	kit.check(crowd < looks * 0.12, "they spread out (%d of %d looks were a heap)" % [crowd, looks])
	kit.check(high > 0, "they use the high ground")
	await kit.finish()
