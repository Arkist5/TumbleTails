class_name MotionScenes
## Scripted turns for the gallery and the film: each gives a floor, a start and what to press when.
## [seconds between film frames, script(fighter, tick, seconds), first film frame, floor]

const RAMP := 0.38


static func flat(_x: float, _z: float) -> float:
	return 0.0


static func slope(_x: float, z: float) -> float:
	return z * RAMP


static func side_slope(x: float, _z: float) -> float:
	return x * RAMP


static func steps(_x: float, z: float) -> float:
	return maxf(0.0, floorf(z / 0.45) * 0.17)


static func cliff(_x: float, z: float) -> float:
	return 0.0 if z < 0.6 else -99.0


static func lagoon(_x: float, _z: float) -> float:
	return -3.0


static func shore(_x: float, z: float) -> float:
	return -3.0 if z < 1.2 else 0.0


static func at(tick: int, seconds: float) -> bool:
	return tick == roundi(seconds * 120.0)


static func names() -> Array[String]:
	var out: Array[String] = []
	out.assign(all().keys())
	return out


static func _go(f: MotionStandIn, x: float, z: float, run := false) -> void:
	f.intent.move = Vector2(x, z)
	f.intent.run = run


static func _attack(move: StringName, side := 1, moving := 0.0) -> Array:
	var t: Dictionary = Tuning.ATTACKS[move]
	return [t.recover * 1.25 / 15.0, func(f: MotionStandIn, n: int, _s: float) -> void:
		if moving > 0.0:
			_go(f, 0, 1, moving > 5.0)
		if at(n, 0.4):
			_go(f, 0, 0)
			f.strike_out(move, side)
			if move == &"dropkick":
				f.speed.y = 3.4
				f.grounded = false
		, 0.4]


## Floats somebody as the temple's lagoon does, with the surface at 0.
static func _float(f: MotionStandIn, n: int, s: float, x := 0.0, z := 0.0, peril := 0.0, current := Vector3.ZERO) -> void:
	if at(n, 0.0):
		f.global_position = Vector3(0, -0.8, 0)
		f.speed = Vector3.ZERO
	var deep := -f.global_position.y
	f.grounded = false
	f.float_free = true
	f.speed.y += ((deep - 0.85 + 0.05 * sin(s * 4.2)) * 34.0 - f.speed.y * 7.0) / 120.0
	var want := Vector3(x, 0, z) * 2.4 + current
	f.speed.x = lerpf(f.speed.x, want.x, 3.0 / 120.0)
	f.speed.z = lerpf(f.speed.z, want.z, 3.0 / 120.0)
	f.global_position += f.speed / 120.0
	f.motion.inputs.water = deep
	f.motion.inputs.current = current
	f.motion.inputs.peril = peril
	_go(f, x, z)


static func _show(move: StringName, every: float, wait := 0.35) -> Array:
	return [every, func(f: MotionStandIn, n: int, _s: float) -> void:
		if at(n, wait):
			f.motion.play(move)
		, wait]


