class_name MotionMovesFeel
## Short answers to what just happened: a fright, getting wet, losing.


static func build() -> Dictionary:
	return {
		startle = _startle(), shake = _shake(), sulk = _sulk(), slow_clap = _slow_clap(), tantrum = _tantrum(),
	}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## Straight up with everything out sideways, and down ready to run.
static func _startle() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.6, 1, 1), stepA = v(0.04, 0, 14), stepB = v(0.04, 0, 14)}],
		[0.05, {hip = v(0, -0.09, 0), torso = v(12, 0, 0), head = v(-6, 0, 0), armA = v(30, 40, 60), armB = v(30, 40, 60)}],
		[0.23, {torso = v(-16, 0, 0), head = v(-10, 0, 0), pelvis = v(-4, 0, 0), armA = v(110, 84, 20), armB = v(110, 84, 20), handA = v(0, -34, 0), handB = v(0, -34, 0)}],
		[0.44, {hip = v(0, -0.12, -0.03), torso = v(14, 0, 0), head = v(-12, 0, 0), pelvis = v(6, 0, 0), armA = v(64, 40, 90), armB = v(64, 40, 90), handA = v(20, 20, 0), handB = v(20, 20, 0)}],
		[0.85, {hip = v(0, -0.09, -0.03), torso = v(12, 0, 0), head = v(-10, 0, 0), pelvis = v(6, 0, 0), armA = v(62, 30, 100), armB = v(62, 30, 100)}],
		[1.2, MotionMovesIdle.REST],
	]
	MotionMovesIdle.hop(keys, 0.1, 0.26, 0.15, v(10, 34, 0.86))
	return MotionClip.make(keys, {attack = 40.0, settle = 14.0, soft = true, perk = 0.9, faces = [[0.0, "scared"]]})


## A wet-dog shake from the nose to the tail: the head starts it, the hips are last to get it and last to stop.
static func _shake() -> MotionClip:
	var keys := [
		[0.0, {hip = v(0, -0.05, 0), torso = v(6, 0, 0), head = v(8, 0, 0), pelvis = v(6, 0, 0), armA = v(6, 24, 22), armB = v(6, 24, 22), mix = v(0.3, 1, 1), stepA = v(0.06, 0, 18), stepB = v(0.06, 0, 18)}],
		[0.2, {hip = v(0, -0.12, -0.03), pelvis = v(20, 0, 0), torso = v(22, 0, 0), head = v(16, 0, 0)}],
		[1.0, {hip = v(0, -0.11, -0.03)}],
	]
	var way := 1.0
	for i in 11:
		var t := 0.22 + i * 0.075
		var big := sin(PI * (i + 1.5) / 13.0)
		keys.append([t, {head = v(16 - i * 0.6, 50 * way * big, 22 * way * big)}])
		keys.append([t + 0.03, {
			torso = v(20 - i, 27 * way * big, 6 * way * big), armA = v(14 - 20 * way * big, 34 + 42 * big, 24), armB = v(14 + 20 * way * big, 34 + 42 * big, 24),
			handA = v(0, 34 * way * big, 0), handB = v(0, -34 * way * big, 0),
		}])
		keys.append([t + 0.06, {pelvis = v(18 - i, -19 * way * big, 5 * way * big)}])
		way = -way
	keys.append([1.32, {hip = v(0, -0.01, 0), pelvis = v(0, 0, 0), torso = v(-8, 0, 0), head = v(-10, 0, 0), armA = v(4, 30, 20), armB = v(4, 30, 20)}])
	keys.append([1.65, MotionMovesIdle.REST])
	return MotionClip.make(keys, {attack = 18.0, settle = 12.0, soft = true, wag = 1.0, faces = [[0.0, "wince"], [1.2, "joy"]], cues = [[0.28, "drops"], [0.44, "drops"], [0.6, "drops"], [0.76, "drops"], [0.92, "drops"]]})


