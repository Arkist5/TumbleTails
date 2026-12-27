extends SceneTree
## Nothing pops: hammers an animal with random orders and interruptions and measures how far every bone
## moves and turns between ticks, in the world and in the animal's own space. Also catches NaNs, sheared bones and stretched limbs.
## A strike never cuts into another strike before it has recovered, except the second punch of a one-two, because the
## game never allows it. Everything else interrupts everything at any moment.
## seeds=3 seconds=40 are the defaults; `from=` picks the first seed, `loud` prints the worst moments.

const DT := 1.0 / 120.0
## Metres a paw, foot or head may travel in one tick beyond the body's own movement, and degrees a bone may turn.
## A lunge carries the paw 0.27 m a tick at its fastest and a snap turn alone 0.2; real pops measured
## 0.36 m and 72 degrees up. A tightly folded shin whipping under a low hip honestly reaches 65.
const MOST_MOVE := 0.32
const MOST_TURN := 66.0

var _failed := 0
## Fighter.State, read late: a script given with -s is compiled before the Bus that Fighter needs exists.
var _states: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_states = load("res://fighter/fighter.gd").State
	var seeds := 3
	var seconds := 40.0
	var loud := false
	var first := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seeds="):
			seeds = arg.substr(6).to_int()
		elif arg.begins_with("seconds="):
			seconds = arg.substr(8).to_float()
		elif arg.begins_with("from="):
			first = arg.substr(5).to_int()
		elif arg == "loud":
			loud = true
	for number in range(first, first + seeds):
		_hammer(number, seconds, loud)
	quit(1 if _failed else 0)


func _hammer(number: int, seconds: float, loud: bool) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 100 + number
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	actor.animal = number * 5 % 12
	if number % 2:
		actor.height = func(x: float, z: float) -> float: return 0.3 * sin(x * 0.7) + 0.35 * sin(z * 0.5)
	root.add_child(actor)
	var motion: Node = actor.motion
	var names: Array = load("res://motion/moves.gd").names().filter(func(n: String) -> bool:
		return not (n in ["air", "skid", "held", "hang", "limp", "charge", "guard", "reach", "hold"] or n.begins_with("up_")))
	var watched: Array[int] = []
	for bone in ["hips", "chest", "head", "hand_L", "hand_R", "forearm_L", "forearm_R", "shin_L", "shin_R", "foot_L", "foot_R"]:
		watched.append(motion.rig.bone(bone))
	var before: Array[Transform3D] = []
	var worst_move := 0.0
	var worst_turn := 0.0
	var said_move := ""
	var said_turn := ""
	var last_order := ""
	var next := 0.5
	var busy_until := 0.0
	var ticks := int(seconds / DT)
	for tick in ticks:
		var now := tick * DT
		if now >= next:
			next = now + random.randf_range(0.03, 0.7)
			last_order = _order(actor, motion, random, names, now)
		if actor.state == _states.KNOCKED_OUT and random.randf() < 0.02:
			motion.get_up(random.randf() < 0.5)
			actor.state = _states.RECOVERING
			busy_until = now + 0.8
			last_order = "get_up"
		elif actor.state == _states.RECOVERING and now > busy_until:
			actor.state = _states.ACTIVE
		actor.tick(DT)
		var pose: Array[Transform3D] = motion.pose
		var after: Array[Transform3D] = []
		for bone in watched:
			var at: Transform3D = motion.frame * pose[bone]
			after.append(at)
			if not at.is_finite() or absf(at.basis.determinant() - 1.0) > 0.01:
				_fail("broken bone %s at %.3f after %s" % [bone, now, last_order])
				return
		if not before.is_empty():
			var slid: Vector3 = actor.speed * DT
			for i in watched.size():
				var move := (after[i].origin - before[i].origin - slid).length()
				var turn := rad_to_deg(before[i].basis.get_rotation_quaternion().angle_to(after[i].basis.get_rotation_quaternion()))
				if loud and (move > MOST_MOVE or turn > MOST_TURN):
					print("  %.3f %s bone %d move %.3f turn %.1f (%s, %s)" % [now, last_order, watched[i], move, turn, motion.playing(), motion.base])
				if move > worst_move:
					worst_move = move
					said_move = "%s bone %d t %.3f" % [last_order, watched[i], now]
				if turn > worst_turn:
					worst_turn = turn
					said_turn = "%s bone %d t %.3f" % [last_order, watched[i], now]
		before = after
		if actor.global_position.y < -20.0:
			actor.global_position = Vector3.ZERO
	print("seed %d: worst move %.3f m (%s), worst turn %.1f deg (%s)" % [number, worst_move, said_move, worst_turn, said_turn])
	if worst_move > MOST_MOVE or worst_turn > MOST_TURN:
		_fail("a pop on seed %d" % number)
	actor.free()


func _order(actor: Node3D, motion: Node, random: RandomNumberGenerator, names: Array, _now: float) -> String:
	var inputs: RefCounted = motion.inputs
	var pick := random.randi_range(0, 13)
	if actor.state in [_states.KNOCKED_OUT, _states.RECOVERING]:
		return "wait"
	actor.state = _states.ACTIVE
	actor.float_free = false
	match pick:
		0, 1, 2:
			var way := random.randf_range(0, TAU)
			actor.intent.move = Vector2(sin(way), cos(way)) * (1.0 if random.randf() < 0.7 else 0.3)
			actor.intent.run = random.randf() < 0.5
			return "move"
		3:
			actor.intent.move = Vector2.ZERO
			return "stop"
		4, 5, 6:
			var move: StringName = names[random.randi() % names.size()]
			if _too_soon(motion, move):
				return "wait"
			motion.play(move, 1 if random.randf() < 0.5 else -1)
			return move
		7:
			var hits: Array = Tuning.ATTACKS.keys()
			var move: StringName = hits[random.randi() % hits.size()]
			if _too_soon(motion, move):
				return "wait"
			actor.strike_out(move, 1 if random.randf() < 0.5 else -1)
			return move
		8:
			if actor.grounded:
				actor.jump()
			return "jump"
		9:
			actor.intent.guard = not actor.intent.guard
			return "guard"
		10:
			inputs.holding = not inputs.holding
			inputs.carry = random.randf()
			return "hold"
		11:
			inputs.charge = 0.0 if inputs.charge > 0.0 else random.randf_range(0.1, 1.0)
			return "charge"
		12:
			inputs.edge = Vector3.ZERO if inputs.edge != Vector3.ZERO else Vector3(1, 0, 0)
			inputs.dizzy = random.randf()
			root.get_node("Bus").hit.emit(actor, null, &"punch", 8.0, Vector3.ZERO, Vector3(random.randf() - 0.5, 0, random.randf() - 0.5))
			return "hit"
	actor.state = [_states.HELD, _states.HANGING, _states.KNOCKED_OUT][random.randi() % 3]
	actor.float_free = actor.state != _states.KNOCKED_OUT
	return "state"


func _too_soon(motion: Node, move: StringName) -> bool:
	var busy: StringName = motion.playing()
	if not (Tuning.ATTACKS.has(move) and Tuning.ATTACKS.has(busy)):
		return false
	return not (move == &"punch" and busy == &"punch" and motion._move_time >= 0.23)


func _fail(why: String) -> void:
	_failed += 1
	printerr("FAIL ", why)
