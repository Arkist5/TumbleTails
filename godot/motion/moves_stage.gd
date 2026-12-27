class_name MotionMovesStage
## For the menus and the podium: clapping, cheering and being very pleased with yourself. A is the animal's left.


static func build() -> Dictionary:
	return {clap = _clap(), cheer = _cheer(), proud = _proud(), wish = _wish(),
			portrait = _portrait(), astonished = _astonished()}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## A greeting that holds while the other player chooses their pose. Raise
## the outside paw, tuck the other one onto the hip and lean into frame.
static func _portrait() -> MotionClip:
	var keys := [
		[0.0, {mix = v(.46,1,1), stepA = v(.059,.0,16), stepB = v(.044,.0,19),
				armB = v(-14,50,95), handB = v(34,30,0), pelvis = v(0,3,4), torso = v(-5,4,-8)}],
		[.0, {hip = v(-.042,-.019,0), head = v(-4,-5,11),
				armA = v(106,76,63), handA = v(0,-18,0)}],
		[.39, {armA = v(100,72,78), handA = v(0,12,0)}],
		[.72, {hip = v(-.019,-.003,.006), head = v(-7,-3,7),
				armA = v(106,76,63), handA = v(0,-18,0)}],
		[.97, {armA = v(100,72,87), handA = v(0,16,0)}],
		[1.19, {armA = v(103,74,73), handA = v(0,-8,0)}],
	]
	return MotionClip.make(keys, {loops = true, length = 1.74, attack = 14., settle = 15.,
			soft = true, wag = .83, perk = .57, faces = [[.0,"joy"]]})


## A double take held for the picture, paws at either side of the snout.
static func _astonished() -> MotionClip:
	var keys := [
		[.0, {mix = v(.49,1,1), stepA = v(.064,0,19), stepB = v(.04,0,14), pelvis = v(-3,3,5),
				torso = v(-6,-6,-7), armA = v(86,24,87), armB = v(86,24,87),
				handA = v(58,-16,0), handB = v(58,-16,0)}],
		[.0, {hip = v(0,-.032,-.043), head = v(-3,0,-11)}],
		[.32, {hip = v(0,-.007,-.026), head = v(-7,0,-5),
				armA = v(96,32,74), armB = v(96,32,74)}],
		[.68, {armA = v(88,27,86), armB = v(88,27,86)}],
		[1.17, {hip = v(0,-.018,-.029), head = v(-6,-3,-9)}],
	]
	return MotionClip.make(keys, {loops = true, length = 1.59, attack = 17., settle = 15.,
			soft = true, wag = .41, perk = 1., faces = [[.0,"awe"]]})


## Quick happy clapping in front of the chest, bouncing along, a look to either side.
static func _clap() -> MotionClip:
	var keys := [[0.0, {mix = v(0.5, 1, 1), stepA = v(0.03, 0, 12), stepB = v(0.03, 0, 12)}]]
	for i in 8:
		var t := i * 0.24
		var way := 1.0 if i % 4 < 2 else -1.0
		keys.append([t, {armA = v(84, 46, 56), armB = v(84, 46, 56), handA = v(18, -14, 0), handB = v(18, -14, 0), hip = v(0.03 * way, -0.02, 0)}])
		keys.append([t + 0.1, {armA = v(76, 4, 48), armB = v(74, 1, 50), handA = v(30, 8, 0), handB = v(30, 8, 0), hip = v(0.03 * way, -0.075, 0)}])
		keys.append([t + 0.14, {armA = v(76, 6, 49), armB = v(74, 3, 51)}])
	keys.append([0.3, {pelvis = v(2, 6, 5), torso = v(-3, 8, -8), head = v(-8, 10, 12)}])
	keys.append([1.26, {pelvis = v(2, -6, -5), torso = v(-3, -8, 8), head = v(-8, -10, -12)}])
	return MotionClip.make(keys, {loops = true, length = 1.92, attack = 14.0, settle = 13.0, soft = true, wag = 0.6, faces = [[0.0, "happy"], [0.96, "joy"]]})


