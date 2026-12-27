class_name MotionMovesShow
## Personality: emotes, a victory dance and an idle fidget for every kind in Roster.
## Dances run on a half-second beat. A is the animal's left.

const LOOP := {loops = true, attack = 15.0, settle = 14.0, soft = true}


static func build() -> Dictionary:
	return {
		wave = _wave(), dance = _dance(), laugh = _laugh(), sleep = _sleep(), sleeping = _sleeping(),
		victory_pup = _win_pup(), victory_husky = _win_husky(), victory_lop = _win_lop(), victory_bun = _win_bun(), victory_coon = _win_coon(), victory_fox = _win_fox(),
		victory_panda = _win_panda(), victory_duck = _win_duck(), victory_cat = _win_cat(),
		victory_axolotl = _win_axolotl(), victory_otter = _win_otter(), victory_dragon = _win_dragon(),
		fidget_pup = _bored_pup(), fidget_bun = _bored_bun(), fidget_coon = _bored_coon(), fidget_fox = _bored_fox(),
		fidget_panda = _bored_panda(), fidget_duck = _bored_duck(), fidget_cat = _bored_cat(),
		fidget_axolotl = _bored_axolotl(), fidget_otter = _bored_otter(), fidget_dragon = _bored_dragon(),
	}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## Plays a half-loop, then its mirror image, so both sides match.
static func _both_ways(keys: Array, half: float, options := {}) -> MotionClip:
	var all := keys.duplicate()
	for key: Array in keys:
		var turned := {}
		for control: String in key[1]:
			var value: Vector3 = key[1][control]
			var called := control
			match control:
				"hip": value.x = -value.x
				"pelvis", "torso", "head": value = v(value.x, -value.y, -value.z)
				"mix": value = v(value.x, value.z, value.y)
				_: called = control.left(-1) + ("B" if control.ends_with("A") else "A")
			turned[called] = value
		all.append([key[0] + half, turned])
	var set_up := LOOP.duplicate()
	set_up.length = half * 2.0
	set_up.merge(options, true)
	return MotionClip.make(all, set_up)


static func _wave() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.7, 1, 1)}],
		[0.16, {
			hip = v(-0.045, -0.035, 0), pelvis = v(0, 6, -6), torso = v(-3, 6, -10), head = v(-4, 4, 12),
			armB = v(8, 24, 40), handB = v(12, 14, 0),
		}],
		[1.2, {
			hip = v(-0.045, -0.03, 0), pelvis = v(0, 6, -6), torso = v(-3, 6, -8), head = v(-4, 4, 10),
			armB = v(12, 26, 44), handB = v(12, 14, 0),
		}],
		[1.5, {
			hip = v(0, -0.03, 0), pelvis = v(1, 0, 0), torso = v(1, 0, 0), head = v(1, 0, 0), armA = v(8, 24, 30),
			armB = v(8, 22, 30), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	]
	for i in 6:
		var out := i % 2 == 0
		keys.append([0.2 + i * 0.16, {armA = v(102, 74, 56 if out else 104)}])
		keys.append([0.25 + i * 0.16, {handA = v(0, -24 if out else 26, 0)}])
	return MotionClip.make(keys, {attack = 20.0, settle = 14.0, soft = true, faces = [[0.0, "joy"]]})


## Knees bouncing on every beat, hips to one side, one paw punching up across it.
static func _dance() -> MotionClip:
	return _both_ways([
		[0.0, {
			hip = v(0.075, -0.1, 0), pelvis = v(2, -10, 11), torso = v(4, 18, -17), head = v(4, -8, 12), mix = v(0.5, 1, 1),
			armA = v(150, 34, 22), armB = v(30, 34, 96), handA = v(0, 10, 0), handB = v(20, 20, 0),
			stepA = v(0.05, 0, 16), stepB = v(0.05, 0, 16),
		}],
		[0.125, {hip = v(0.085, -0.035, 0), head = v(-4, -8, 6), armA = v(158, 40, 6)}],
		[0.25, {hip = v(0.07, -0.105, 0), torso = v(8, 20, -14), head = v(6, -8, 12), armA = v(146, 34, 30), armB = v(34, 38, 104)}],
		[0.375, {hip = v(0.02, -0.03, 0), head = v(-3, 0, 0)}],
	], 0.5, {faces = [[0.0, "happy"]]})


static func _laugh() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.4, 1, 1), stepA = v(0.03, 0, 16), stepB = v(0.03, 0, 16)}],
		[0.16, {
			hip = v(0, -0.05, -0.03), pelvis = v(-6, 0, 0), head = v(-26, 0, 6),
			armA = v(44, 10, 96), armB = v(48, 10, 100), handA = v(64, 10, 0), handB = v(64, 10, 0),
		}],
		[0.8, {
			hip = v(0, -0.12, -0.03), pelvis = v(18, 0, 0), head = v(-6, 0, -6),
			armA = v(50, 14, 104), armB = v(118, 14, 20), handA = v(60, 10, 0), handB = v(0, 0, 0),
		}],
		[1.05, {armB = v(74, 14, 30)}],
		[1.45, {
			hip = v(0, -0.06, -0.02), pelvis = v(0, 0, 0), head = v(-20, 0, 8),
			armA = v(46, 10, 98), armB = v(48, 10, 100), handB = v(64, 10, 0),
		}],
		[1.9, {
			hip = v(0, -0.03, 0), pelvis = v(1, 0, 0), torso = v(1, 0, 0), head = v(1, 0, 0), mix = v(0.7, 1, 1),
			armA = v(8, 22, 30), armB = v(8, 22, 30), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	]
	for i in 14:
		var t := 0.12 + i * 0.11
		var bent := 24.0 * sin(PI * clampf((t - 0.45) / 0.8, 0.0, 1.0))
		keys.append([t, {torso = v(-16 + bent if i % 2 == 0 else -2 + bent, 0, 0)}])
	return MotionClip.make(keys, {attack = 18.0, settle = 12.0, soft = true, faces = [[0.0, "happy"], [0.12, "laugh"], [1.6, "happy"]]})


## Nods off on its feet, folds down to a sit, and breathes.
static func _sleep() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.5, 1, 1)}],
		[0.35, {
			hip = v(0, -0.06, 0), pelvis = v(2, 0, 0), torso = v(16, 0, 0), head = v(26, 0, 10),
			armA = v(6, 18, 14), armB = v(6, 18, 14), handA = v(0, 10, 0), handB = v(0, 10, 0),
		}],
		[0.5, {head = v(-4, 0, 4), torso = v(6, 0, 0)}],
		[0.85, {hip = v(0, -0.12, -0.04), torso = v(26, 0, 0), head = v(26, 0, 14)}],
		[0.86, {mix = v(0.4, 1, 1)}],
		[0.87, {mix = v(0.4, 0, 0), legA = v(40, 12, 0.8), legB = v(40, 12, 0.8), footA = v(0, 0, 0), footB = v(0, 0, 0)}],
		[1.2, {
			hip = v(0, -0.3, -0.06), pelvis = v(-8, 0, 0), torso = v(30, 0, 6), head = v(20, 0, 16), mix = v(0.2, 0, 0),
			legA = v(82, 24, 0.95), legB = v(82, 24, 0.95), footA = v(4, 14, 0), footB = v(4, 14, 0),
			armA = v(30, 20, 18), armB = v(30, 20, 18), handA = v(20, 10, 0), handB = v(20, 10, 0),
		}],
	], {attack = 9.0, settle = 9.0, soft = true, again = &"sleeping", length = 1.2, faces = [[0.0, "calm"], [0.2, "asleep"], [0.45, "awe"], [0.62, "asleep"]]})