static func _sulk() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0.02, -0.075, -0.01), pelvis = v(4, 0, 2), torso = v(27, 5, -3), head = v(30, 8, 8), mix = v(0.3, 1, 1),
			armA = v(-4, 9, 6), armB = v(-4, 9, 6), handA = v(0, 14, 0), handB = v(0, 14, 0), stepA = v(-0.02, 0, -4), stepB = v(-0.02, 0, -4),
		}],
		[0.8, {hip = v(0.02, -0.055, -0.01), torso = v(17, 5, -3), head = v(24, 2, 6)}],
		[1.15, {hip = v(0.0, -0.09, -0.01), torso = v(33, 0, 0), head = v(34, -4, 0), armA = v(4, 7, 4), armB = v(4, 7, 4)}],
		[1.6, {torso = v(31, -4, 2), head = v(32, -14, -6)}],
		[1.85, {head = v(32, 12, -6)}],
		[2.1, {head = v(32, -12, -4)}],
		[2.35, {head = v(32, 8, 4)}],
		[2.95, {hip = v(-0.02, -0.06, 0), torso = v(12, -4, 3), head = v(-8, -8, -12), armA = v(16, 12, 30), armB = v(16, 12, 30)}],
		[3.7, {hip = v(-0.02, -0.055, 0), torso = v(12, -4, 3), head = v(-9, -10, -14), armA = v(16, 12, 30), armB = v(16, 12, 30)}],
	], {loops = true, length = 4.4, attack = 8.0, settle = 12.0, soft = true, faces = [[0.0, "sad"]]})


## Clap. ... Clap. ... Clap. Weight on one hip, not looking.
static func _slow_clap() -> MotionClip:
	var keys := [[0.0, {
		hip = v(0.065, -0.045, 0), pelvis = v(0, -8, 11), torso = v(-3, 8, -14), head = v(2, 24, 10), mix = v(0.5, 1, 1),
		stepA = v(0, 0, 16), stepB = v(0.05, 0.07, 20),
	}]]
	for i in 3:
		var t := 0.05 + i * 0.8
		keys.append([t, {armA = v(76, 40, 62), armB = v(76, 40, 62), handA = v(30, -14, 0), handB = v(30, -14, 0)}])
		keys.append([t + 0.42, {armA = v(76, 42, 64), armB = v(76, 42, 64)}])
		keys.append([t + 0.52, {armA = v(74, 3, 48), armB = v(70, 0, 52), handA = v(34, 10, 0), handB = v(34, 10, 0)}])
		keys.append([t + 0.6, {armA = v(73, 6, 50), armB = v(69, 3, 54), torso = v(1, 8, -14)}])
	keys.append([1.7, {head = v(-10, 26, 12), hip = v(0.065, -0.045, 0)}])
	keys.append([1.95, {head = v(4, 24, 10)}])
	return MotionClip.make(keys, {loops = true, length = 2.4, attack = 9.0, settle = 13.0, soft = true, faces = [[0.0, "flat"]]})


## Stamps, shakes both fists at the ground, folds its arms and will not look.
static func _tantrum() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.4, 1, 1), stepA = v(0.04, 0, 14), stepB = v(0.04, 0, 14), handA = v(0, 24, 0), handB = v(0, 24, 0)}],
		[1.7, {hip = v(0, -0.05, 0), pelvis = v(-2, 0, 0), torso = v(-4, -16, 0), head = v(-14, -40, 6), armA = v(66, 6, 104), armB = v(74, 4, 98), handA = v(44, 10, 0), handB = v(44, 10, 0)}],
		[2.6, {hip = v(0, -0.055, 0), pelvis = v(-2, 0, 0), torso = v(-4, -16, 0), head = v(-14, -42, 6), armA = v(66, 6, 104), armB = v(74, 4, 98), handA = v(44, 10, 0), handB = v(44, 10, 0)}],
		[2.85, {head = v(-4, -8, 0)}],
		[3.2, {head = v(-14, -42, 6)}],
	]
	for i in 6:
		var t := 0.12 + i * 0.2
		var left := i % 2 == 0
		var grounded := v(0.4, 1, 1)
		keys.append([t, {"mix": v(0.4, 0 if left else 1, 1 if left else 0), "hip": v(-0.05 if left else 0.05, -0.05, 0), "torso": v(14, 14 if left else -14, 0), "head": v(8, 0, 0),
			("legA" if left else "legB"): v(52, 12, 0.6), ("footA" if left else "footB"): v(0, 8, 0), "armA": v(18 if left else 62, 30, 104), "armB": v(62 if left else 18, 30, 104)}])
		keys.append([t + 0.1, {"mix": v(0.4, 0 if left else 1, 1 if left else 0), ("legA" if left else "legB"): v(6, 8, 0.97)}])
		keys.append([t + 0.11, {mix = grounded, hip = v(0, -0.11, 0), torso = v(22, 0, 0)}])
	keys.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return MotionClip.make(keys, {loops = true, length = 3.6, attack = 12.0, settle = 13.0, soft = true, faces = [[0.0, "roar"], [1.5, "angry"]]})
