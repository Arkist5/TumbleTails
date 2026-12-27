extends SceneTree
## Play each animal's whole defeat on both sides. Check the feet and paws through the last beat and
## the handover, then ask for the same move as a match and the podium do. Use `loud` for measurements.

const DT := 1.0 / 120.0
const MENU_DT := 1.0 / 60.0
## The same allowance as motion_paws for two soft surfaces pressing together.
const SQUEEZE := 0.07
const APART := 2.0 * MotionRig.PAW_ROOM - SQUEEZE
## The wings are the fastest part of the cast. Pip flaps at just under 12 m/s.
const MOST_SPEED := 14.0

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(20261226)
	var moves: GDScript = load("res://motion/moves.gd")
	var flavours: GDScript = load("res://motion/flavour.gd")
	var seen := {}
	for animal in Roster.ANIMALS.size():
		var flavour: RefCounted = flavours.of(animal)
		var move: StringName = flavour.loses
		_check(move == StringName("defeat_" + flavour.id) and not seen.has(move), "%s needs its own defeat" % flavour.id)
		if not moves.has(move):
			_check(false, "missing %s" % move)
			continue
		var clip: RefCounted = moves.find(move)
		_check(not seen.values().has(clip), "%s reuses another animal's clip" % move)
		seen[move] = clip
		_check(clip.soft and not clip.loops and clip.again == &"", "%s should release on input and finish on its own" % move)
		_play(animal, move, clip, 1, DT)
		_play(animal, move, clip, -1, MENU_DT)
		_match(animal, move)
		_podium(animal, move, clip.length)
	print("motion_defeat: ", "%d failed" % _failed if _failed else "%d animals, both sides, all well" % seen.size())
	quit(1 if _failed else 0)


func _check(good: bool, what: String) -> void:
	if not good:
		_failed += 1
		printerr("FAIL ", what)


func _actor(animal: int, quiet := true) -> Node3D:
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	actor.animal = animal
	actor.quiet = quiet
	root.add_child(actor)
	return actor


func _paw(rig: MotionRig, i: int) -> Vector3:
	return rig.paw(i) + rig._arm[i].along * MotionRig.PAW


func _play(animal: int, move: StringName, clip: RefCounted, side: int, dt: float) -> void:
	var actor := _actor(animal)
	var motion: Node = actor.motion
	var rig: MotionRig = motion.rig
	var feet := [rig.bone("foot_L"), rig.bone("foot_R")]
	var fit: Array[Basis] = []
	for foot: int in feet:
		fit.append(rig.source.get_bone_global_rest(foot).basis.inverse())
	var idle := INF
	for tick in roundi(3.6 / dt):
		actor.tick(dt)
		idle = minf(idle, _paw(rig, 0).distance_to(_paw(rig, 1)))
	var start := [rig.ankle_of(0), rig.ankle_of(1)]
	var last := [rig.head.origin, rig.paw(0), rig.paw(1)]
	var fastest := 0.0
	var lowest := 0.0
	var drift := 0.0
	var closest := INF
	var contact_time := 0.0
	var deepest := 0.0
	var faces := {}
	var thumps := 0
	var lifted := false
	motion.play(move, side)
	for tick in ceili((clip.length + 0.3) / dt):
		actor.tick(dt)
		if motion.playing() == move:
			faces[actor.skin.feeling] = true
		var frame := [rig.head.origin, rig.paw(0), rig.paw(1)]
		for part in frame.size():
			var point: Vector3 = frame[part]
			if not point.is_finite():
				_check(false, "%s has a broken pose at %.3f s" % [move, tick * dt])
				actor.free()
				return
			fastest = maxf(fastest, point.distance_to(last[part]) / dt)
		last = frame
		for i in 2:
			var foot: Transform3D = motion.pose[feet[i]]
			var level := foot.basis * fit[i]
			for z: float in [MotionRig.BALL, MotionRig.HEEL]:
				var sole := foot.origin + level * Vector3(0, -MotionRig.ANKLE, z)
				lowest = minf(lowest, sole.y)
			# Mochi thumps the lead foot. The supporting foot must stay put through all three.
			if move == &"defeat_bun" and (i == 0) == (side == 1):
				var up := foot.origin.y > MotionRig.ANKLE + 0.065
				if up and not lifted:
					thumps += 1
				lifted = up
			else:
				drift = maxf(drift, foot.origin.distance_to(start[i]))
			var from_head := rig.head.affine_inverse() * _paw(rig, i) - MotionRig.HEAD_MIDDLE
			var room := rig.head_size + Vector3.ONE * MotionRig.PAW_ROOM
			var distance := (from_head / room).length()
			if distance < 1.0:
				deepest = maxf(deepest, room.length() if distance == 0.0 else from_head.length() * (1.0 / distance - 1.0))
		var apart := _paw(rig, 0).distance_to(_paw(rig, 1))
		if apart < closest:
			closest = apart
			contact_time = tick * dt
	var label := "%s at %d Hz" % [move, roundi(1.0 / dt)]
	_check(faces.size() >= 3, "%s has little expression" % label)
	_check(motion.playing() != move, "%s is still going" % label)
	_check(drift < 0.03, "%s shifts a planted foot %.3f m" % [label, drift])
	_check(lowest > -0.01, "%s sole goes %.3f m below ground" % [label, -lowest])
	_check(fastest < MOST_SPEED, "%s head or wrist travels %.2f m/s" % [label, fastest])
	_check(idle >= APART, "%s starts with paws only %.3f m apart" % [label, idle])
	_check(closest >= APART, "%s paws are only %.3f m apart at %.3f s" % [label, closest, contact_time])
	_check(deepest <= SQUEEZE, "%s paw buried %.3f m in a cheek" % [label, deepest])
	if move == &"defeat_bun":
		_check(thumps == 3, "%s only managed %d thumps" % [label, thumps])
	if OS.get_cmdline_user_args().has("loud"):
		print("%-25s drift %.3f  sole %.3f  speed %.2f  paws %.3f  cheek %.3f  idle %.3f" % [label, drift, lowest, fastest, closest, deepest, idle])
	actor.free()