static func _sleeping() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.3, -0.06), pelvis = v(-8, 0, 0), torso = v(30, 0, 6), head = v(20, 0, 16), mix = v(0.2, 0, 0),
			legA = v(82, 24, 0.95), legB = v(82, 24, 0.95), footA = v(4, 14, 0), footB = v(4, 14, 0),
			armA = v(30, 20, 18), armB = v(30, 20, 18), handA = v(20, 10, 0), handB = v(20, 10, 0),
		}],
		[1.3, {torso = v(23, 0, 5), head = v(14, 0, 14), armA = v(32, 24, 20), armB = v(32, 24, 20)}],
	], {loops = true, length = 3.0, attack = 14.0, settle = 9.0, soft = true, faces = [[0.0, "asleep"]]})


## Happy tippy-taps with the whole back end wagging, then right round after its own tail.
static func _win_pup() -> MotionClip:
	var keys := [[0.0, {mix = v(0.5, 1, 1), stepA = v(0.03, 0, 12), stepB = v(0.03, 0, 12), handA = v(0, 20, 0), handB = v(0, 20, 0)}]]
	for i in 6:
		var t := i * 0.2
		var way := 1.0 if i % 2 == 0 else -1.0
		var up := "legB" if i % 2 == 0 else "legA"
		var foot := "footB" if i % 2 == 0 else "footA"
		var on := v(0.5, 1, 0) if i % 2 == 0 else v(0.5, 0, 1)
		keys.append([t + 0.02, {"hip": v(0.05 * way, -0.1, -0.03), "pelvis": v(14, -30 * way, 10 * way), "torso": v(-10, 32 * way, -10 * way), "head": v(-14, 0, 16 * way), "mix": on, up: v(52, 8, 0.58), foot: v(20, 0, 0)}])
		keys.append([t + 0.09, {hip = v(0.05 * way, -0.015, -0.03), mix = on, armA = v(64 if way > 0 else 118, 30, 96), armB = v(118 if way > 0 else 64, 30, 96)}])
		keys.append([t + 0.16, {"mix": on, up: v(16, 6, 0.93)}])
		keys.append([t + 0.18, {mix = v(0.5, 1, 1)}])
	keys.append([1.32, {hip = v(0, -0.17, 0), pelvis = v(12, -30, 0), torso = v(14, -26, 0), head = v(-4, -20, 0), armA = v(30, 40, 60), armB = v(30, 40, 60), mix = v(0.3, 1, 1)}])
	keys.append([1.42, {mix = v(0.2, 1, 1), hip = v(0, 0.0, 0)}])
	keys.append([1.43, {mix = v(0.1, 0, 0), legA = v(-6, 6, 1.0), legB = v(-6, 6, 1.0), footA = v(58, 0, 0), footB = v(58, 0, 0)}])
	keys.append([1.63, {hip = v(0, 0.27, 0), pelvis = v(0, 160, 0), torso = v(-10, 20, 0), head = v(-6, 30, 0), armA = v(150, 52, 20), armB = v(150, 52, 20), legA = v(-30, 14, 0.7), legB = v(30, 14, 0.7)}])
	keys.append([1.84, {hip = v(0, 0.0, 0), pelvis = v(0, 350, 0), torso = v(0, 0, 0), head = v(0, 0, 0), mix = v(0.3, 0, 0), legA = v(6, 6, 0.97), legB = v(6, 6, 0.97), footA = v(0, 0, 0), footB = v(0, 0, 0)}])
	keys.append([1.85, {mix = v(0.5, 1, 1)}])
	keys.append([1.95, {hip = v(0, -0.17, 0), pelvis = v(12, 362, 0), torso = v(18, 0, 0), head = v(-8, 0, 0), armA = v(70, 60, 50), armB = v(70, 60, 50)}])
	keys.append([2.2, {hip = v(0, -0.03, 0.02), pelvis = v(-4, 360, 0), torso = v(-14, 0, 0), head = v(-14, 0, 0), armA = v(158, 44, 12), armB = v(158, 44, 12)}])
	keys.append([2.5, {hip = v(0, -0.05, 0.02), pelvis = v(-4, 360, 0), torso = v(-12, 0, 0), head = v(-14, 0, 10), armA = v(154, 46, 18), armB = v(154, 46, 18), mix = v(0.5, 1, 1)}])
	return MotionClip.make(keys, {attack = 15.0, settle = 14.0, soft = true, again = &"victory_pup", same_side = false, wag = 1.0, faces = [[0.0, "happy"], [1.4, "awe"], [1.9, "laugh"]]})


