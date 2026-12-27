class_name MotionGait
extends RefCounted
## The body over the feet: breathing and shifting weight when still, rolling hips and pumping arms on the
## move. Everything hangs off the stride phase in MotionFeet, so body and footfalls can never drift apart.

var flavour := MotionFlavour.new()

var _time := 0.0
var _shift := 0.0
var _shift_to := 1.0
var _shift_left := 2.0
var _glance := 0.0
var _glance_to := 0.0
var _walking := 0.0
var _random := RandomNumberGenerator.new()


func seed_with(value: int) -> void:
	_random.seed = value * 7919 + 13
	_time = _random.randf() * 9.0
	_shift_to = 1.0 if value % 2 == 0 else -1.0
	_shift_left = _random.randf_range(1.0, 3.0)


func coin() -> bool:
	return _random.randf() < 0.5


func between(low: float, high: float) -> float:
	return _random.randf_range(low, high)


func pose(c: PackedVector3Array, dt: float, phase: float, duty: float, speed: float) -> void:
	_time += dt * flavour.breath
	# A held-paw idle and the very first backswing can be a long way
	# apart. Keep the hands continuous even when the stick snaps to full.
	_walking = move_toward(_walking, smoothstep(0.15, 1.3, speed), dt * 22.0)
	var moving := _walking
	_drift(dt)
	_stand(c, 1.0 - moving)
	if moving < 0.001:
		return
	var still := c.duplicate()
	_travel(c, phase, duty, speed)
	if moving < 1.0:
		for control in MotionRig.MIX:
			c[control] = still[control].lerp(c[control], moving)


func _drift(dt: float) -> void:
	_shift_left -= dt
	if _shift_left < 0.0:
		_shift_left = _random.randf_range(2.4, 4.8)
		_shift_to = -signf(_shift_to) * _random.randf_range(0.6, 1.0)
		_glance_to = _random.randf_range(-24.0, 24.0) if _random.randf() < 0.7 else 0.0
	_shift = lerpf(_shift, _shift_to, 1.0 - exp(-3.2 * dt))
	_glance = lerpf(_glance, _glance_to, 1.0 - exp(-7.0 * dt))


func _stand(c: PackedVector3Array, weight: float) -> void:
	var breath := sin(_time * 2.5)
	var after := sin(_time * 2.5 - 0.7)
	var lean := _shift * weight * flavour.sway
	c[MotionRig.HIP] = Vector3(0.042 * lean, -0.03 - 0.008 * absf(lean) + 0.005 * breath, -0.005)
	c[MotionRig.PELVIS] = Vector3(1.0, -4.0 * lean, 4.5 * lean)
	c[MotionRig.TORSO] = Vector3(1.0 - 2.2 * breath, 5.0 * lean, -7.5 * lean)
	c[MotionRig.HEAD] = Vector3(1.0 + 1.6 * after, _glance * weight, 4.5 * lean)
	c[MotionRig.ARM_L] = Vector3(7.0 + 3.0 * lean, 21.0 + 3.0 * after - 3.0 * lean, 28.0 + 4.0 * after)
	c[MotionRig.ARM_R] = Vector3(7.0 - 3.0 * lean, 21.0 + 3.0 * after + 3.0 * lean, 28.0 + 4.0 * after)
	c[MotionRig.HAND_L] = Vector3(12.0, 10.0 + 4.0 * after, 0.0)
	c[MotionRig.HAND_R] = c[MotionRig.HAND_L]
	c[MotionRig.LEG_L] = Vector3(4.0, 4.0, 0.93)
	c[MotionRig.LEG_R] = c[MotionRig.LEG_L]
	c[MotionRig.FOOT_L] = Vector3.ZERO
	c[MotionRig.FOOT_R] = Vector3.ZERO
	c[MotionRig.STEP_L] = Vector3(0.015, 0.0, 9.0)
	c[MotionRig.STEP_R] = c[MotionRig.STEP_L]
	c[MotionRig.MIX] = Vector3(0.7, 1.0, 1.0)
	flavour.stand(c, 1.0)


func _travel(c: PackedVector3Array, phase: float, duty: float, speed: float) -> void:
	var own := flavour
	var run := smoothstep(2.2, 6.4, speed)
	var turn := phase * TAU
	var stance := duty * PI
	# Peaks while the left foot carries the body.
	var carry := cos(turn - stance)
	# Twice a stride, peaks mid-stance.
	var beat := cos(2.0 * (turn - stance))
	var beat_late := cos(2.0 * (turn - stance) - 0.9)
	var bounce := lerpf(0.014, -0.074, smoothstep(1.4, 6.0, speed)) * own.bounce
	var reach := cos(turn + 0.5)
	var reach_late := cos(turn + 0.12)
	var hips_turn := lerpf(9.0, 21.0, run)
	var chest_turn := lerpf(9.0, 25.0, run)
	c[MotionRig.HIP] = Vector3(lerpf(0.048, 0.018, run) * carry * own.roll, lerpf(-0.038, -0.05, run) + bounce * beat, lerpf(0.0, 0.02, run))
	c[MotionRig.PELVIS] = Vector3(lerpf(5.0, 20.0, run) - 5.0 * run * beat_late, -hips_turn * reach, lerpf(8.0, 5.0, run) * carry * own.roll)
	c[MotionRig.TORSO] = Vector3(lerpf(3.0, 13.0, run) + lerpf(1.0, 7.5, run) * beat_late * own.bounce, (hips_turn + chest_turn) * reach_late, -lerpf(12.0, 8.0, run) * own.roll * cos(turn - stance - 0.3)) + own.chest
	c[MotionRig.HEAD] = Vector3(lerpf(1.0, 1.0, run) + lerpf(1.5, 4.5, run) * own.nod * cos(2.0 * (turn - stance) - 1.7) + own.chin, -4.0 * reach_late, lerpf(4.0, 3.0, run) * own.roll * cos(turn - stance - 0.8))
	var held_arm := own.walk_arm.lerp(own.run_arm, run)
	var held_share := lerpf(own.walk_share, own.run_share, run)
	for side in 2:
		var swing := (-1.0 if side == 0 else 1.0) * cos(turn + 0.42) * own.swing
		var drag := (-1.0 if side == 0 else 1.0) * cos(turn - 0.25)
		var walk_arm := Vector3(4.0 + 29.0 * swing, 21.0 - 3.0 * swing, 34.0 + 16.0 * drag)
		# A runner's elbow opens behind and closes in front, so the paw clears the belly and shows.
		var run_arm := Vector3(4.0 + 70.0 * swing, 29.0 - 5.0 * swing, 78.0 + 28.0 * drag)
		var arm := walk_arm.lerp(run_arm, run)
		if held_share > 0.0:
			arm = arm.lerp(held_arm + Vector3(16.0 * swing, own.flap * beat_late, 0.4 * own.flap * beat), held_share)
		c[MotionRig.ARM_L + side] = arm
		c[MotionRig.HAND_L + side] = Vector3(lerpf(12.0, 18.0, run), lerpf(8.0, 22.0, run) * -drag + 8.0, 0.0)
	c[MotionRig.STEP_L] = Vector3(lerpf(-0.02, -0.055, run), 0.0, lerpf(5.0, 0.0, run)) + own.track * lerpf(1.0, 0.6, run)
	c[MotionRig.STEP_R] = c[MotionRig.STEP_L]
	c[MotionRig.MIX] = Vector3(lerpf(0.7, 0.8, run), 1.0, 1.0)
