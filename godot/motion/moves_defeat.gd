extends RefCounted
## One reaction to losing for each animal. Let it finish before the podium takes another turn.
## In a match the first touch of a button still takes over.


static func build() -> Dictionary:
	return {
		defeat_pup = _pup(), defeat_bun = _bun(), defeat_coon = _coon(), defeat_fox = _fox(),
		defeat_panda = _panda(), defeat_duck = _duck(), defeat_husky = _husky(), defeat_lop = _lop(),
		defeat_cat = _cat(), defeat_axolotl = _axolotl(), defeat_otter = _otter(), defeat_dragon = _dragon(),
	}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func _loss(keys: Array, faces: Array, options := {}) -> MotionClip:
	var settings := {soft = true, attack = 15.0, settle = 12.0, faces = faces}
	settings.merge(options, true)
	return MotionClip.make(keys, settings)


## Biscuit starts cheering too soon. One paw stays up a moment longer, in case there's been a mistake.
static func _pup() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0, -0.1, -0.02), pelvis = v(6, 0, 0), torso = v(9, 0, 0), head = v(-6, 0, 0), mix = v(0.54, 1, 1),
			armA = v(35, 22, 62), armB = v(24, 28, 58), handA = v(10, 16, 0), handB = v(10, 16, 0)}],
		[0.22, {hip = v(0, -0.012, 0.018), pelvis = v(-6, 0, 0), torso = v(-9, 0, -6), head = v(-9, 6, -4),
			armA = v(154, 53, 13), armB = v(142, 59, 20), handA = v(-6, -22, 0), handB = v(-6, -22, 0)}],
		[0.36, {hip = v(0, -0.04, 0.01), torso = v(-3, 0, 2), armB = v(159, 56, 12)}],
		[0.56, {head = v(-3, -32, 16), armA = v(146, 54, 24), armB = v(138, 56, 15)}],
		[0.83, {hip = v(0.035, -0.052, 0), pelvis = v(1, -6, 4), torso = v(2, -10, -5), head = v(-2, -34, 18),
			armA = v(145, 52, 20), armB = v(56, 37, 25), handB = v(5, 28, 0)}],
		[1.05, {armB = v(-9, 12, 6), head = v(2, 5, -12)}],
		[1.24, {hip = v(0.025, -0.05, -0.01), torso = v(6, 6, -6), armA = v(136, 42, 25)}],
		[1.5, {hip = v(0, -0.15, -0.045), pelvis = v(10, 0, 0), torso = v(23, 5, 4), head = v(19, 4, 3),
			armA = v(16, 20, 10), armB = v(23, 16, 8), handA = v(4, 24, 0)}],
		[1.72, {head = v(24, 2, 5), armA = v(-15, 12, 8), armB = v(-9, 15, 12)}],
		[2.12, {hip = v(-0.04, -0.095, -0.03), pelvis = v(5, 0, -5), torso = v(15, -12, 9), head = v(-17, -16, 22),
			armA = v(46, 12, 67), armB = v(4, 15, 12)}],
		[2.43, {armA = v(92, 17, 13), handA = v(14, 28, 0), head = v(-14, -10, 18)}],
		[2.85, {hip = v(-0.03, -0.09, -0.02), torso = v(13, -10, 7), head = v(-12, -8, 16), armA = v(82, 14, 17)}],
		[3.15, {hip = v(0, -0.12, -0.03), torso = v(22, 0, 0), armA = v(-5, 15, 8), handA = v(4, 22, 0)}],
		[3.6, {hip = v(0, -0.08, -0.015), pelvis = v(4, 0, 0), torso = v(13, 0, 0), head = v(8, -6, 8), armA = v(5, 13, 18)}],
	], [[0.0, "joy"], [0.38, "awe"], [0.92, "wary"], [1.38, "wince"], [1.85, "sad"]])