## Pumps one fist down twice, then the head goes back for the longest howl it has.
static func _win_husky() -> MotionClip:
	var keys := [[0.0, {mix = v(0.5, 1, 1), stepA = v(0.06, 0.06, 20), stepB = v(0.05, -0.06, 22)}]]
	for i in 2:
		var t := i * 0.5
		keys.append([t + 0.08, {hip = v(0.03, -0.02, 0.02), pelvis = v(-4, 10, 4), torso = v(-14, 12, -8), head = v(-14, 0, 8), armA = v(172, 24, 30), armB = v(24, 30, 90), handA = v(0, 30, 0), handB = v(10, 24, 0)}])
		keys.append([t + 0.24, {hip = v(0.04, -0.17, 0), pelvis = v(12, -10, 4), torso = v(24, -14, 2), head = v(4, 0, 0), armA = v(70, 24, 116), armB = v(-20, 40, 70)}])
		keys.append([t + 0.36, {hip = v(0.04, -0.15, 0), torso = v(20, -12, 2)}])
	keys.append([1.12, {hip = v(0, -0.16, 0), pelvis = v(14, 0, 0), torso = v(26, 0, 0), head = v(18, 0, 0), armA = v(30, 30, 70), armB = v(30, 30, 70), mix = v(0.2, 1, 1)}])
	keys.append([1.42, {hip = v(0, -0.02, 0.05), pelvis = v(-10, 0, 0), torso = v(-20, 0, 0), head = v(-36, 0, 0), armA = v(-30, 54, 40), armB = v(-30, 54, 40), handA = v(0, 34, 0), handB = v(0, 34, 0)}])
	keys.append([1.85, {hip = v(0, -0.01, 0.06), torso = v(-24, 0, 5), head = v(-42, 0, 8)}])
	keys.append([2.3, {hip = v(0, -0.02, 0.06), pelvis = v(-10, 0, 0), torso = v(-22, 0, -5), head = v(-40, 0, -8), armA = v(-34, 58, 40), armB = v(-34, 58, 40), mix = v(0.2, 1, 1)}])
	return MotionClip.make(keys, {loops = true, length = 2.7, attack = 15.0, settle = 14.0, soft = true, wag = 0.7, faces = [[0.0, "roar"], [1.0, "effort"], [1.3, "howl"], [2.4, "joy"]]})


## Skips from foot to foot with its arms out, does a twirl on tiptoe, and hides its face because everyone saw.
static func _win_lop() -> MotionClip:
	var keys := [[0.0, {mix = v(0.5, 1, 1), stepA = v(0.0, 0, 4), stepB = v(0.0, 0, 4), handA = v(0, -24, 0), handB = v(0, -24, 0)}]]
	for i in 4:
		var t := i * 0.28
		var way := 1.0 if i % 2 == 0 else -1.0
		var on := v(0.5, 1, 0) if i % 2 == 0 else v(0.5, 0, 1)
		var up := "legB" if i % 2 == 0 else "legA"
		var foot := "footB" if i % 2 == 0 else "footA"
		keys.append([t + 0.02, {"hip": v(0.05 * way, -0.09, 0), "mix": on, up: v(-34, 16, 0.66), foot: v(60, 0, 0)}])
		keys.append([t + 0.13, {"hip": v(0.06 * way, 0.0, 0), "pelvis": v(4, 0, 9 * way), "torso": v(-6, 0, -16 * way), "head": v(-6, 0, 20 * way), "armA": v(80 + 30 * way, 78, 14), "armB": v(80 - 30 * way, 78, 14), up: v(-46, 20, 0.62)}])
		keys.append([t + 0.24, {"mix": on, up: v(0, 6, 0.94)}])
		keys.append([t + 0.255, {"mix": v(0.5, 1, 1), foot: v(0, 0, 0)}])
	keys.append([1.22, {hip = v(0, -0.12, 0), pelvis = v(6, -30, 0), torso = v(8, -24, 0), head = v(0, -10, 0), armA = v(40, 40, 60), armB = v(40, 40, 60)}])
	keys.append([1.32, {mix = v(0.3, 1, 1), hip = v(0, 0.0, 0)}])
	keys.append([1.33, {mix = v(0.2, 0, 0), legA = v(-2, 3, 1.0), legB = v(-2, 3, 1.0), footA = v(66, 0, 0), footB = v(66, 0, 0)}])
	keys.append([1.52, {hip = v(0, 0.12, 0), pelvis = v(0, 170, 0), torso = v(-6, 10, 0), head = v(-10, 0, 0), armA = v(170, 26, 40), armB = v(170, 26, 40), legB = v(56, 20, 0.62)}])
	keys.append([1.72, {hip = v(0, 0.0, 0), pelvis = v(0, 350, 0), mix = v(0.3, 0, 0), legA = v(4, 5, 0.97), legB = v(6, 5, 0.97), footA = v(0, 0, 0), footB = v(0, 0, 0)}])
	keys.append([1.73, {mix = v(0.5, 1, 1)}])
	keys.append([1.85, {hip = v(0, -0.11, 0), pelvis = v(8, 362, 0), torso = v(12, 0, 0), head = v(12, 0, 6), armA = v(98, 2, 112), armB = v(98, 2, 112), handA = v(20, 30, 0), handB = v(20, 30, 0), stepA = v(-0.03, 0, -14), stepB = v(-0.03, 0, -14)}])
	keys.append([2.2, {hip = v(0.03, -0.08, 0), pelvis = v(6, 366, 3), torso = v(12, 8, -4), head = v(16, 8, 12), armA = v(100, 2, 114), armB = v(100, 2, 114)}])
	keys.append([2.55, {hip = v(-0.03, -0.08, 0), pelvis = v(6, 354, -3), torso = v(12, -8, 4), head = v(14, -8, -8), armA = v(100, 2, 114), armB = v(100, 2, 114), mix = v(0.5, 1, 1)}])
	return MotionClip.make(keys, {attack = 15.0, settle = 14.0, soft = true, again = &"victory_lop", same_side = false, faces = [[0.0, "happy"], [1.3, "joy"], [1.78, "bliss"]]})


