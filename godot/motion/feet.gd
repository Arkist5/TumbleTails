class_name MotionFeet
extends RefCounted
## Where the feet are in the world. A planted foot is pinned to its spot until it lifts, so it cannot
## skate at any speed; a lifted foot swings to where the body will be. Leg shape comes from IK later.

signal landed(foot: int, point: Vector3)

enum How { AIR, STAND, WALK, SKID }

const TOE_OFF := 46.0
## Furthest an ankle's ground spot may trail its hip before the foot has to come along.
const STRETCH := 0.36
## Radians a second a swinging foot may turn.
const TWIST := 40.0
## Metres a second a swinging foot may rise or drop.
const CLIMB := 9.0

var how := How.STAND
## One stride of both feet, 0..1. The left foot lands at 0, the right at 0.5.
var phase := 0.0
var duty := 0.6
var rate := 1.5
var planted: Array[bool] = [true, true]
var spot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var yaw := [0.0, 0.0]
var pitch := [0.0, 0.0]
## Set by Motion when a planted foot is further than its leg can reach.
var strained: Array[bool] = [false, false]
var up: Array[Vector3] = [Vector3.UP, Vector3.UP]
## Where each foot is heading, for the ground rays.
var aim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Height of whatever is strapped under the feet: roller skates. The soles then stay flat while they slide.
var stilts := 0.0

var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _level := [0.0, 0.0]
var _u := [1.0, 1.0]
var _time := [0.2, 0.2]
var _lift := [0.05, 0.05]
var _down := [0.0, 0.0]


static func stride(speed: float) -> Vector2:
	## x: share of the stride a foot is down. y: strides per second that match the ground exactly.
	var share: float
	var travel: float
	if speed < 1.6:
		share = lerpf(0.66, 0.56, speed / 1.6)
		travel = lerpf(0.16, 0.36, speed / 1.6)
	elif speed < 4.5:
		var k := (speed - 1.6) / 2.9
		share = lerpf(0.56, 0.31, k)
		travel = lerpf(0.36, 0.45, k)
	else:
		var k := minf((speed - 4.5) / 2.55, 1.3)
		share = lerpf(0.31, 0.215, k)
		travel = lerpf(0.45, 0.5, k)
	return Vector2(share, maxf(speed * share / travel, 0.9))


func share_of(foot: int) -> float:
	return fposmod(phase + 0.5 * foot, 1.0)


## Feet straight under the body, no history.
func reset(frame: Transform3D) -> void:
	for foot in 2:
		planted[foot] = true
		_level[foot] = frame.origin.y
		spot[foot] = frame * Vector3(0.15 if foot == 0 else -0.15, 0.0, 0.0)
		yaw[foot] = atan2(frame.basis.z.x, frame.basis.z.z)
		pitch[foot] = 0.0
		_u[foot] = 1.0


func shift(by: Vector3) -> void:
	for foot in 2:
		spot[foot] += by
		_from[foot] += by
		_level[foot] += by.y


## Puts a foot down right where it is, for landings and get-ups.
func touch(foot: int, at: Vector3, facing: float) -> void:
	planted[foot] = true
	spot[foot] = at
	_level[foot] = at.y
	yaw[foot] = facing
	pitch[foot] = 0.0
	_u[foot] = 1.0
	_down[foot] = 0.0
	landed.emit(foot, at)


func lift(foot: int, seconds: float, height: float) -> void:
	planted[foot] = false
	strained[foot] = false
	_from[foot] = spot[foot]
	_u[foot] = 0.0
	_time[foot] = maxf(seconds, 0.05)
	_lift[foot] = height


## Starts the stride with `foot` just leaving the ground.
func push_off(foot: int, speed: float) -> void:
	var s := stride(speed)
	phase = fposmod(s.x + 0.02 - 0.5 * foot, 1.0)


