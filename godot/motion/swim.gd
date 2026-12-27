class_name MotionSwim
extends RefCounted
## Everything a body does in water too deep to stand in. Treading upright when still, stretched out and paddling
## when it wants to get somewhere, and a frantic scrabble when the current is winning.

## How far the body has lain down into the stroke, 0..1.
var lay := 0.0
var panic := 0.0
var _stroke := 0.0
var _clock := 0.0
var _turn := 0.0
var _speed := 0.0


func reset() -> void:
	lay = 0.0
	panic = 0.0
	_speed = 0.0


## `through` is the speed through the water itself, in the animal's own axes, and `wish` how hard it wants to go.
func pose(c: PackedVector3Array, dt: float, through: Vector3, wish: float, turning: float, wanted_panic: float, busy: bool, likes: float) -> void:
	_clock += dt
	var going := clampf(maxf(wish, (through.z - 0.3) / 1.6), 0.0, 1.0)
	_speed = lerpf(_speed, clampf(Vector2(through.x, through.z).length() / 2.6, 0.0, 1.0), 1.0 - exp(-5.0 * dt))
	panic = lerpf(panic, 0.0 if busy else wanted_panic, 1.0 - exp(-7.0 * dt))
	lay = lerpf(lay, 0.0 if busy else maxf(going, 0.35 * panic), 1.0 - exp(-(9.0 if busy else 5.5) * dt))
	_turn = lerpf(_turn, clampf(turning, -3.0, 3.0), 1.0 - exp(-8.0 * dt))
	_stroke += dt * (lerpf(1.05, 1.55 + 0.75 * _speed, lay) + 1.9 * panic)
	var still := c.duplicate()
	_tread(still, likes)
	_paddle(c)
	for control in MotionRig.MIX:
		c[control] = still[control].lerp(c[control], lay)
	if panic > 0.01:
		_scrabble(c)
	c[MotionRig.MIX] = Vector3(lerpf(0.75, 0.94, lay), 0.0, 0.0)


## Upright to the armpits: paws scull out and in, legs beat eggs.
func _tread(c: PackedVector3Array, likes: float) -> void:
	var turn := _stroke * TAU
	var bob := sin(turn * 2.0 - 0.6)
	var rock := sin(turn)
	c[MotionRig.HIP] = Vector3(0.018 * rock, 0.03 + 0.022 * bob, -0.02)
	c[MotionRig.PELVIS] = Vector3(7.0 - 4.0 * bob, 5.0 * rock, 4.0 * rock)
	# Those who love it lie back and enjoy it, those who do not crane out of it.
	c[MotionRig.TORSO] = Vector3(4.0 - 13.0 * maxf(likes, 0.0) + 4.0 * bob, -7.0 * rock, -6.0 * rock)
	c[MotionRig.HEAD] = Vector3(-7.0 - 9.0 * maxf(-likes, 0.0), 0.0, 4.0 * sin(turn - 0.7))
	for side in 2:
		var part := turn + (0.0 if side == 0 else 0.5)
		var out := cos(part)
		c[MotionRig.ARM_L + side] = Vector3(66.0 + 12.0 * sin(part), 56.0 + 28.0 * out, 26.0 - 18.0 * out)
		c[MotionRig.HAND_L + side] = Vector3(-14.0 + 34.0 * sin(part), 24.0 * sin(part + 0.8), 0.0)
		var kick := turn + PI * side
		c[MotionRig.LEG_L + side] = Vector3(38.0 + 26.0 * sin(kick), 15.0 + 9.0 * cos(kick), 0.76 + 0.17 * cos(kick - 0.5))
		c[MotionRig.FOOT_L + side] = Vector3(24.0 + 24.0 * cos(kick), 10.0, 0.0)


## Doggy paddle: chin on the water, one paw reaching while the other pulls down and back under the chest.
func _paddle(c: PackedVector3Array) -> void:
	var turn := _stroke * TAU
	var rock := sin(turn)
	var surge := cos(turn * 2.0 + 0.4)
	c[MotionRig.HIP] = Vector3(0.0, 0.1 + 0.016 * surge, -0.2)
	c[MotionRig.PELVIS] = Vector3(62.0 + 3.0 * surge, 6.0 * rock, 9.0 * rock - 5.0 * _turn)
	c[MotionRig.TORSO] = Vector3(-7.0 - 4.0 * surge, -9.0 * rock - 7.0 * _turn, -7.0 * rock)
	c[MotionRig.HEAD] = Vector3(-8.0 + 4.0 * cos(turn * 2.0 - 0.6), 5.0 * rock, -5.0 * sin(turn - 0.5) - 4.0 * _turn)
	for side in 2:
		var part := turn + PI * side
		# Reach out quickly along the surface, pull slowly.
		var way := part + 0.45 * sin(part)
		var reach := cos(way)
		var under := sin(way)
		c[MotionRig.ARM_L + side] = Vector3(112.0 + 46.0 * reach, 20.0 + 14.0 * maxf(under, 0.0), 46.0 - 38.0 * reach - 14.0 * under)
		c[MotionRig.HAND_L + side] = Vector3(10.0, 34.0 * under - 8.0, 0.0)
		# Two kicks to a stroke, from the hip, with floppy feet a beat behind.
		var kick := turn * 2.0 + PI * side
		c[MotionRig.LEG_L + side] = Vector3(2.0 + 25.0 * sin(kick), 7.0, 0.9 + 0.08 * cos(kick - 0.6))
		c[MotionRig.FOOT_L + side] = Vector3(52.0 - 26.0 * sin(kick - 1.1), 4.0, 0.0)


## Climbing the water like a ladder, head whipping round for help.
func _scrabble(c: PackedVector3Array) -> void:
	var turn := _stroke * TAU
	var more := panic
	var rock := sin(turn)
	c[MotionRig.HIP] = c[MotionRig.HIP].lerp(Vector3(0.035 * rock, 0.13 + 0.03 * cos(turn * 2.0), -0.08), more)
	c[MotionRig.PELVIS] = c[MotionRig.PELVIS].lerp(Vector3(26.0, 10.0 * rock, 10.0 * rock), more)
	c[MotionRig.TORSO] = c[MotionRig.TORSO].lerp(Vector3(-4.0 + 6.0 * cos(turn * 2.0), -16.0 * rock, -13.0 * rock), more)
	c[MotionRig.HEAD] += Vector3(-9.0, 34.0 * sin(_clock * 4.3), 7.0 * rock) * more
	for side in 2:
		var part := turn + PI * side
		c[MotionRig.ARM_L + side] = c[MotionRig.ARM_L + side].lerp(Vector3(122.0 + 48.0 * sin(part), 30.0 + 12.0 * cos(part), 52.0 - 44.0 * cos(part - 0.5)), more)
		c[MotionRig.HAND_L + side] = c[MotionRig.HAND_L + side].lerp(Vector3(0.0, 44.0 * cos(part), 0.0), more)
		var kick := turn * 1.5 + PI * side
		c[MotionRig.LEG_L + side] = c[MotionRig.LEG_L + side].lerp(Vector3(30.0 + 48.0 * sin(kick), 12.0, 0.75 + 0.2 * cos(kick)), more)


## How many times a paw has gone in so far. Whoever draws the water makes a ring each time it goes up.
func strokes() -> int:
	return floori(_stroke * 2.0)