## Mochi taps the same foot twice, balances there and brings it down hard enough to rattle both ears.
static func _bun() -> MotionClip:
	var keys := [
		[0.0, {hip = v(0, -0.055, 0), pelvis = v(0, 0, 0), torso = v(-8, 0, 0), head = v(-10, 6, 8), mix = v(0.45, 1, 1),
			armA = v(56, 6, 83), armB = v(56, 6, 83), handA = v(12, 34, 0), handB = v(12, 34, 0)}],
		[0.27, {hip = v(-0.052, -0.08, -0.02), torso = v(13, 4, 8), head = v(5, 2, -8),
			armA = v(12, 42, 99), armB = v(12, 42, 99), handA = v(56, 12, 0), handB = v(56, 12, 0)}],
		[1.14, {head = v(8, 0, -9), armA = v(8, 38, 104), armB = v(8, 38, 104)}],
		[1.35, {armA = v(91, 55, 38), armB = v(101, 61, 45), head = v(-10, 10, -14)}],
		[1.59, {armA = v(116, 49, 43), armB = v(119, 58, 38), handA = v(0, 19, 0), handB = v(0, 19, 0)}],
		[1.79, {armA = v(-10, 39, 16), armB = v(-12, 41, 14), head = v(11, 0, 0)}],
		[1.92, {head = v(18, 0, 0), armA = v(-24, 26, 9), armB = v(-26, 26, 9)}],
		[2.24, {hip = v(-0.02, -0.045, 0), pelvis = v(-3, 8, -4), torso = v(-4, 11, 8), head = v(-18, 29, 6),
			armA = v(54, 4, 94), armB = v(51, 3, 95), handA = v(20, 29, 0), handB = v(20, 29, 0)}],
		[2.73, {hip = v(-0.02, -0.05, 0), head = v(-13, 27, 6), armA = v(53, 5, 90), armB = v(50, 4, 92)}],
		[3.24, {hip = v(0, -0.07, 0), pelvis = v(1, 4, 0), torso = v(9, 2, 2), head = v(-2, 8, -7),
			armA = v(40, 5, 82), armB = v(40, 5, 82)}],
	]
	for tap in 3:
		var big := tap == 2
		var lift: float = [0.31, 0.67, 1.14][tap]
		var down: float = [0.56, 0.92, 1.76][tap]
		keys.append([lift - 0.015, {mix = v(0.45, 1, 1)}])
		keys.append([lift, {mix = v(0.45, 0, 1), legA = v(5, 10, 0.79), footA = v(-31, 3, 0)}])
		keys.append([lift + (0.28 if big else 0.13), {
			hip = v(-0.09, -0.033, -0.03), torso = v(-14, -7, 8) if big else v(0, 0, 7),
			legA = v(62, 34, 0.73) if big else v(36, 27, 0.73), footA = v(4 if big else -11, 8, 0),
		}])
		if big:
			keys.append([1.6, {legA = v(60, 34, 0.73), torso = v(-12, -7, 8), hip = v(-0.09, -0.034, -0.03)}])
		keys.append([down - 0.015, {mix = v(0.45, 0, 1), hip = v(-0.045, -0.048, -0.015), legA = v(4, 9, 0.84), footA = v(-28, 1, 0)}])
		keys.append([down, {mix = v(0.45, 1, 1)}])
		keys.append([down + 0.065, {hip = v(-0.02, -0.165 if big else -0.09, -0.02), torso = v(27 if big else 14, 4, 1)}])
	return _loss(keys, [[0.0, "wary"], [0.22, "angry"], [1.1, "effort"], [1.69, "wince"], [2.02, "angry"], [2.9, "flat"]])


## Sprout checks both empty paws, turns them over and asks the judges where the prize went.
static func _coon() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0, -0.06, -0.02), pelvis = v(2, 0, 0), torso = v(5, 0, 0), head = v(-4, 0, 0), mix = v(0.61, 1, 1),
			armA = v(60, 3, 43), armB = v(60, 3, 43), handA = v(35, 10, 0), handB = v(35, 10, 0)}],
		[0.34, {hip = v(0.04, -0.087, -0.025), torso = v(18, 11, -8), head = v(18, 24, 11),
			armA = v(77, 16, 24), handA = v(-49, -26, 0), armB = v(21, 24, 70)}],
		[0.57, {head = v(14, 29, 7), armA = v(79, 14, 33), handA = v(42, 28, 0)}],
		[0.79, {hip = v(-0.045, -0.085, -0.025), torso = v(18, -15, 7), head = v(17, -29, -14),
			armA = v(26, 21, 42), handA = v(12, 13, 0), armB = v(78, 12, 23), handB = v(-50, -26, 0)}],
		[1.05, {head = v(16, -32, -7), armB = v(79, 15, 30), handB = v(46, 28, 0)}],
		[1.23, {hip = v(0, -0.14, -0.04), pelvis = v(7, 0, 0), torso = v(20, 0, 0), head = v(8, 0, 0),
			armA = v(57, 0, 61), armB = v(57, 0, 61), handA = v(26, 10, 0), handB = v(26, 10, 0)}],
		[1.49, {hip = v(0, -0.027, 0.02), pelvis = v(-3, 0, 0), torso = v(-9, 0, 0), head = v(-11, 10, 8),
			armA = v(72, 53, 70), armB = v(72, 53, 70), handA = v(-28, -36, 0), handB = v(-28, -36, 0)}],
		[1.89, {hip = v(0.035, -0.052, 0), torso = v(-2, 12, -9), head = v(-7, 28, 12), armA = v(91, 54, 61), armB = v(62, 51, 56)}],
		[2.18, {hip = v(-0.035, -0.06, 0), torso = v(-4, -14, 9), head = v(-10, -31, -14), armA = v(63, 48, 51), armB = v(93, 54, 69)}],
		[2.48, {torso = v(2, -14, 10), head = v(-5, -29, -10), armA = v(56, 47, 48), armB = v(88, 51, 62)}],
		[2.72, {hip = v(0, -0.098, -0.01), torso = v(18, 0, 0), head = v(12, 0, 0),
			armA = v(-14, 19, 14), armB = v(-14, 19, 14), handA = v(0, 29, 0), handB = v(0, 29, 0)}],
		[3.28, {hip = v(0, -0.067, -0.02), pelvis = v(4, 0, 0), torso = v(11, 4, -3), head = v(-6, 20, -9),
			armA = v(27, 12, 61), armB = v(23, 14, 57), handA = v(26, 10, 0), handB = v(26, 10, 0)}],
	], [[0.0, "awe"], [0.29, "curious"], [0.74, "wary"], [1.2, "effort"], [1.42, "roar"], [1.8, "awe"], [2.52, "flat"]])