func update(dt: float, body: Vector3, facing: float, velocity: Vector3, home: Array[Vector3], inputs: MotionInputs, active: Array[bool]) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	var turn := Basis(Vector3.UP, facing)
	if how == How.WALK:
		var s := stride(speed)
		duty = s.x
		rate = s.y
		phase = fposmod(phase + rate * dt, 1.0)
	for foot in 2:
		if not active[foot]:
			planted[foot] = false
			continue
		var rest: Vector3 = body + turn * Vector3(home[foot].x, 0.0, home[foot].z)
		var toe: float = facing + home[foot].y
		if how == How.SKID:
			_slide(foot, dt, rest, toe, flat, inputs)
			continue
		var share := share_of(foot)
		if planted[foot]:
			_down[foot] += dt
			_hold(foot, dt, body, rest, toe, flat, share, facing)
		if not planted[foot]:
			_swing(foot, dt, body, rest, toe, flat, speed, share, inputs)


func _hold(foot: int, dt: float, _body: Vector3, rest: Vector3, toe: float, flat: Vector3, share: float, facing: float) -> void:
	var trail := rest - spot[foot]
	trail.y = 0.0
	# Only a foot that was cut short on its way down still has anywhere to settle.
	spot[foot].y = move_toward(spot[foot].y, _level[foot], 2.5 * dt)
	if how == How.WALK:
		var speed := flat.length()
		var past := share - duty
		var stretched := strained[foot] or (trail.length() > STRETCH and trail.dot(flat) > 0.0)
		if (past >= 0.0 and past < (1.0 - duty) * 0.6) or stretched:
			var left: float = (1.0 - share) / rate if past >= 0.0 else (1.0 - duty) / rate
			lift(foot, left, lerpf(0.05, 0.27, clampf((speed - 1.0) / 6.0, 0.0, 1.0)))
			return
		# The heel peels off as the body passes over.
		var peel := smoothstep(0.45, 1.0, share / duty) * lerpf(0.75, 1.0, clampf(speed / 7.0, 0.0, 1.0))
		_pitch(foot, dt, TOE_OFF * peel)
		return
	# Standing: take a small step when the body has drifted or turned away from the foot.
	_pitch(foot, dt, clampf((trail.length() - 0.16) * 220.0, 0.0, TOE_OFF) * signf(maxf(trail.dot(Basis(Vector3.UP, facing).z), 0.0)))
	var other := 1 - foot
	var twisted := absf(angle_difference(yaw[foot], toe))
	var off := trail.length() / 0.085 + twisted / 0.45
	if off > 1.0 and _down[foot] > 0.06 and (planted[other] or trail.length() > STRETCH):
		lift(foot, 0.17 if trail.length() < 0.25 else 0.13, 0.055)


func _swing(foot: int, dt: float, _body: Vector3, rest: Vector3, toe: float, flat: Vector3, speed: float, share: float, inputs: MotionInputs) -> void:
	var left: float
	if how == How.WALK:
		left = maxf((1.0 - share) / rate, dt) if share >= duty else maxf(_time[foot] * (1.0 - _u[foot]), dt)
	else:
		left = maxf(_time[foot] * (1.0 - _u[foot]), dt)
	var before: float = _u[foot]
	_u[foot] = minf(before + (1.0 - before) * dt / left, 1.0)
	var u: float = _u[foot]
	var ahead := left
	if how == How.WALK:
		ahead += duty / rate * 0.5
	var goal := rest + flat * ahead
	aim[foot] = goal
	var ground := _ground(foot, goal, inputs)
	goal.y = ground.y
	up[foot] = up[foot].lerp(ground_up(foot, inputs), 1.0 - exp(-20.0 * dt)).normalized()
	var swing: float = _time[foot]
	# Leaves with a little of the body's speed, arrives standing still.
	var kick := flat * (swing * 0.5)
	var v := 1.0 - u
	var reach := flat * (swing * 0.42)
	var at := _from[foot] * ((1.0 + 2.0 * u) * v * v) + goal * (u * u * (3.0 - 2.0 * u)) + kick * (u * v * v) - reach * (u * u * v)
	# Up quickly behind, then reach and drop.
	var quick := clampf((speed - 1.0) / 5.0, 0.0, 1.0)
	var arc := pow(sin(PI * pow(u, lerpf(0.8, 0.62, quick))), lerpf(1.0, 1.25, quick))
	at.y += _lift[foot] * arc + maxf(0.0, goal.y - _from[foot].y) * sin(PI * minf(u * 1.3, 1.0)) * 0.6
	# Never faster than a leg can move, whatever the target does.
	var most := (speed * 1.5 + 3.5) * dt
	var by := (at - spot[foot]).limit_length(most)
	by.y = clampf(by.y, -CLIMB * dt, CLIMB * dt)
	spot[foot] += by
	var turned_by := smoothstep(0.0, 0.9, before)
	var twist: float = angle_difference(yaw[foot], toe) * (smoothstep(0.0, 0.9, u) - turned_by) / maxf(1.0 - turned_by, 0.001)
	yaw[foot] += clampf(twist, -TWIST * dt, TWIST * dt)
	var heel := lerpf(TOE_OFF, TOE_OFF + 34.0 * quick, smoothstep(0.0, 0.3, u)) * (1.0 - smoothstep(0.3, 0.72, u))
	heel -= lerpf(16.0, 12.0, quick) * smoothstep(0.6, 0.92, u)
	if how != How.WALK:
		heel *= 0.45
	_pitch(foot, dt, heel)
	if u >= 1.0:
		planted[foot] = true
		_down[foot] = 0.0
		_level[foot] = goal.y
		landed.emit(foot, spot[foot])


