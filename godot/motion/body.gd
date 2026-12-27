class_name MotionBody
extends RefCounted
## Weight. Springs that sit on top of any pose: leaning into speed changes and turns, hips dragging behind
## the head when the animal whips round, sinking into landings, rocking when hit, and looking at things.

## 1 while an attack plays: quietens everything that would spoil its aim.
var steady := 0.0
var look := true

var _calm := 0.0
var _last := Vector3.ZERO
var _lean := Vector3.ZERO
var _lean_speed := Vector3.ZERO
var _sink := 0.0
var _sink_speed := 0.0
var _late_sink := 0.0
var _rock := Vector3.ZERO
var _rock_speed := Vector3.ZERO
var _dizzy := 0.0
var _unsteady := 1.0
var _late_rock := Vector3.ZERO
var _yaw_hips := 0.0
var _yaw_chest := 0.0
var _yaw_head := 0.0
var _gaze := Vector2.ZERO
var _push := Vector3.ZERO
var _time := 0.0


func reset(frame: Transform3D, velocity: Vector3) -> void:
	_last = velocity
	_lean = Vector3.ZERO
	_lean_speed = Vector3.ZERO
	_push = Vector3.ZERO
	_yaw_hips = atan2(frame.basis.z.x, frame.basis.z.z)
	_yaw_chest = _yaw_hips
	_yaw_head = _yaw_hips


## Lands with this much downward speed.
func thump(speed: float) -> void:
	_sink_speed += clampf(speed, 1.0, 15.0) * 0.78


## A knock in the animal's own frame, about 0..2 strong.
func shove(way: Vector3) -> void:
	_rock_speed += Vector3(way.z, 0.0, -way.x) * 1330.0
	_rock_speed.y += way.x * 160.0
	# Two at once are not twice as bad.
	_rock_speed = _rock_speed.limit_length(1300.0)


func step(c: PackedVector3Array, dt: float, motion: Motion, speed: float, velocity: Vector3, inputs: MotionInputs) -> void:
	_time += dt
	_calm = lerpf(_calm, steady, 1.0 - exp(-24.0 * dt))
	var loose := 1.0 - _calm
	var on_ground := motion.grounded()
	_step_lean(c, dt, motion, velocity, loose, on_ground)
	_step_turn(c, dt, motion, on_ground)
	_step_sink(c, dt)
	_step_rock(c, dt)
	_dizzy = move_toward(_dizzy, inputs.dizzy, dt * 6.0)
	if _dizzy > 0.01:
		# A lunge can add several metres per second in one tick. Let the
		# resting stagger die away without yanking both paws in at once.
		_unsteady = lerpf(_unsteady, 1.0 - smoothstep(0.6, 2.5, speed), 1.0 - exp(-22.0 * dt))
		_step_dizzy(c, _dizzy, loose)
	_step_look(c, dt, motion, speed, loose, inputs)


## The world is still going round. The head rolls, the body follows it, and the feet have to come after both.
func _step_dizzy(c: PackedVector3Array, dizzy: float, loose: float) -> void:
	var d := smoothstep(0.0, 0.55, dizzy) * loose
	var still := d * _unsteady
	var side := sin(_time * 3.4)
	var fore := sin(_time * 2.3 + 1.0)
	c[MotionRig.HIP] += Vector3(0.075 * side, -0.03, 0.045 * fore) * still
	# The feet go where the hips want to be next, one after the other.
	var drift := sin(_time * 3.4 + 0.7) * 0.17 * still
	c[MotionRig.STEP_L] += Vector3(drift + 0.02 * still, 0.09 * fore * still, 0.0)
	c[MotionRig.STEP_R] += Vector3(-drift + 0.02 * still, 0.09 * fore * still, 0.0)
	c[MotionRig.PELVIS] += Vector3(6.0 * fore, 8.0 * side, 7.0 * side) * d
	c[MotionRig.TORSO] += Vector3(8.0 + 8.0 * sin(_time * 2.3 + 0.2), 0.0, 12.0 * sin(_time * 3.4 - 0.8)) * d
	c[MotionRig.HEAD] += Vector3(9.0 + 14.0 * sin(_time * 3.4), 0.0, 19.0 * cos(_time * 3.4)) * d
	for arm: int in [MotionRig.ARM_L, MotionRig.ARM_R]:
		var way := 1.0 if arm == MotionRig.ARM_L else -1.0
		c[arm] += Vector3(14.0 + 16.0 * side * way, 20.0 + 13.0 * sin(_time * 3.4 * way + 0.5), -10.0) * still


## Springs go in steps of a 60th at most. An animal standing about on a slow machine gets a pose only
## every 15th of a second, and in one step that long the lean spring throws itself out of the world.
static func _parts(dt: float) -> int:
	return maxi(ceili(dt * 60.0 - 0.01), 1)


func _step_lean(c: PackedVector3Array, dt: float, motion: Motion, velocity: Vector3, loose: float, on_ground: bool) -> void:
	var gain := (velocity - _last) / dt
	_last = velocity
	gain.y = 0.0
	_push = _push.lerp(gain.limit_length(70.0), 1.0 - exp(-26.0 * dt))
	if _push.length_squared() < 0.0025 and _lean.length_squared() + _lean_speed.length_squared() < 0.0004:
		return
	var local := motion.frame.basis.transposed() * _push
	var want := Vector3(clampf(local.z * 0.55, -19.0, 24.0), 0.0, clampf(-local.x * 0.46, -20.0, 20.0)) * loose
	if not on_ground:
		want *= 0.35
	var parts := _parts(dt)
	var bit := dt / parts
	for part in parts:
		_lean_speed += ((want - _lean) * 430.0 - _lean_speed * 27.0) * bit
		_lean += _lean_speed * bit
	# Tips about the feet, so the hips travel too.
	c[MotionRig.HIP] += Vector3(-_lean.z, 0.0, _lean.x) * 0.0042
	c[MotionRig.PELVIS] += _lean * 0.5
	c[MotionRig.TORSO] += _lean * 0.55
	c[MotionRig.HEAD] -= _lean * 0.15