## Maple offers an extravagantly gracious introduction to the winner. The smile drops before the paw does.
static func _fox() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0.045, -0.048, 0), pelvis = v(1, -4, 7), torso = v(-4, 12, -9), head = v(-7, 22, 8), mix = v(0.55, 1, 1),
			armA = v(11, 31, 84), armB = v(14, 29, 77), handA = v(38, 16, 0), handB = v(43, 10, 0)}],
		[0.35, {torso = v(-9, 20, -12), head = v(-11, 25, 9), armA = v(45, 6, 78), armB = v(36, 8, 94)}],
		[0.62, {hip = v(0.065, -0.063, -0.015), pelvis = v(0, 7, 9), torso = v(4, 28, -15), head = v(2, 9, 4),
			armA = v(68, 1, 51), handA = v(39, 12, 0), armB = v(49, 2, 80), handB = v(31, -22, 0)}],
		[0.98, {hip = v(0.052, -0.112, -0.047), pelvis = v(12, -6, 7), torso = v(15, -17, 4), head = v(-9, -29, -9),
			armA = v(83, 58, 24), handA = v(-48, -34, 0), armB = v(47, 0, 86)}],
		[1.21, {head = v(-16, -25, -6), armA = v(99, 60, 35), handA = v(-38, -26, 0)}],
		[1.64, {hip = v(0.04, -0.105, -0.046), torso = v(12, -18, 4), head = v(-12, 9, 1),
			armA = v(95, 58, 30), armB = v(44, 1, 83)}],
		[1.96, {hip = v(0.034, -0.11, -0.042), head = v(-9, 17, 0), armA = v(88, 56, 24), handA = v(-10, 22, 0)}],
		[2.18, {torso = v(10, -10, 5), armA = v(12, 27, 5), armB = v(35, 6, 72)}],
		[2.5, {hip = v(-0.06, -0.051, 0), pelvis = v(0, 9, -9), torso = v(-6, 15, 15), head = v(-13, 27, -12),
			armA = v(8, 41, 98), handA = v(59, 10, 0), armB = v(6, 10, 18), handB = v(0, 6, 0)}],
		[2.96, {head = v(-9, 25, -10), armA = v(10, 39, 95)}],
		[3.44, {hip = v(-0.036, -0.045, 0), pelvis = v(0, 2, -5), torso = v(0, 2, 6), head = v(-2, 4, -4), armA = v(9, 26, 62)}],
	], [[0.0, "wary"], [0.3, "smug"], [0.88, "happy"], [1.52, "flat"], [2.28, "angry"], [2.68, "flat"]])


## Boba's chin gets too heavy. Two paws prop it up, until one slips and wakes the whole panda.
static func _panda() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0, -0.023, 0.032), pelvis = v(-8, 0, 0), torso = v(-7, 0, 0), head = v(7, 0, 0), mix = v(0.44, 1, 1),
			armA = v(13, 30, 23), armB = v(13, 30, 23), handA = v(4, 0, 0), handB = v(4, 0, 0)}],
		[0.33, {hip = v(0, -0.045, 0.02), head = v(1, -14, 5), armA = v(36, 29, 34), armB = v(32, 26, 31)}],
		[0.71, {hip = v(0, -0.184, -0.063), pelvis = v(12, 0, 0), torso = v(22, 0, 0), head = v(6, -2, 8),
			armA = v(67, 7, 76), armB = v(67, 7, 76), handA = v(16, 15, 0), handB = v(16, 15, 0)}],
		[0.97, {hip = v(0, -0.135, -0.036), torso = v(10, 0, 0), head = v(-11, -4, 2), armA = v(87, 7, 62), armB = v(87, 7, 62)}],
		[1.36, {hip = v(0.015, -0.144, -0.04), torso = v(11, 2, -3), head = v(-8, -3, -4),
			armA = v(80, 7, 64), armB = v(86, 7, 62)}],
		[1.87, {hip = v(0.047, -0.16, -0.046), pelvis = v(11, 0, 5), torso = v(15, 3, -13), head = v(6, 4, -17),
			armA = v(63, 9, 72), armB = v(85, 6, 54)}],
		[2.06, {torso = v(16, 3, -15), head = v(9, 6, -19), armA = v(61, 11, 68)}],
		[2.25, {hip = v(0.055, -0.208, -0.058), torso = v(28, 8, -24), head = v(19, 13, -17),
			armA = v(18, 34, 26), armB = v(81, 34, 41)}],
		[2.51, {hip = v(-0.025, -0.048, 0.015), pelvis = v(-5, 0, -3), torso = v(-10, -5, 12), head = v(-6, -10, 6),
			armA = v(74, 56, 22), armB = v(95, 58, 24), handA = v(-6, -28, 0), handB = v(-6, -28, 0)}],
		[2.77, {hip = v(0, -0.08, 0.022), torso = v(0, -5, 6), head = v(2, -19, 8), armA = v(61, 48, 22), armB = v(72, 49, 27)}],
		[3.12, {head = v(4, 18, -8), armA = v(30, 32, 19), armB = v(34, 33, 23)}],
		[3.72, {hip = v(0, -0.085, 0.012), pelvis = v(-5, 0, 0), torso = v(8, 0, 2), head = v(18, 5, -2),
			armA = v(3, 17, 15), armB = v(3, 17, 15), handA = v(0, 15, 0), handB = v(0, 15, 0)}],
	], [[0.0, "flat"], [0.42, "sad"], [1.45, "asleep"], [2.26, "scared"], [2.83, "wary"], [3.23, "flat"]], {attack = 10.0})