## Two little hops and one enormous one, ears flying.
static func _win_bun() -> MotionClip:
	var keys := [[0.0, {mix = v(0.6, 1, 1)}]]
	var at := 0.0
	for height: float in [0.1, 0.1, 0.34]:
		var air := 0.2 if height < 0.2 else 0.42
		keys.append([at + 0.07, {
			hip = v(0, -0.16 - height * 0.12, 0), pelvis = v(14, 0, 0), torso = v(18, 0, 0), head = v(-8, 0, 0), mix = v(0.6, 1, 1),
			armA = v(60, 16, 110), armB = v(60, 16, 110), handA = v(20, 40, 0), handB = v(20, 40, 0),
		}])
		keys.append([at + 0.14, {mix = v(0.6, 1, 1), hip = v(0, 0.0, 0)}])
		keys.append([at + 0.15, {mix = v(0.6, 0, 0), legA = v(-6, 6, 1.0), legB = v(-6, 6, 1.0), footA = v(60, 0, 0), footB = v(60, 0, 0)}])
		if height > 0.2:
			keys.append([at + 0.15 + air * 0.5, {
				hip = v(0, height, 0), pelvis = v(6, 0, 0), torso = v(-18, 0, 0), head = v(-12, 0, 0),
				armA = v(168, 48, 6), armB = v(168, 48, 6), handA = v(0, 0, 0), handB = v(0, 0, 0),
				legA = v(-62, 20, 0.74), legB = v(-62, 20, 0.74), footA = v(50, 0, 0), footB = v(50, 0, 0),
			}])
		else:
			keys.append([at + 0.15 + air * 0.5, {
				hip = v(0, height, 0), pelvis = v(8, 0, 0), torso = v(4, 0, 0),
				legA = v(24, 6, 0.8), legB = v(24, 6, 0.8), footA = v(40, 0, 0), footB = v(40, 0, 0),
				armA = v(74, 18, 96), armB = v(74, 18, 96),
			}])
		keys.append([at + 0.15 + air - 0.01, {hip = v(0, 0.0, 0), legA = v(6, 5, 0.97), legB = v(6, 5, 0.97), footA = v(0, 0, 0), footB = v(0, 0, 0), mix = v(0.6, 0, 0)}])
		keys.append([at + 0.15 + air, {mix = v(0.6, 1, 1)}])
		at += 0.15 + air
	return MotionClip.make(keys, {loops = true, length = at, attack = 16.0, settle = 14.0, soft = true})


## Claps high left, claps low right, sneaky knees.
static func _win_coon() -> MotionClip:
	return _both_ways([
		[0.0, {
			hip = v(0.05, -0.12, 0), pelvis = v(8, 14, 6), torso = v(6, 24, -12), head = v(0, 0, 10), mix = v(0.6, 1, 1),
			armA = v(88, 46, 40), armB = v(88, 30, 40), handA = v(20, -10, 0), handB = v(20, -10, 0),
			stepA = v(0.06, 0, 20), stepB = v(0.06, 0, 20),
		}],
		[0.12, {armA = v(92, 4, 36), armB = v(92, -14, 36), handA = v(30, 10, 0), handB = v(30, 10, 0), hip = v(0.06, -0.06, 0)}],
		[0.25, {armA = v(88, 46, 40), armB = v(88, 30, 40), hip = v(0.05, -0.12, 0)}],
		[0.37, {armA = v(92, 4, 36), armB = v(92, -14, 36), hip = v(0.03, -0.05, 0)}],
	], 0.5)