## Both arms thrown up with every jump.
static func _cheer() -> MotionClip:
	var keys := [[0.0, {mix = v(0.5, 1, 1), stepA = v(0.04, 0, 12), stepB = v(0.04, 0, 12)}]]
	for i in 2:
		var t := i * 0.62
		var way := 1.0 if i == 0 else -1.0
		keys.append([t + 0.04, {hip = v(0, -0.14, -0.02), pelvis = v(10, 0, 0), torso = v(14, 0, 0), head = v(-6, 0, 0), armA = v(40, 44, 70), armB = v(40, 44, 70), handA = v(0, 10, 0), handB = v(0, 10, 0)}])
		MotionMovesIdle.hop(keys, t + 0.17, 0.3, 0.17, v(-22, 16, 0.76))
		keys.append([t + 0.32, {pelvis = v(-4, 0, 5 * way), torso = v(-14, 0, -10 * way), head = v(-14, 0, 12 * way), armA = v(162, 42, 10), armB = v(162, 42, 10), handA = v(0, -26, 0), handB = v(0, -26, 0)}])
		keys.append([t + 0.5, {armA = v(150, 52, 26), armB = v(150, 52, 26)}])
	return MotionClip.make(keys, {loops = true, length = 1.24, attack = 15.0, settle = 14.0, soft = true, wag = 1.0, faces = [[0.0, "joy"], [0.62, "laugh"]]})


## Paws on the hips, chest out, nose up. A nod to one side, a nod to the other. Yes. Me.
static func _proud() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.5, 1, 1), stepA = v(0.05, 0, 18), stepB = v(0.05, 0, 18), armA = v(-16, 52, 98), armB = v(-16, 52, 98), handA = v(34, 30, 0), handB = v(34, 30, 0)}],
		[0.3, {hip = v(0, -0.025, 0.04), pelvis = v(-8, 0, 0), torso = v(-15, 0, 0), head = v(-10, 0, 0)}],
		[0.8, {hip = v(0.03, -0.02, 0.045), pelvis = v(-8, 6, 4), torso = v(-17, 8, -5), head = v(-12, 20, 8)}],
		[1.3, {torso = v(-15, 8, -5), head = v(-2, 20, 8)}],
		[1.7, {hip = v(-0.03, -0.02, 0.045), pelvis = v(-8, -6, -4), torso = v(-17, -8, 5), head = v(-12, -20, -8)}],
		[2.2, {torso = v(-15, -8, 5), head = v(-2, -20, -8)}],
	]
	return MotionClip.make(keys, {loops = true, length = 2.6, attack = 12.0, settle = 12.0, soft = true, wag = 0.5, perk = 0.6, faces = [[0.0, "smug"]]})


## A small intake of breath. Puff the cheeks, lean into the candles, check
## for a straggler, then catch sight of the spring winding up.
static func _wish() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.42, 1, 1), stepA = v(0.05, 0, 11), stepB = v(0.04, 0, 17)}],
		[0.10, {hip = v(0, -0.084, 0), pelvis = v(4, 0, 0), torso = v(8, 4, 0), head = v(-12, 0, 3),
				armA = v(61, 36, 50), armB = v(63, 35, 51), handA = v(20, 4, 0), handB = v(20, 5, 0)}],
		[0.36, {hip = v(-0.01, 0.0, -0.052), pelvis = v(-7, -3, 3), torso = v(-13, -6, -4), head = v(-7, 6, 1),
				armA = v(-5, 64, 49), armB = v(-1, 59, 42), handA = v(12, -16, 0), handB = v(10, -17, 0)}],
		[0.46, {torso = v(-14, -4, -3), head = v(-6, 5, 1)}],
		[0.63, {hip = v(0, -0.013, 0.086), pelvis = v(10, 1, 0), torso = v(14, 2, 1), head = v(-28, 4, -1),
				armA = v(25, 72, 22), armB = v(31, 77, 19), handA = v(5, -14, 0), handB = v(7, -18, 0)}],
		[0.89, {hip = v(0, -0.032, 0.094), head = v(-31, -5, -3)}],
		[1.08, {hip = v(0, -0.027, 0.066), pelvis = v(4, 2, -3), torso = v(9, 7, 4), head = v(-16, 5, 10),
				armA = v(28, 50, 68), armB = v(35, 51, 61)}],
		[1.22, {hip = v(0, -0.111, 0.02), torso = v(4, 2, 0), head = v(-7, 1, 0)}],
	]
	return MotionClip.make(keys, {attack = 18., settle = 16., soft = true, wag = .51,
			faces = [[0., "curious"], [.22, "awe"], [.444, "wish"], [.924, "curious"], [1.091, "awe"]]})