## Pip tries to get a word in. A flurry of quick wingbeats and one final, very long honk.
static func _duck() -> MotionClip:
	var keys := [
		[0.0, {hip = v(0, -0.054, -0.025), pelvis = v(8, 0, 0), torso = v(-13, 0, 0), head = v(-12, 0, 0), mix = v(0.56, 1, 1),
			armA = v(-21, 26, 8), armB = v(-21, 26, 8), handA = v(-22, -27, 0), handB = v(-22, -27, 0)}],
		[0.23, {hip = v(-0.025, -0.1, -0.03), torso = v(18, -14, 4), head = v(-4, -22, 6), armA = v(-9, 45, 7), armB = v(-7, 42, 6)}],
		[1.38, {hip = v(0, -0.138, -0.04), pelvis = v(14, 0, 0), torso = v(23, 4, 0), head = v(7, 2, 0),
			armA = v(-23, 20, 3), armB = v(-23, 20, 3)}],
		[1.72, {hip = v(0, -0.027, 0.02), pelvis = v(-7, 0, 0), torso = v(-15, 0, 0), head = v(-16, 0, 0),
			armA = v(120, 66, 12), armB = v(120, 66, 12), handA = v(-10, 12, 0), handB = v(-10, 12, 0)}],
		[1.93, {torso = v(-10, 8, -5), head = v(-18, 14, -4), armA = v(101, 71, 6), armB = v(97, 72, 6)}],
		[2.22, {hip = v(0, -0.054, 0.01), torso = v(-5, -8, 5), head = v(-12, -16, 5), armA = v(81, 67, 4), armB = v(91, 70, 3)}],
		[2.52, {hip = v(0, -0.15, -0.04), pelvis = v(17, 0, 0), torso = v(21, 4, 0), head = v(12, -2, 0),
			armA = v(24, 19, 12), armB = v(24, 19, 12), handA = v(0, 34, 0), handB = v(0, 34, 0)}],
		[2.73, {torso = v(15, 4, 0), head = v(17, -2, 4), armA = v(-18, 16, 6), armB = v(-18, 16, 6)}],
		[3.26, {hip = v(0.02, -0.06, -0.012), pelvis = v(9, 2, 3), torso = v(-6, 10, -4), head = v(4, 23, 9),
			armA = v(-14, 16, 8), armB = v(-14, 16, 8), handA = v(0, -12, 0), handB = v(0, -12, 0)}],
	]
	for beat in 3:
		var t := 0.4 + 0.32 * beat
		var way := 1.0 if beat % 2 == 0 else -1.0
		var high := v(146, 48, 9)
		var low := v(-3, 26, 12)
		keys.append([t, {hip = v(0.036 * way, -0.045, 0), torso = v(-14, 15 * way, -7 * way), head = v(-9, 17 * way, -4 * way),
			armA = high, handA = v(-14, -19, 0)}])
		keys.append([t + 0.035, {armB = high, handB = v(-14, -19, 0)}])
		keys.append([t + 0.16, {hip = v(0, -0.096, -0.02), torso = v(14, 6 * way, 3 * way), head = v(1, 6 * way, 3 * way),
			armA = low, handA = v(-3, 22, 0)}])
		keys.append([t + 0.195, {armB = low, handB = v(-3, 22, 0)}])
	return _loss(keys, [[0.0, "awe"], [0.2, "angry"], [0.37, "roar"], [0.83, "effort"], [1.01, "roar"],
		[1.25, "effort"], [1.54, "howl"], [2.36, "wince"], [2.77, "flat"]])