## A leaping spin into a held bow: all flourish.
static func _win_fox() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.4, 1, 1), stepA = v(0.0, 0.04, 14), stepB = v(0.0, -0.04, 14)}],
		[0.16, {
			hip = v(0, -0.17, 0), pelvis = v(10, -34, 0), torso = v(12, -34, 0), head = v(0, 20, 0),
			armA = v(60, 20, 60), armB = v(30, 70, 20), handA = v(20, 0, 0), handB = v(0, 0, 0), mix = v(0.4, 1, 1),
			legA = v(0, 6, 0.8), legB = v(0, 6, 0.8), footA = v(30, 0, 0), footB = v(30, 0, 0),
		}],
		[0.22, {mix = v(0.1, 1, 1), hip = v(0, -0.02, 0)}],
		[0.23, {mix = v(0.1, 0, 0), legA = v(-6, 4, 1.0), legB = v(0, 4, 0.98), footA = v(60, 0, 0), footB = v(60, 0, 0)}],
		[0.4, {
			hip = v(0, 0.26, 0), pelvis = v(0, 150, 0), torso = v(-4, 12, 0), head = v(-6, 10, 0),
			armA = v(150, 22, 30), armB = v(150, 22, 30), legA = v(-10, 3, 0.94), legB = v(40, 3, 0.6),
		}],
		[0.58, {
			hip = v(0, 0.0, 0), pelvis = v(0, 340, 0), torso = v(0, 0, 0), head = v(0, 0, 0), mix = v(0.2, 0, 0),
			legA = v(4, 5, 0.97), legB = v(10, 5, 0.96), footA = v(20, 0, 0), footB = v(20, 0, 0),
		}],
		[0.59, {mix = v(0.4, 1, 1)}],
		[0.7, {
			hip = v(0.03, -0.17, -0.05), pelvis = v(20, 366, 5), torso = v(26, 6, -10), head = v(-20, 0, 12),
			armA = v(60, 80, 10), armB = v(66, 10, 86), handA = v(0, -10, 0), handB = v(50, 0, 0),
			stepA = v(0.0, 0.16, 18), stepB = v(0.0, -0.12, 22),
		}],
		[1.35, {
			hip = v(0.03, -0.15, -0.05), pelvis = v(18, 366, 5), torso = v(22, 8, -12), head = v(-24, 0, 16),
			armA = v(66, 86, 6), armB = v(66, 10, 92),
		}],
		[1.6, {
			hip = v(0, -0.05, 0), pelvis = v(4, 360, 0), torso = v(2, 0, 0), head = v(-6, 0, 0), mix = v(0.5, 1, 1),
			armA = v(30, 34, 40), armB = v(30, 34, 40), handA = v(10, 0, 0), handB = v(10, 0, 0),
		}],
	], {attack = 16.0, settle = 14.0, soft = true, again = &"victory_fox", same_side = false, faces = [[0.0, "focused"], [0.35, "joy"], [0.7, "smug"], [1.0, "wink"], [1.3, "smug"]]})


## Slow, heavy and very pleased: belly out, big side-to-side sways, arms drawing circles.
static func _win_panda() -> MotionClip:
	return _both_ways([
		[0.0, {
			hip = v(0.09, -0.12, 0.05), pelvis = v(-12, -12, 13), torso = v(-6, 10, -24), head = v(-8, 0, 20), mix = v(0.4, 1, 1),
			armA = v(76, 54, 50), armB = v(168, 56, 24), handA = v(0, 0, 0), handB = v(0, -10, 0),
			stepA = v(0.08, 0, 24), stepB = v(0.08, 0, 24),
		}],
		[0.25, {hip = v(0.1, -0.09, 0.06), torso = v(-10, 12, -28), armA = v(60, 60, 60), armB = v(176, 46, 14)}],
		[0.5, {hip = v(0.0, -0.05, 0.03), armA = v(120, 70, 40), armB = v(120, 72, 40), head = v(-14, 0, 0)}],
	], 0.75)


## The chicken dance, taken completely seriously: beaks, wings, tail, and four claps.
static func _win_duck() -> MotionClip:
	# Head and hip have their first key below: two keys of one control at the same moment are a division by zero.
	var keys := [[0.0, {pelvis = v(16, 0, 0), torso = v(-4, 0, 0), mix = v(0.4, 1, 1), stepA = v(0.05, 0, 26), stepB = v(0.05, 0, 26)}]]
	# Paws talk like beaks in front of the face.
	for i in 4:
		var t := i * 0.16
		keys.append([t, {armA = v(96, 14, 96), armB = v(96, 14, 96), handA = v(0, -40, 0), handB = v(0, -40, 0), head = v(-10, 0, 7 if i % 2 == 0 else -7), hip = v(0, -0.09, -0.02)}])
		keys.append([t + 0.08, {handA = v(0, 44, 0), handB = v(0, 44, 0), hip = v(0, -0.04, -0.02)}])
	# Wings.
	for i in 4:
		var t := 0.68 + i * 0.16
		keys.append([t, {armA = v(6, 98, 124), armB = v(6, 98, 124), handA = v(72, 20, 0), handB = v(72, 20, 0), hip = v(0, -0.03, -0.02), head = v(-14, 0, 0)}])
		keys.append([t + 0.08, {armA = v(-4, 30, 112), armB = v(-4, 30, 112), hip = v(0, -0.12, -0.02), head = v(14, 0, 0)}])
	# Down goes the tail, side to side.
	for i in 5:
		var way := 1.0 if i % 2 == 0 else -1.0
		keys.append([1.34 + i * 0.13, {hip = v(0.06 * way, -0.1 - 0.018 * i, -0.06), pelvis = v(26, 14 * way, 12 * way), torso = v(4, -10 * way, -14 * way), head = v(-20, 0, 8 * way), armA = v(-30, 34, 20), armB = v(-30, 34, 20), handA = v(0, -30, 0), handB = v(0, -30, 0)}])
	# Clap clap clap clap.
	for i in 4:
		var t := 2.04 + i * 0.16
		keys.append([t, {armA = v(104, 44, 50), armB = v(104, 44, 50), handA = v(20, -10, 0), handB = v(20, -10, 0), hip = v(0, -0.02, 0), pelvis = v(4, 0, 0), torso = v(-10, 0, 0), head = v(-12, 0, 0)}])
		keys.append([t + 0.08, {armA = v(108, -2, 42), armB = v(108, -2, 42), hip = v(0, -0.08, 0)}])
	return MotionClip.make(keys, {loops = true, length = 2.72, attack = 15.0, settle = 14.0, soft = true, wag = 0.7, faces = [[0.0, "focused"], [0.66, "joy"], [1.3, "bliss"], [2.0, "laugh"]]})


