extends SceneTree
## Every attack, both sides, thrown from calm, on the run and out of other moves, is straight and at (almost)
## its furthest exactly at `extend`, and wound up behind the body before that.

const DT := 1.0 / 120.0

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for move: StringName in Tuning.ATTACKS:
		for side in [1, -1]:
			for before in ["calm", "run", "guard", "combo", "charge"]:
				_throw(move, side, before)
	quit(1 if _failed else 0)


func _throw(move: StringName, side: int, before: String) -> void:
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	root.add_child(actor)
	var motion: Node = actor.motion
	match before:
		"run":
			actor.intent.move = Vector2(0, 1)
			actor.intent.run = true
		"guard": actor.intent.guard = true
		"charge": motion.inputs.charge = 1.0
	for tick in 90:
		actor.tick(DT)
		if before == "combo" and tick == 45:
			actor.strike_out(&"punch", -side)
	actor.intent.guard = false
	motion.inputs.charge = 0.0
	actor.strike_out(move, side)
	var t: Dictionary = Tuning.ATTACKS[move]
	var bone: int = motion.rig.bone(motion.striker(move, side))
	var at_extend := 0.0
	var best := -INF
	var least := INF
	var straight := 0.0
	var best_time := 0.0
	for tick in roundi(t.recover / DT):
		actor.tick(DT)
		var now := (tick + 1) * DT
		var forward: float = motion.pose[bone].origin.z
		if now <= t.load + DT:
			least = minf(least, forward)
		if forward > best:
			best = forward
			best_time = now
		if absf(now - t.extend) <= DT * 0.5:
			at_extend = forward
			straight = _straight(motion, move, side)
	var ok := at_extend > best * 0.88 and at_extend > 0.42 and at_extend - least > 0.35 and straight > 0.965
	if side == 1 or not ok:
		print("%-9s %+d %-6s forward %.2f at extend, best %.2f at %.3f (extend %.3f), drawn back to %.2f, straight %.3f" % [move, side, before, at_extend, best, best_time, t.extend, least, straight])
	if not ok:
		_failed += 1
		printerr("FAIL ", move, " ", side, " ", before)
	actor.free()


func _straight(motion: Node, move: StringName, side: int) -> float:
	if move == &"headbutt":
		return 1.0
	var end := "_L" if side > 0 else "_R"
	var chain := ["upper_arm", "forearm", "hand"]
	if move in [&"kick", &"dropkick"]:
		chain = ["thigh", "shin", "foot"]
	var at: Array[Vector3] = []
	for part: String in chain:
		at.append(motion.pose[motion.rig.bone(part + end)].origin)
	return at[0].distance_to(at[2]) / (at[0].distance_to(at[1]) + at[1].distance_to(at[2]))