## Pebble insists on a rematch. Two jabs at empty air, a beckoning paw, then a long wait.
static func _husky() -> MotionClip:
	return _loss([
		[0.0, {hip = v(-0.03, -0.093, -0.035), pelvis = v(4, -10, 0), torso = v(13, -9, 7), head = v(-11, 9, -7), mix = v(0.68, 1, 1),
			armA = v(66, 16, 78), armB = v(64, 11, 88), handA = v(18, 18, 0), handB = v(20, 18, 0)}],
		[0.24, {hip = v(0.052, -0.063, 0.01), pelvis = v(0, 13, 4), torso = v(5, 22, -15), head = v(4, -8, 4),
			armA = v(19, 28, 91), armB = v(97, 31, 8), handB = v(7, 2, 0)}],
		[0.32, {armB = v(96, 31, 8)}],
		[0.45, {hip = v(0.02, -0.108, -0.02), torso = v(8, 4, -5), head = v(-2, -3, 0),
			armA = v(46, 22, 91), armB = v(63, 8, 81), handB = v(14, 20, 0)}],
		[0.66, {hip = v(-0.058, -0.062, 0.015), pelvis = v(3, -14, -3), torso = v(8, -23, 16), head = v(1, 8, -4),
			armA = v(102, 34, 7), handA = v(8, 1, 0), armB = v(14, 28, 91)}],
		[0.74, {armA = v(100, 34, 8)}],
		[0.86, {hip = v(-0.03, -0.102, -0.021), torso = v(12, -12, 7), head = v(-8, 9, -3),
			armA = v(62, 14, 78), handA = v(15, 18, 0), armB = v(66, 10, 87)}],
		[1.13, {hip = v(0.01, -0.047, 0), pelvis = v(-3, -4, 2), torso = v(-3, -12, -4), head = v(-8, 6, 6),
			armA = v(74, 14, 18), handA = v(-23, -28, 0), armB = v(34, 16, 80)}],
		[1.32, {head = v(5, 7, 2), armA = v(84, 19, 65), handA = v(12, 34, 0)}],
		[1.51, {head = v(-9, 7, 6), armA = v(72, 14, 16), handA = v(-23, -28, 0)}],
		[1.7, {head = v(3, 7, 2), armA = v(84, 19, 69), handA = v(13, 34, 0)}],
		[1.94, {hip = v(0.015, -0.065, -0.015), torso = v(6, -10, -3), head = v(-1, 8, -6), armA = v(65, 16, 78), armB = v(63, 11, 80)}],
		[2.38, {hip = v(0.016, -0.074, -0.012), torso = v(7, -9, -2), head = v(1, 18, -8), armA = v(62, 16, 81), armB = v(61, 11, 78)}],
		[2.76, {hip = v(0, -0.102, -0.022), pelvis = v(6, 0, 0), torso = v(16, 0, 3), head = v(14, -6, 6),
			armA = v(-5, 21, 8), armB = v(6, 18, 13), handA = v(0, 12, 0), handB = v(0, 12, 0)}],
		[3.27, {hip = v(0, -0.058, 0), pelvis = v(1, 0, 0), torso = v(7, 0, 0), head = v(5, -13, 9), armB = v(1, 15, 11)}],
	], [[0.0, "angry"], [0.22, "effort"], [0.8, "focused"], [1.1, "roar"], [1.85, "wary"], [2.42, "sad"]], {attack = 18.0})