func _slide(foot: int, dt: float, rest: Vector3, toe: float, flat: Vector3, inputs: MotionInputs) -> void:
	planted[foot] = false
	_u[foot] = 1.0
	_time[foot] = 0.12
	_from[foot] = spot[foot]
	var goal := rest
	goal.y = _ground(foot, rest, inputs).y
	aim[foot] = goal
	spot[foot] += flat * dt
	spot[foot] = spot[foot].lerp(goal, 1.0 - exp(-24.0 * dt))
	yaw[foot] = lerp_angle(yaw[foot], toe, 1.0 - exp(-20.0 * dt))
	_pitch(foot, dt, -17.0 if stilts <= 0.0 else 0.0)


func _pitch(foot: int, dt: float, want: float) -> void:
	pitch[foot] = lerpf(pitch[foot], want, 1.0 - exp(-50.0 * dt))


## Height of the ground under a point, from the foot's own ray when there is one.
func _ground(foot: int, at: Vector3, inputs: MotionInputs) -> Vector3:
	var on := inputs.frame.origin
	var normal := inputs.ground_normal
	if inputs.foot_hit[foot]:
		on = inputs.foot_point[foot]
		normal = inputs.foot_normal[foot]
	if normal.y > 0.35:
		at.y = on.y - (normal.x * (at.x - on.x) + normal.z * (at.z - on.z)) / normal.y
	else:
		at.y = on.y
	# A ray that found the bottom of a pit, or an old answer from a jump ago, is no floor for this step.
	at.y = clampf(at.y, inputs.frame.origin.y - 0.42, inputs.frame.origin.y + 0.42) + stilts
	return at


func ground_up(foot: int, inputs: MotionInputs) -> Vector3:
	var normal := inputs.foot_normal[foot] if inputs.foot_hit[foot] else inputs.ground_normal
	return normal if normal.y > 0.5 else Vector3.UP


## Height the body should ride at for these feet, relative to `level`.
func floor_height(foot: int, inputs: MotionInputs) -> float:
	return _ground(foot, spot[foot], inputs).y


## The foot's turn in the world, sole and heel-rise included.
func turned(foot: int) -> Basis:
	var level := Basis(Vector3.UP, yaw[foot])
	if up[foot].y < 0.9999:
		level = Basis(Quaternion(Vector3.UP, up[foot])) * level
	return level


## Ankle point for a foot whose sole pivots on its ball (heel up) or its heel (toes up).
func ankle(foot: int, level: Basis) -> Vector3:
	var angle: float = deg_to_rad(pitch[foot])
	var pivot := MotionRig.BALL if angle > 0.0 else MotionRig.HEEL
	var c := cos(angle)
	var s := sin(angle)
	return spot[foot] + level * Vector3(0.0, MotionRig.ANKLE * c + pivot * s, pivot + MotionRig.ANKLE * s - pivot * c)