func _match(animal: int, move: StringName) -> void:
	var actor := _actor(animal, false)
	var winner := _actor((animal + 1) % Roster.ANIMALS.size())
	var bus := root.get_node("Bus")
	# Settle after spawn before the result arrives.
	for tick in 60:
		actor.tick(DT)
	bus.round_ended.emit(winner)
	for button: String in ["move", "jump", "punch", "kick", "headbutt", "grab", "guard"]:
		for tick in 80:
			actor.tick(DT)
		# Match asks everyone left on their feet to take a bow. It must not restart the reaction.
		var elapsed: float = actor.motion.clip_time()
		bus.emoted.emit(actor, 2)
		_check(actor.motion.playing() == move, "survivor plays %s instead of %s" % [actor.motion.playing(), move])
		_check(elapsed > 0.0 and actor.motion.clip_time() == elapsed, "the bow restarted %s" % move)
		actor.intent.set(button, Vector2(0, 0.2) if button == "move" else true)
		actor.tick(DT)
		_check(actor.motion.playing() != move, "%s ignored %s" % [move, button])
		actor.intent.set(button, Vector2.ZERO if button == "move" else false)
	for tick in 80:
		actor.tick(DT)
	bus.round_started.emit(2)
	actor.tick(DT)
	_check(actor.motion.playing() == &"", "%s carried into the next round" % move)
	winner.free()
	actor.free()


func _podium(animal: int, move: StringName, duration: float) -> void:
	var mascot: Node3D = load("res://front/stage/mascot.gd").new(animal)
	root.add_child(mascot)
	mascot.set_process(false)
	var motion: Node = mascot._puppet.motion
	var reluctant: bool = motion.flavour.id in ["coon", "fox", "cat"]
	_check(mascot.applause() == (&"slow_clap" if reluctant else &"clap"), "%s changed its applause" % move)
	mascot.play(&"sulk")
	var frames := 0
	for tick in ceili((duration + 0.5) / MENU_DT):
		mascot._process(MENU_DT)
		if motion.playing() == move:
			frames += 1
	_check(absf(frames * MENU_DT - duration) < 2 * MENU_DT, "podium cut %s short" % move)
	_check(motion.playing() == &"sulk", "%s didn't settle after losing" % move)
	mascot.free()