## Peaches hides in both paws. A peek, a quick retreat and two little hiccups.
static func _lop() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0, -0.045, -0.01), pelvis = v(3, 0, 0), torso = v(1, 0, 3), head = v(-4, 0, 11), mix = v(0.36, 1, 1),
			armA = v(47, 2, 65), armB = v(47, 2, 65), handA = v(21, 11, 0), handB = v(21, 11, 0)}],
		[0.3, {hip = v(0, -0.068, -0.017), torso = v(6, 0, 0), head = v(4, 0, 3), armA = v(91, 3, 35), armB = v(87, 4, 34)}],
		[0.58, {hip = v(-0.015, -0.139, -0.047), pelvis = v(14, 0, 0), torso = v(22, -4, 3), head = v(21, 0, 0),
			armA = v(97, 0, 41), armB = v(97, 0, 41), handA = v(16, 16, 0), handB = v(16, 16, 0)}],
		[0.98, {hip = v(-0.02, -0.118, -0.04), torso = v(17, -5, 5), head = v(16, -4, 3), armA = v(94, 1, 39), armB = v(93, 2, 42)}],
		[1.26, {armA = v(65, 25, 69), armB = v(89, 5, 45), head = v(3, 10, -5)}],
		[1.57, {hip = v(0.036, -0.074, -0.024), pelvis = v(5, 3, 3), torso = v(5, 10, -12), head = v(-12, 21, -18),
			armA = v(36, 32, 58), armB = v(85, 5, 61)}],
		[1.92, {head = v(-9, 24, -16), armA = v(37, 30, 58), armB = v(81, 4, 61)}],
		[2.19, {hip = v(0, -0.149, -0.046), pelvis = v(13, 0, 0), torso = v(22, 0, 0), head = v(18, 0, 0),
			armA = v(94, 1, 42), armB = v(94, 1, 42)}],
		[2.49, {hip = v(0, -0.097, -0.032), torso = v(12, 0, 0), head = v(7, 0, 0), armA = v(88, 2, 44), armB = v(88, 2, 44)}],
		[2.65, {hip = v(0, -0.135, -0.045), torso = v(21, 0, 0), head = v(17, 0, 0)}],
		[2.86, {hip = v(0, -0.109, -0.035), torso = v(16, 0, 0), head = v(11, 0, 0)}],
		[3.0, {hip = v(0, -0.136, -0.044), torso = v(20, 0, 0), head = v(14, 0, 2), armA = v(82, 3, 47), armB = v(79, 2, 49)}],
		[3.68, {hip = v(-0.022, -0.079, -0.01), pelvis = v(5, 0, 0), torso = v(9, -4, 5), head = v(1, -7, 10),
			armA = v(42, 1, 78), armB = v(40, 1, 78), handA = v(28, 21, 0), handB = v(28, 21, 0)}],
	], [[0.0, "sad"], [0.34, "wince"], [1.18, "wary"], [1.56, "curious"], [1.96, "wince"], [2.41, "howl"], [3.03, "sad"]], {perk = -0.36})


## Mango couldn't care less. A flick of the wrist, nose in the air, then a furtive look back.
static func _cat() -> MotionClip:
	return _loss([
		[0.0, {hip = v(-0.035, -0.042, 0), pelvis = v(2, 4, -5), torso = v(-3, 4, 8), head = v(2, 12, -6), mix = v(0.56, 1, 1),
			armA = v(21, 18, 44), armB = v(4, 14, 11), handA = v(12, 25, 0), handB = v(0, 14, 0)}],
		[0.35, {torso = v(5, 14, 11), head = v(9, 24, 8), armA = v(65, 20, 44), handA = v(4, -29, 0)}],
		[0.68, {head = v(6, 23, -9), armA = v(70, 22, 40), handA = v(5, 14, 0)}],
		[0.85, {hip = v(-0.056, -0.051, -0.01), torso = v(2, 20, 14), head = v(3, 20, -8), armA = v(69, 19, 43), handA = v(15, 25, 0)}],
		[1.1, {hip = v(0.042, -0.047, 0.01), pelvis = v(-3, -9, 6), torso = v(-4, -22, -13), head = v(-16, -39, 7),
			armA = v(108, 54, 32), handA = v(-48, -36, 0), armB = v(-11, 23, 31)}],
		[1.42, {hip = v(0.057, -0.05, 0.01), torso = v(-3, -24, -13), head = v(-12, -40, 8), armA = v(86, 50, 26), handA = v(-12, 28, 0)}],
		[1.86, {armA = v(4, 18, 13), handA = v(4, 18, 0), armB = v(-5, 16, 18), head = v(-11, -37, 7)}],
		[2.21, {hip = v(0.047, -0.055, 0.005), torso = v(1, -20, -11), head = v(-3, 19, -9), armA = v(8, 14, 24)}],
		[2.54, {head = v(-1, 23, -11), torso = v(4, -17, -12)}],
		[2.8, {hip = v(0.055, -0.049, 0.003), torso = v(-4, -22, -14), head = v(-17, -35, 7), armA = v(19, 27, 74)}],
		[3.16, {head = v(-10, -34, 6), armA = v(15, 24, 71), handA = v(41, 24, 0)}],
		[3.64, {hip = v(0.025, -0.035, 0), pelvis = v(1, -3, 3), torso = v(-2, -8, -4), head = v(-6, -12, 3), armA = v(4, 18, 28)}],
	], [[0.0, "wary"], [0.26, "flat"], [0.96, "smug"], [1.49, "flat"], [2.08, "curious"], [2.62, "angry"], [2.91, "flat"]])