static func all() -> Dictionary:
	var out := {
		idle = [0.25, func(_f: MotionStandIn, _n: int, _s: float) -> void: pass, 0.5],
		walk_slow = [0.05, func(f: MotionStandIn, _n: int, _s: float) -> void: _go(f, 0, 0.3), 1.5],
		walk = [0.022, func(f: MotionStandIn, _n: int, _s: float) -> void: _go(f, 0, 1), 1.5],
		run = [0.0225, func(f: MotionStandIn, _n: int, _s: float) -> void: _go(f, 0, 1, true), 1.5],
		run_up = [0.0225, func(f: MotionStandIn, _n: int, _s: float) -> void: _go(f, 0, 0.8, true), 1.5, slope],
		walk_down = [0.03, func(f: MotionStandIn, _n: int, _s: float) -> void: _go(f, 0, -0.6), 1.5, slope],
		idle_slope = [0.25, func(_f: MotionStandIn, _n: int, _s: float) -> void: pass, 0.8, side_slope],
		stairs = [0.04, func(f: MotionStandIn, _n: int, _s: float) -> void: _go(f, 0, 0.6), 0.6, steps],
		start = [0.03, func(f: MotionStandIn, n: int, _s: float) -> void: if at(n, 0.4): _go(f, 0, 1, true), 0.4],
		skid = [0.05, func(f: MotionStandIn, _n: int, s: float) -> void: _go(f, 0, 1.0 if s < 1.0 else 0.0, true), 0.95],
		turn = [0.04, func(f: MotionStandIn, _n: int, s: float) -> void: _go(f, 0, 1.0 if s < 1.0 else -1.0, true), 0.97],
		corner = [0.04, func(f: MotionStandIn, _n: int, s: float) -> void: _go(f, 0.0 if s < 1.0 else 1.0, 1.0 if s < 1.0 else 0.0, true), 0.97],
		jump = [0.06, func(f: MotionStandIn, n: int, _s: float) -> void: if at(n, 0.4): f.jump(), 0.38],
		jump_run = [0.06, func(f: MotionStandIn, n: int, _s: float) -> void:
			_go(f, 0, 1, true)
			if at(n, 1.0): f.jump(), 0.96],
		land = [0.022, func(f: MotionStandIn, n: int, _s: float) -> void: if at(n, 0.1): f.jump(), 0.8],
		land_heavy = [0.045, func(f: MotionStandIn, n: int, _s: float) -> void:
			if at(n, 0.0):
				f.global_position.y = 5.0
				f.grounded = false, 0.62],
		ledge = [0.06, func(f: MotionStandIn, _n: int, _s: float) -> void: _go(f, 0, 0.7), 0.1, cliff],
		guard = [0.05, func(f: MotionStandIn, n: int, s: float) -> void:
			f.intent.guard = s > 0.4 and s < 1.1
			if at(n, 0.75): Bus.blocked.emit(f, null, 8.0, Vector3.ZERO, false), 0.38],
		guard_walk = [0.05, func(f: MotionStandIn, _n: int, _s: float) -> void:
			f.intent.guard = true
			_go(f, 0, 1), 1.0],
		charge = [0.075, func(f: MotionStandIn, n: int, s: float) -> void:
			f.motion.inputs.charge = clampf((s - 0.4) / 0.62, 0.0, 1.0)
			if at(n, 0.4): f.motion.inputs.charge = 0.01
			if s > 1.2: f.motion.inputs.charge = 0.0
			if at(n, 1.2): f.strike_out(&"haymaker"), 0.38],
		grab_hold = [0.07, func(f: MotionStandIn, n: int, s: float) -> void:
			f.intent.grab = s > 0.4
			f.motion.inputs.holding = s > 0.6 and s < 1.5
			f.motion.inputs.carry = clampf((s - 0.8) / 0.4, 0.0, 1.0)
			if at(n, 1.5): f.motion.play(&"throw_forward")
			if s >= 1.5: f.intent.grab = false, 0.42],
		carry_walk = [0.05, func(f: MotionStandIn, _n: int, _s: float) -> void:
			f.motion.inputs.holding = true
			f.motion.inputs.carry = 1.0
			_go(f, 0, 1), 1.0],
		held = [0.05, func(f: MotionStandIn, _n: int, _s: float) -> void:
			f.state = Fighter.State.HELD
			f.float_free = true
			f.global_position.y = 0.7, 0.6],
		hang_climb = [0.06, func(f: MotionStandIn, n: int, s: float) -> void:
			f.float_free = true
			if s < 0.7: f.state = Fighter.State.HANGING
			f.grounded = s > 1.05
			if at(n, 0.0): f.global_position = Vector3(0, 0.6, 0)
			if at(n, 0.7):
				f.state = Fighter.State.ACTIVE
				f.motion.play(&"climb")
			if s > 0.7 and s <= 1.06:
				f.global_position = Vector3(0, 0.6 + 1.35 * smoothstep(0.7, 1.0, s), 0.5 * smoothstep(0.85, 1.06, s)), 0.4],
		teeter = [0.05, func(f: MotionStandIn, _n: int, s: float) -> void: f.motion.inputs.edge = Vector3(0, 0, 1.0 if s > 0.4 else 0.0), 0.4],
		get_up_front = [0.06, _get_up.bind(true), 0.45],
		get_up_back = [0.06, _get_up.bind(false), 0.45],
		dizzy = [0.12, func(f: MotionStandIn, _n: int, _s: float) -> void: f.motion.inputs.dizzy = 1.0, 0.5],
		dizzy_walk = [0.08, func(f: MotionStandIn, _n: int, _s: float) -> void:
			f.motion.inputs.dizzy = 0.9
			_go(f, 0, 0.5), 0.8],
		tread = [0.06, func(f: MotionStandIn, n: int, s: float) -> void: _float(f, n, s), 1.2, lagoon],
		swim = [0.045, func(f: MotionStandIn, n: int, s: float) -> void: _float(f, n, s, 0, 1), 1.6, lagoon],
		swim_turn = [0.07, func(f: MotionStandIn, n: int, s: float) -> void: _float(f, n, s, 0.0 if s < 1.5 else 1.0, 1.0 if s < 1.5 else 0.0), 1.3, lagoon],
		swim_start = [0.07, func(f: MotionStandIn, n: int, s: float) -> void: _float(f, n, s, 0, 0.0 if s < 1.0 else 1.0), 0.9, lagoon],
		panic = [0.045, func(f: MotionStandIn, n: int, s: float) -> void: _float(f, n, s, 0, 1, 1.0, Vector3(0, 0, -3.0)), 1.6, lagoon],
		wade = [0.05, func(f: MotionStandIn, _n: int, _s: float) -> void:
			f.motion.inputs.water = 0.45
			_go(f, 0, 0.6), 1.0],
		climb_out = [0.11, func(f: MotionStandIn, n: int, s: float) -> void:
			if s < 1.0:
				_float(f, n, s, 0, 1)
			elif at(n, 1.0):
				f.motion.inputs.water = 0.0
				f.float_free = false
				f.global_position = Vector3(0, 0.05, 1.5)
				f.grounded = true
				_go(f, 0, 0), 1.05, shore],
		floor_gone = [0.05, func(f: MotionStandIn, n: int, _s: float) -> void:
			if at(n, 0.4):
				f.global_position.y = 9.0
				f.grounded = false, 0.4],
		tossed = [0.06, func(f: MotionStandIn, n: int, _s: float) -> void:
			if at(n, 0.4):
				f.grounded = false
				f.speed = Vector3(0, 10, -5), 0.36],
		startle = _show(&"startle", 0.05),
		slow_clap = _show(&"slow_clap", 0.12),
		clap = _show(&"clap", 0.07),
		cheer = _show(&"cheer", 0.07),
		wish = _show(&"wish", 0.064),
		proud = _show(&"proud", 0.18),
		tantrum = _show(&"tantrum", 0.1),
		antic = _show(&"antic", 0.24),
		hurt = [0.03, func(f: MotionStandIn, n: int, _s: float) -> void:
			if at(n, 0.4):
				Bus.hit.emit(f, null, &"punch", 6.0, Vector3.ZERO, Vector3(0.4, 0, -1))
				f.speed = Vector3(1.2, 0, -3), 0.38],
		punch_right = _attack(&"punch", -1),
		punch_walk = _attack(&"punch", 1, 4.0),
		knee = _show(&"knee", 0.03),
		roll = _show(&"roll", 0.045),
		throw_up = _show(&"throw_up", 0.04),
		throw_back = _show(&"throw_back", 0.04),
		shake = _show(&"shake", 0.055),
		dust_off = _show(&"dust_off", 1.07 / 15.0),
		sulk = _show(&"sulk", 0.2),
		wave = _show(&"wave", 0.1),
		dance = _show(&"dance", 0.0625, 1.0),
		laugh = _show(&"laugh", 0.12),
		sleep = _show(&"sleep", 0.12),
		victory = _show(&"victory", 0.16, 0.6),
		defeat = [0.25, func(f: MotionStandIn, n: int, _s: float) -> void:
			if at(n, 0.6):
				f.motion.play(f.motion.flavour.loses)
			, 0.6],
		fidget = _show(&"fidget", 0.2),
	}
	for move: StringName in Tuning.ATTACKS:
		if move == &"dash":
			out[move] = _attack(move, 1, 7.0)
		else:
			out[move] = _attack(move)
	for clip: StringName in MotionMoves.names():
		if clip.begins_with("victory_") or clip.begins_with("defeat_"):
			out[clip] = _show(clip, MotionMoves.find(clip).length / 15.0, 0.6)
		elif clip.begins_with("fidget_") or clip.begins_with("antic_"):
			out[clip] = _show(clip, MotionMoves.find(clip).length / 15.0)
	return out