## Too cool to jump: hip pops, a slow paw through the hair, a point at the crowd.
static func _win_cat() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0.08, -0.05, 0), pelvis = v(0, -12, 13), torso = v(-6, 16, -15), head = v(-8, -14, 10), mix = v(0.4, 1, 1),
			armA = v(16, 46, 104), armB = v(10, 20, 24), handA = v(-20, 30, 0), handB = v(0, 10, 0),
			stepA = v(0.0, -0.04, 20), stepB = v(0.05, 0.1, 24),
		}],
		[0.25, {hip = v(0.095, -0.075, 0)}],
		[0.5, {hip = v(0.08, -0.05, 0), torso = v(-8, 18, -17), armB = v(150, 24, 104), head = v(-14, -14, 14), handB = v(0, 20, 0)}],
		[0.75, {hip = v(0.095, -0.075, 0)}],
		[1.0, {hip = v(0.08, -0.05, 0), armB = v(172, 34, 86), torso = v(-10, 18, -17), head = v(-20, 6, 6)}],
		[1.18, {hip = v(-0.02, -0.13, 0.0), armB = v(80, 30, 100), pelvis = v(4, 14, 0), torso = v(6, 20, 4)}],
		[1.32, {
			hip = v(-0.08, -0.06, 0.04), pelvis = v(0, 22, -12), torso = v(-6, 24, 12), head = v(-4, -40, -10),
			armB = v(96, 60, 0), handB = v(0, 0, 0), armA = v(16, 46, 104),
		}],
		[1.75, {hip = v(-0.085, -0.075, 0.04), armB = v(100, 62, 4), torso = v(-8, 25, 14), head = v(-6, -40, -14)}],
	], {loops = true, length = 2.0, attack = 13.0, settle = 14.0, soft = true, faces = [[0.0, "smug"], [1.3, "wink"], [1.7, "smug"]]})


## Boneless: a wave rolls from one paw across the shoulders and out of the other.
static func _win_axolotl() -> MotionClip:
	return _both_ways([
		[0.0, {
			hip = v(0.05, -0.08, 0), pelvis = v(0, 0, 8), torso = v(-2, 0, -12), head = v(-4, 0, 14), mix = v(0.4, 1, 1),
			armA = v(162, 58, 6), handA = v(0, 40, 0), stepA = v(0.05, 0, 14), stepB = v(0.05, 0, 14),
		}],
		[0.14, {armA = v(110, 82, 46), handA = v(0, -40, 0), hip = v(0.055, -0.05, 0)}],
		[0.28, {armA = v(44, 66, 60), torso = v(-4, 0, 4), handA = v(0, -20, 0), hip = v(0.03, -0.1, 0)}],
		[0.42, {head = v(-6, 0, -4)}],
		[0.5, {armA = v(30, 44, 16), handA = v(0, 40, 0), hip = v(-0.02, -0.05, 0)}],
	], 0.6)


## Squats and drums on its own tummy, then throws both paws up on the fourth beat.
static func _win_otter() -> MotionClip:
	var keys := [[0.0, {
		pelvis = v(-6, 0, 0), torso = v(-8, 0, 0), mix = v(0.4, 1, 1), handA = v(66, 14, 0), handB = v(66, 14, 0),
		stepA = v(0.06, 0, 24), stepB = v(0.06, 0, 24), head = v(-6, 0, 0), hip = v(0, -0.1, 0.03),
	}]]
	for i in 6:
		var t := i * 0.125
		keys.append([t, {
			armA = v(48, 30, 92) if i % 2 == 0 else v(40, 10, 104), armB = v(40, 10, 104) if i % 2 == 0 else v(48, 30, 92),
		}])
		keys.append([t + 0.06, {hip = v(0.02 if i % 2 == 0 else -0.02, -0.1 - 0.03 * (i % 2), 0.03), torso = v(-8, 0, 5 if i % 2 == 0 else -5)}])
	keys.append([0.8, {hip = v(0, -0.19, 0), torso = v(12, 0, 0), armA = v(30, 30, 90), armB = v(30, 30, 90), head = v(10, 0, 0), pelvis = v(8, 0, 0)}])
	keys.append([0.95, {
		hip = v(0, 0.0, 0.02), torso = v(-20, 0, 0), pelvis = v(-6, 0, 0), head = v(-20, 0, 0),
		armA = v(166, 50, 0), armB = v(166, 50, 0), handA = v(0, 0, 0), handB = v(0, 0, 0),
	}])
	keys.append([1.12, {hip = v(0, -0.02, 0.02), armA = v(160, 56, 10), armB = v(160, 56, 10), torso = v(-18, 0, 0)}])
	return MotionClip.make(keys, {loops = true, length = 1.25, attack = 14.0, settle = 14.0, soft = true, faces = [[0.0, "joy"], [0.8, "laugh"]]})