## The head finds the new direction first, then the chest, then the hips.
func _step_turn(c: PackedVector3Array, dt: float, motion: Motion, on_ground: bool) -> void:
	var facing := motion.facing()
	var hurry := 1.0 + 2.0 * _calm
	_yaw_hips = lerp_angle(_yaw_hips, facing, 1.0 - exp(-24.0 * hurry * dt))
	_yaw_chest = lerp_angle(_yaw_chest, facing, 1.0 - exp(-32.0 * hurry * dt))
	_yaw_head = lerp_angle(_yaw_head, facing, 1.0 - exp(-52.0 * hurry * dt))
	var hips := rad_to_deg(angle_difference(facing, _yaw_hips))
	if absf(hips) < 0.05:
		return
	var chest := rad_to_deg(angle_difference(facing, _yaw_chest))
	var head := rad_to_deg(angle_difference(facing, _yaw_head))
	c[MotionRig.PELVIS].y += hips
	c[MotionRig.TORSO].y += wrapf(chest - hips, -180.0, 180.0)
	c[MotionRig.HEAD].y += wrapf(head - chest * (1.0 - c[MotionRig.MIX].x), -180.0, 180.0)
	if on_ground:
		c[MotionRig.HIP].y -= minf(absf(hips), 90.0) * 0.0004


func _step_sink(c: PackedVector3Array, dt: float) -> void:
	if absf(_sink_speed) + absf(_sink) + absf(_late_sink) < 0.0002:
		return
	var parts := _parts(dt)
	var bit := dt / parts
	for part in parts:
		_sink_speed += (-_sink * 300.0 - _sink_speed * 17.0) * bit
		_sink += _sink_speed * bit
	_sink = minf(_sink, 0.24)
	_late_sink = lerpf(_late_sink, _sink, 1.0 - exp(-19.0 * dt))
	if absf(_sink) + absf(_late_sink) < 0.0005:
		return
	var now := _sink * 5.0
	var late := _late_sink * 5.0
	c[MotionRig.HIP] += Vector3(0.0, -_sink if _sink > 0.0 else -_sink * 0.35, -0.07 * now)
	c[MotionRig.PELVIS].x += 20.0 * now
	c[MotionRig.TORSO].x += 26.0 * now
	c[MotionRig.HEAD].x += 26.0 * late - 24.0 * now
	c[MotionRig.ARM_L] += Vector3(-12.0 * now + 24.0 * late, 50.0 * late, 12.0 * late)
	c[MotionRig.ARM_R] += Vector3(-12.0 * now + 24.0 * late, 50.0 * late, 12.0 * late)
	c[MotionRig.STEP_L].x += 0.03 * late
	c[MotionRig.STEP_R].x += 0.03 * late


func _step_rock(c: PackedVector3Array, dt: float) -> void:
	if _rock_speed.length_squared() + _rock.length_squared() + _late_rock.length_squared() < 0.0025:
		return
	var parts := _parts(dt)
	var bit := dt / parts
	for part in parts:
		_rock_speed += (-_rock * 300.0 - _rock_speed * 15.0) * bit
		_rock += _rock_speed * bit
	_rock = _rock.limit_length(46.0)
	_late_rock = _late_rock.lerp(_rock, 1.0 - exp(-16.0 * dt))
	if _rock.length_squared() + _late_rock.length_squared() < 0.01:
		return
	c[MotionRig.PELVIS] += _rock * 0.3
	c[MotionRig.TORSO] += _rock * 0.7
	# The head snaps back with the blow and nods after it, the arms fly wherever they are not wanted.
	c[MotionRig.HEAD] += _rock * 1.05 - _late_rock * 0.35
	var flung := _late_rock.length() * (0.8 - 0.3 * _calm)
	c[MotionRig.ARM_L] += Vector3(-_rock.x * 0.45, flung, 0.0)
	c[MotionRig.ARM_R] += Vector3(-_rock.x * 0.45, flung, 0.0)


func _step_look(c: PackedVector3Array, dt: float, motion: Motion, speed: float, loose: float, inputs: MotionInputs) -> void:
	var want := Vector2.ZERO
	if look and inputs.look_at != MotionInputs.NOWHERE:
		var to := motion.frame.basis.transposed() * (inputs.look_at - motion.frame.origin) - Vector3(0, 1.15, 0)
		if to.z > -0.4 * absf(to.x):
			want.x = clampf(rad_to_deg(atan2(to.x, maxf(to.z, 0.05))), -58.0, 58.0)
			want.y = clampf(-rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())), -30.0, 26.0)
	elif look and speed > 0.4:
		# Eyes go where the stick points before the body gets there.
		var wish := motion.wish()
		if wish.length_squared() > 0.1:
			want.x = clampf(rad_to_deg(angle_difference(motion.facing(), atan2(wish.x, wish.y))), -50.0, 50.0) * 0.8
	_gaze = _gaze.lerp(want * loose, 1.0 - exp(-11.0 * dt))
	c[MotionRig.HEAD] += Vector3(_gaze.y, _gaze.x * 0.8, -_gaze.x * 0.06)
	c[MotionRig.TORSO].y += _gaze.x * 0.2