static func _get_up(f: MotionStandIn, n: int, s: float, face_down: bool) -> void:
	if at(n, 0.0):
		f.state = Fighter.State.KNOCKED_OUT
	if at(n, 0.5):
		f.state = Fighter.State.RECOVERING
		f.motion.get_up(face_down)
	if s < 0.5:
		f.motion.inputs.actual = lying(f.motion, face_down)
	else:
		f.motion.inputs.actual = []
	if at(n, 1.35):
		f.state = Fighter.State.ACTIVE


## A made-up ragdoll lying in a heap.
static func lying(motion: Motion, face_down: bool) -> Array[Transform3D]:
	var pose: Array[Transform3D] = []
	pose.assign(motion.pose)
	var c := PackedVector3Array()
	c.resize(MotionRig.COUNT)
	MotionMoves.find(&"limp").sample(0.0, 1, c)
	c[MotionRig.PELVIS] = Vector3(88 if face_down else -88, 18, 0)
	c[MotionRig.TORSO] = Vector3(-6, 12, 8)
	c[MotionRig.ARM_L] = Vector3(140, 40, 60)
	var rig := MotionRig.new(motion.rig.source, pose)
	rig.solve_body(c)
	for foot in 2:
		rig.set_foot(foot, rig.solve_leg(foot, rig.free_ankle(foot, Vector3(8 - 14 * foot, 18, 0.9)), rig.hips.basis.x))
	rig.solve_riders()
	return pose