## Two great stomps, a strongman flex and a roar at the sky.
static func _win_dragon() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0.07, -0.07, 0), pelvis = v(2, 0, 12), torso = v(2, 0, -14), head = v(4, 0, 6), mix = v(0.5, 1, 0),
			armA = v(40, 60, 84), armB = v(40, 60, 84), handA = v(-20, 20, 0), handB = v(-20, 20, 0),
			legA = v(50, 26, 0.6), legB = v(50, 26, 0.6), footA = v(0, 10, 0), footB = v(0, 10, 0), stepA = v(0.08, 0, 26), stepB = v(0.08, 0, 26),
		}],
		[0.16, {mix = v(0.5, 1, 0), legB = v(10, 16, 0.96)}],
		[0.18, {mix = v(0.5, 1, 1)}],
		[0.24, {hip = v(-0.02, -0.16, 0), pelvis = v(8, 0, 0), torso = v(18, 0, 0), head = v(8, 0, 0), armA = v(30, 50, 60), armB = v(30, 50, 60)}],
		[0.42, {mix = v(0.5, 1, 1)}],
		[0.43, {mix = v(0.5, 0, 1)}],
		[0.5, {hip = v(-0.07, -0.07, 0), pelvis = v(2, 0, -12), torso = v(2, 0, 14), head = v(4, 0, -6), legA = v(50, 26, 0.6), armA = v(40, 60, 84), armB = v(40, 60, 84)}],
		[0.66, {mix = v(0.5, 0, 1), legA = v(10, 16, 0.96)}],
		[0.68, {mix = v(0.5, 1, 1)}],
		[0.76, {hip = v(0, -0.18, 0), pelvis = v(12, 0, 0), torso = v(26, 0, 0), head = v(14, 0, 0), armA = v(20, 40, 50), armB = v(20, 40, 50)}],
		[1.0, {
			hip = v(0, -0.04, 0.05), pelvis = v(-10, 0, 0), torso = v(-20, 0, 0), head = v(-28, 0, 0),
			armA = v(96, 86, 104), armB = v(96, 86, 104), handA = v(0, 40, 0), handB = v(0, 40, 0),
		}],
		[1.5, {hip = v(0, -0.05, 0.05), torso = v(-24, 0, 0), head = v(-34, 0, 0), armA = v(100, 88, 118), armB = v(100, 88, 118)}],
		[1.6, {mix = v(0.5, 1, 1)}],
		[1.62, {mix = v(0.5, 1, 0)}],
	], {loops = true, length = 1.75, attack = 14.0, settle = 14.0, soft = true, cues = [[1.06, "puff"], [1.2, "puff"]], faces = [[0.0, "effort"], [0.92, "roar"]]})


static func _fidget(keys: Array, seconds: float, face: StringName) -> MotionClip:
	keys.append([seconds, {
		hip = v(0, -0.03, 0), pelvis = v(1, 0, 0), torso = v(1, 0, 0), head = v(1, 0, 0), mix = v(0.7, 1, 1),
		armA = v(7, 21, 28), armB = v(7, 21, 28), handA = v(12, 10, 0), handB = v(12, 10, 0),
	}])
	return MotionClip.make(keys, {attack = 10.0, settle = 9.0, soft = true, faces = [[0.0, face], [seconds - 0.3, &"calm"]]})


## Head cocked one way, a sniff, then cocked right over the other.
static func _bored_pup() -> MotionClip:
	return _fidget([
		[0.2, {hip = v(0.03, -0.04, 0.02), torso = v(8, 4, -6), head = v(4, 6, 26), pelvis = v(4, 0, 4), armA = v(10, 20, 30), armB = v(10, 20, 30)}],
		[0.7, {head = v(4, 6, 28)}],
		[0.82, {head = v(-4, 0, 6)}], [0.9, {head = v(4, 0, 4)}], [0.98, {head = v(-5, 0, 0)}], [1.06, {head = v(4, 0, 0)}],
		[1.3, {hip = v(-0.03, -0.04, 0.02), torso = v(8, -4, 6), head = v(6, -6, -28), pelvis = v(4, 0, -4)}],
		[1.8, {head = v(6, -6, -28), torso = v(8, -4, 6)}],
	], 2.15, &"curious")


## Tucks its paws up and bounces twice.
static func _bored_bun() -> MotionClip:
	return _fidget([
		[0.2, {hip = v(0, -0.1, 0), pelvis = v(6, 0, 0), torso = v(8, 0, 0), head = v(-4, 0, 0), armA = v(58, 12, 112), armB = v(58, 12, 112), handA = v(24, 46, 0), handB = v(24, 46, 0)}],
		[0.34, {hip = v(0, 0.012, 0), torso = v(-2, 0, 0), head = v(-6, 0, 0)}],
		[0.48, {hip = v(0, -0.1, 0), torso = v(8, 0, 0), head = v(4, 0, 0)}],
		[0.62, {hip = v(0, 0.012, 0), torso = v(-2, 0, 0), head = v(-6, 0, 0)}],
		[0.78, {hip = v(0, -0.08, 0), torso = v(8, 0, 0), head = v(4, 0, 0)}],
		[1.0, {hip = v(0, -0.04, 0), torso = v(4, 0, 0), head = v(-2, 22, 8), armA = v(58, 12, 112), armB = v(58, 12, 112)}],
		[1.4, {head = v(-2, -22, -8)}],
		[1.7, {head = v(-2, -22, -8), armA = v(54, 14, 104), armB = v(54, 14, 104)}],
	], 2.0, &"joy")


## Rubs its paws together over some private plan.
static func _bored_coon() -> MotionClip:
	var keys := [
		[0.2, {hip = v(0, -0.07, -0.02), pelvis = v(6, 0, 0), torso = v(20, 0, 0), head = v(-4, 0, 6), handA = v(56, 0, 0), handB = v(56, 0, 0)}],
		[1.0, {head = v(-2, 24, 10)}], [1.3, {head = v(-2, 26, 10)}],
		[1.6, {head = v(-4, -22, -8), torso = v(20, 0, 0), hip = v(0, -0.07, -0.02)}],
	]
	for i in 8:
		var a := 12.0 if i % 2 == 0 else -12.0
		keys.append([0.25 + i * 0.17, {armA = v(66 + a, 12, 74), armB = v(66 - a, 12, 74)}])
	return _fidget(keys, 2.1, &"smug")


## A paw to the chin, one hip out, thinking about it.
static func _bored_fox() -> MotionClip:
	return _fidget([
		[0.3, {hip = v(-0.06, -0.04, 0), pelvis = v(0, 8, -10), torso = v(0, 8, 12), head = v(2, 16, 14), armA = v(84, 6, 122), armB = v(40, 4, 104), handA = v(26, 20, 0), handB = v(74, 10, 0)}],
		[1.0, {head = v(-10, 22, 16)}],
		[1.3, {head = v(-10, -20, 8)}],
		[1.75, {head = v(-8, -22, 8), hip = v(-0.06, -0.045, 0), torso = v(0, 8, 12), armA = v(86, 6, 118), armB = v(40, 4, 104)}],
	], 2.2, &"wary")