## Jelly's sigh floats away. One last reach for the bubble, and the rest of Jelly crumples in waves.
static func _axolotl() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0, -0.075, -0.02), pelvis = v(5, 0, 0), torso = v(8, 0, 0), head = v(0, 0, 6), mix = v(0.42, 1, 1),
			armA = v(34, 31, 15), armB = v(32, 35, 8), handA = v(2, -19, 0), handB = v(3, -24, 0)}],
		[0.3, {hip = v(0, -0.024, 0.022), pelvis = v(-5, 0, 0), torso = v(-10, -3, -4), head = v(-6, 5, -5),
			armA = v(47, 53, 24), armB = v(53, 54, 19)}],
		[0.61, {hip = v(0, -0.116, -0.036), pelvis = v(4, 0, 0), torso = v(10, 10, 3), head = v(-8, 36, 5),
			armA = v(2, 31, 6), armB = v(7, 36, 10), handA = v(5, 34, 0), handB = v(5, 34, 0)}],
		[0.87, {head = v(-16, 37, -6), armA = v(29, 27, 42), armB = v(-15, 24, 5)}],
		[1.15, {hip = v(0.028, -0.04, 0), pelvis = v(5, -2, 3), torso = v(8, -5, 5), head = v(-24, 37, 11),
			armA = v(119, 32, 9), armB = v(25, 44, 19), handA = v(-9, -23, 0)}],
		[1.4, {hip = v(0.034, -0.033, 0.018), torso = v(6, -4, 7), head = v(-28, 36, 7),
			armA = v(134, 42, 11), armB = v(42, 46, 17), handA = v(7, 8, 0)}],
		[1.69, {torso = v(5, -3, 4), head = v(-29, 31, 5), armA = v(122, 39, 13), handA = v(2, 32, 0)}],
		[1.97, {hip = v(0.062, -0.213, -0.056), pelvis = v(9, 0, -7), torso = v(15, 10, -12), head = v(5, 17, -13),
			armA = v(30, 35, 14), armB = v(66, 56, 16)}],
		[2.14, {head = v(15, 12, -21), armA = v(-3, 26, 11), handA = v(2, -8, 0)}],
		[2.34, {hip = v(-0.058, -0.128, -0.028), pelvis = v(3, 0, 5), torso = v(9, -9, 14), head = v(2, -8, 12),
			armA = v(41, 44, 14), armB = v(5, 26, 12), handB = v(2, -9, 0)}],
		[2.65, {hip = v(0.029, -0.183, -0.047), pelvis = v(7, 0, -4), torso = v(16, 6, -9), head = v(12, 9, -8),
			armA = v(3, 25, 13), armB = v(28, 39, 18)}],
		[2.93, {hip = v(-0.016, -0.145, -0.033), torso = v(9, -3, 6), head = v(4, -6, 7), armA = v(22, 32, 15), armB = v(8, 21, 10)}],
		[3.21, {hip = v(0.01, -0.163, -0.04), torso = v(13, 2, -3), head = v(8, 3, -4), armA = v(9, 19, 13), armB = v(16, 27, 12)}],
		[3.8, {hip = v(0, -0.078, -0.015), pelvis = v(2, 0, 0), torso = v(6, 0, 0), head = v(0, 0, 7),
			armA = v(12, 22, 15), armB = v(14, 25, 15), handA = v(0, 11, 0), handB = v(0, 11, 0)}],
	], [[0.0, "sad"], [0.34, "howl"], [0.7, "curious"], [1.09, "awe"], [1.77, "wince"], [2.23, "queasy"], [2.98, "sad"]],
		{cues = [[0.59, "bubble"]]})


## Waffles clutches the heart and swoons. A check for an audience, then a bigger swoon the other way.
static func _otter() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0, -0.068, 0.015), pelvis = v(-5, 0, 0), torso = v(-9, -4, 3), head = v(-5, 0, 0), mix = v(0.37, 1, 1),
			armA = v(36, 28, 76), armB = v(38, 28, 74), handA = v(22, 20, 0), handB = v(20, 18, 0)}],
		[0.32, {hip = v(0.023, -0.107, -0.021), pelvis = v(7, -2, 1), torso = v(17, -8, -11), head = v(11, -4, -14),
			armA = v(47, 5, 87), armB = v(29, 6, 75), handA = v(44, 13, 0), handB = v(40, 5, 0)}],
		[0.52, {head = v(8, -4, -11), armA = v(50, 6, 89), armB = v(27, 4, 71)}],
		[0.91, {hip = v(0.057, -0.058, 0.068), pelvis = v(-1, 6, 8), torso = v(-23, -16, 12), head = v(-14, -11, 16),
			armB = v(116, 38, 35), handB = v(-11, 8, 0)}],
		[1.2, {hip = v(0.056, -0.061, 0.063), torso = v(-21, -16, 10), head = v(-10, -10, 15), armB = v(118, 39, 44)}],
		[1.48, {torso = v(-12, -12, 6), head = v(5, 18, 9), armB = v(93, 42, 43)}],
		[1.74, {head = v(6, 21, 8), armB = v(91, 40, 39)}],
		[2.06, {hip = v(0, -0.145, -0.024), pelvis = v(9, 0, 0), torso = v(15, 0, 0), head = v(12, 0, -2),
			armA = v(31, 6, 72), armB = v(49, 6, 88), handA = v(41, 7, 0), handB = v(43, 15, 0)}],
		[2.47, {hip = v(-0.078, -0.069, 0.074), pelvis = v(0, -6, -10), torso = v(-26, 17, -16), head = v(-17, 14, -16),
			armA = v(140, 48, 16), handA = v(-19, -31, 0)}],
		[2.88, {hip = v(-0.072, -0.071, 0.068), torso = v(-21, 13, -12), head = v(-14, 13, -15),
			armA = v(113, 53, 24), handA = v(-8, 25, 0)}],
		[3.32, {hip = v(-0.042, -0.106, 0.02), pelvis = v(0, -5, -5), torso = v(13, -7, 7), head = v(9, -2, 4),
			armA = v(17, 23, 8), armB = v(43, 9, 77)}],
		[3.77, {hip = v(-0.012, -0.066, 0.016), pelvis = v(-3, 0, -2), torso = v(8, 0, 4), head = v(7, 3, 6),
			armA = v(3, 13, 18), armB = v(23, 14, 57), handA = v(6, 12, 0), handB = v(28, 15, 0)}],
	], [[0.0, "awe"], [0.27, "sad"], [0.7, "howl"], [1.33, "wary"], [1.88, "wince"], [2.23, "howl"], [3.02, "sad"]])


## Kiwi snorts in outrage, bats away the smoke, and pretends the second little puff never happened.
static func _dragon() -> MotionClip:
	return _loss([
		[0.0, {hip = v(0, -0.048, 0.015), pelvis = v(-4, 0, 0), torso = v(-7, 6, 0), head = v(-5, 12, -7), mix = v(0.52, 1, 1),
			armA = v(7, 39, 96), armB = v(7, 39, 96), handA = v(48, 13, 0), handB = v(48, 13, 0)}],
		[0.3, {hip = v(-0.037, -0.046, 0.03), pelvis = v(-6, -6, -4), torso = v(-9, -11, 9), head = v(-9, -10, 6)}],
		[0.53, {hip = v(0.03, -0.125, -0.045), pelvis = v(9, 2, 3), torso = v(17, 18, -7), head = v(-4, 34, -6),
			armA = v(-11, 37, 31), armB = v(-8, 39, 34), handA = v(-6, 24, 0), handB = v(-6, 24, 0)}],
		[0.84, {hip = v(0.02, -0.077, -0.01), torso = v(3, 14, -4), head = v(-9, 31, -9), armA = v(48, 45, 56)}],
		[1.07, {pelvis = v(4, 9, 3), torso = v(4, 19, -9), head = v(-9, 21, -6), armA = v(107, 38, 33), handA = v(-11, -25, 0)}],
		[1.35, {hip = v(-0.04, -0.094, -0.01), pelvis = v(3, -9, -4), torso = v(13, -23, 9), head = v(-7, 4, 6),
			armA = v(86, -15, 19), handA = v(28, 6, 0), armB = v(6, 39, 55)}],
		[1.62, {pelvis = v(4, 5, 1), torso = v(4, 13, -7), head = v(-6, 11, -8),
			armA = v(95, 47, 15), handA = v(-23, -30, 0)}],
		[1.95, {hip = v(0.025, -0.05, 0.017), pelvis = v(-4, 2, 3), torso = v(-9, -4, -7), head = v(-8, -15, 8),
			armA = v(18, 28, 51), armB = v(12, 32, 69), handA = v(16, 14, 0), handB = v(36, 13, 0)}],
		[2.18, {hip = v(0.021, -0.056, 0.015), torso = v(-8, -5, -6), head = v(-9, -16, 7)}],
		[2.35, {hip = v(0, -0.097, -0.017), pelvis = v(5, 0, 0), torso = v(8, -14, 0), head = v(-4, -34, 4),
			armA = v(21, 33, 21), armB = v(20, 36, 33)}],
		[2.58, {hip = v(0, -0.06, 0.005), torso = v(1, -10, 0), head = v(-9, -31, 7), armA = v(22, 29, 27), armB = v(28, 29, 39)}],
		[2.97, {hip = v(0.054, -0.052, 0.012), pelvis = v(-2, 8, 6), torso = v(-7, 12, -11), head = v(-12, 31, 4),
			armA = v(58, 6, 93), armB = v(43, 5, 82), handA = v(41, 9, 0), handB = v(39, 7, 0)}],
		[3.42, {head = v(-8, 29, 4), armA = v(57, 7, 91), armB = v(43, 6, 82)}],
		[3.89, {hip = v(0.022, -0.06, 0), pelvis = v(0, 3, 3), torso = v(3, 2, -4), head = v(0, 13, 3),
			armA = v(32, 14, 71), armB = v(31, 16, 63)}],
	], [[0.0, "angry"], [0.29, "effort"], [0.47, "roar"], [0.73, "wary"], [1.07, "angry"], [1.86, "smug"],
		[2.22, "wince"], [2.4, "awe"], [2.82, "flat"]], {cues = [[0.51, "puff"], [2.33, "puff"]]})