## The whole-body yawn: up on the toes, arms wide, and a slump after.
static func _bored_panda() -> MotionClip:
	return _fidget([
		[0.25, {hip = v(0, -0.07, 0), torso = v(14, 0, 0), head = v(10, 0, 0), armA = v(40, 24, 80), armB = v(40, 24, 80)}],
		[0.8, {hip = v(0, 0.0, 0.02), pelvis = v(-6, 0, 0), torso = v(-22, 0, 4), head = v(-24, 0, -6), armA = v(150, 62, 40), armB = v(166, 52, 64), handA = v(0, -20, 0), handB = v(0, 30, 0)}],
		[1.25, {hip = v(0, 0.004, 0.02), torso = v(-26, 0, -6), head = v(-28, 0, 8), armA = v(166, 56, 14), armB = v(160, 60, 30)}],
		[1.65, {hip = v(0, -0.09, 0), pelvis = v(4, 0, 0), torso = v(22, 0, 0), head = v(20, 0, 6), armA = v(6, 14, 10), armB = v(6, 14, 10)}],
		[1.95, {hip = v(0, -0.07, 0), torso = v(16, 0, 0), head = v(16, 0, 4)}],
	], 2.4, &"yawn")


## Ruffles its wings and sits them back just so.
static func _bored_duck() -> MotionClip:
	var keys := [
		[0.18, {hip = v(0, -0.07, 0), torso = v(10, 0, 0), head = v(-10, 0, 0), pelvis = v(10, 0, 0)}],
		[1.0, {hip = v(0, -0.03, 0), torso = v(-6, 0, 0), pelvis = v(4, 0, 0), head = v(-14, 0, 0), armA = v(-10, 16, 14), armB = v(-10, 16, 14)}],
		[1.25, {head = v(6, 40, 16)}], [1.6, {head = v(8, 44, 18), torso = v(0, 0, 0)}],
	]
	for i in 8:
		keys.append([0.2 + i * 0.085, {armA = v(20, 84 if i % 2 == 0 else 44, 70), armB = v(20, 84 if i % 2 == 0 else 44, 70)}])
	return _fidget(keys, 2.0, &"focused")


## Washes its face with one paw.
static func _bored_cat() -> MotionClip:
	var keys := [[0.2, {hip = v(-0.04, -0.05, 0), pelvis = v(2, 0, -5), torso = v(6, 0, 6), armB = v(6, 18, 24), handA = v(34, 40, 0)}]]
	for i in 5:
		keys.append([0.35 + i * 0.3, {armA = v(116, 16, 104), head = v(-8, 12, 18)}])
		keys.append([0.5 + i * 0.3, {armA = v(90, 12, 108), head = v(14, 4, 24)}])
	keys.append([1.75, {hip = v(-0.04, -0.05, 0), torso = v(6, 0, 6)}])
	return _fidget(keys, 2.3, &"bliss")


## Drifts as if still underwater.
static func _bored_axolotl() -> MotionClip:
	return _fidget([
		[0.45, {hip = v(0.05, -0.03, 0), pelvis = v(0, 0, 8), torso = v(-2, 0, -14), head = v(-4, 0, 16), armA = v(60, 78, 30), armB = v(90, 70, 24), handA = v(0, -30, 0), handB = v(0, 30, 0)}],
		[1.0, {hip = v(-0.05, -0.02, 0), pelvis = v(0, 0, -8), torso = v(-2, 0, 14), head = v(-4, 0, -16), armA = v(100, 72, 24), armB = v(56, 78, 30), handA = v(0, 30, 0), handB = v(0, -30, 0)}],
		[1.55, {hip = v(0.04, -0.03, 0), pelvis = v(0, 0, 6), torso = v(-2, 0, -10), head = v(-4, 0, 12), armA = v(60, 76, 30), armB = v(80, 66, 24), handA = v(0, -30, 0), handB = v(0, 30, 0)}],
	], 2.3, &"bliss")


## Pats its tummy and looks down at it fondly.
static func _bored_otter() -> MotionClip:
	var keys := [
		[0.22, {hip = v(0, -0.05, 0.03), pelvis = v(-6, 0, 0), torso = v(-6, 0, 0), head = v(24, 0, 6), handA = v(66, 14, 0), handB = v(66, 14, 0)}],
		[1.5, {hip = v(0, -0.05, 0.03), torso = v(-6, 0, 0), head = v(22, 0, -6)}],
	]
	for i in 8:
		keys.append([0.25 + i * 0.16, {armA = v(46, 28 if i % 2 == 0 else 8, 98), armB = v(46, 8 if i % 2 == 0 else 28, 98)}])
	return _fidget(keys, 1.9, &"joy")


## Rolls its shoulders, puffs up and admires one arm.
static func _bored_dragon() -> MotionClip:
	return _fidget([
		[0.25, {hip = v(0, -0.07, 0), torso = v(14, 0, 0), head = v(8, 0, 0), armA = v(20, 30, 40), armB = v(20, 30, 40)}],
		[0.6, {hip = v(0, -0.02, 0.03), pelvis = v(-6, 0, 0), torso = v(-16, 0, 0), head = v(-10, 0, 0), armA = v(-20, 44, 40), armB = v(-20, 44, 40)}],
		[1.0, {torso = v(-10, 10, 4), head = v(4, 44, -6), armA = v(92, 84, 112), armB = v(10, 34, 40), handA = v(0, 40, 0)}],
		[1.25, {armA = v(94, 86, 96)}], [1.45, {armA = v(94, 86, 120)}],
		[1.7, {armA = v(92, 84, 112), torso = v(-10, 10, 4), head = v(4, 44, -6), hip = v(0, -0.02, 0.03)}],
	], 2.2, &"smug")
