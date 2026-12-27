class_name MotionMovesIdle
## What an animal gets up to when it is left alone for a while: one long turn of its own for each of the twelve.
## All soft, so the first touch of a button ends them. A is the animal's left.

const REST := {
	hip = Vector3(0, -0.03, 0), pelvis = Vector3(1, 0, 0), torso = Vector3(1, 0, 0), head = Vector3(1, 0, 0), mix = Vector3(0.7, 1, 1),
	armA = Vector3(7, 21, 28), armB = Vector3(7, 21, 28), handA = Vector3(12, 10, 0), handB = Vector3(12, 10, 0),
}


static func build() -> Dictionary:
	return {
		antic_pup = _pup(), antic_bun = _bun(), antic_coon = _coon(), antic_fox = _fox(), antic_panda = _panda(), panda_sits = _panda_sits(),
		antic_duck = _duck(), antic_husky = _husky(), antic_lop = _lop(), antic_cat = _cat(), antic_axolotl = _axolotl(),
		antic_otter = _otter(), otter_sits = _otter_sits(), antic_dragon = _dragon(),
		fidget_husky = _husky_huff(), fidget_lop = _lop_scuff(),
	}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func _antic(keys: Array, seconds: float, options := {}) -> MotionClip:
	keys.append([seconds, REST])
	var all := {attack = 9.0, settle = 9.0, soft = true}
	all.merge(options, true)
	return MotionClip.make(keys, all)


## Both feet off the ground from `at` for `air` seconds. The crouch before and after is the caller's.
static func hop(keys: Array, at: float, air: float, height: float, legs := v(-6, 6, 0.96), steady := 0.6) -> void:
	keys.append([at - 0.012, {mix = v(steady, 1, 1), hip = v(0, 0.0, 0)}])
	keys.append([at, {mix = v(steady, 0, 0), legA = v(-6, 6, 1.0), legB = v(-6, 6, 1.0), footA = v(58, 0, 0), footB = v(58, 0, 0)}])
	keys.append([at + air * 0.5, {hip = v(0, height, 0), legA = legs, legB = legs, footA = v(44, 0, 0), footB = v(44, 0, 0)}])
	keys.append([at + air - 0.012, {hip = v(0, 0.0, 0), mix = v(steady, 0, 0), legA = v(6, 5, 0.97), legB = v(6, 5, 0.97), footA = v(0, 0, 0), footB = v(0, 0, 0)}])
	keys.append([at + air, {mix = v(steady, 1, 1)}])


## Nose to the ground, a trail to follow, and then the play bow: bottom up, tail going like mad.
static func _pup() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.4, 1, 1), stepA = v(0.03, 0.02, 14), stepB = v(0.03, 0.02, 14)}],
		[0.45, {hip = v(0.03, -0.13, -0.09), pelvis = v(44, 0, 4), torso = v(30, 10, 0), head = v(10, 16, 6), mix = v(0.2, 1, 1), armA = v(-16, 34, 26), armB = v(-16, 34, 26)}],
		[1.2, {hip = v(-0.03, -0.14, -0.08), pelvis = v(46, 0, -4), torso = v(32, -14, 0), head = v(8, -20, -8)}],
		[1.9, {hip = v(0.02, -0.13, -0.09), pelvis = v(42, 0, 0), torso = v(28, 0, 0), head = v(-6, 0, 0), armA = v(-10, 34, 26), armB = v(-10, 34, 26), mix = v(0.3, 1, 1)}],
		[2.15, {head = v(-16, 6, 20), torso = v(22, 0, 0)}],
		[2.5, {head = v(-16, 6, 22)}],
		[2.75, {hip = v(0, -0.12, -0.14), pelvis = v(62, 0, 0), torso = v(16, 0, 0), head = v(-10, 0, 0), armA = v(98, 30, 6), armB = v(98, 30, 6), handA = v(0, -30, 0), handB = v(0, -30, 0)}],
		[3.45, {hip = v(0, -0.12, -0.14), pelvis = v(62, 0, 0), torso = v(16, 0, 0), head = v(-12, 0, 0), armA = v(98, 30, 6), armB = v(98, 30, 6)}],
	]
	for i in 6:
		keys.append([0.62 + i * 0.11, {head = v(4 if i % 2 == 0 else 13, 12 - i * 5, 4)}])
	for i in 5:
		keys.append([2.8 + i * 0.13, {hip = v(0.035 if i % 2 == 0 else -0.035, -0.12, -0.14)}])
	return _antic(keys, 3.9, {wag = 0.85, faces = [[0.0, "curious"], [2.0, "curious"], [2.65, "happy"]]})


## Hops on the spot, higher each time, then pulls both ears down to wash them.
static func _bun() -> MotionClip:
	var tucked := {armA = v(58, 12, 112), armB = v(58, 12, 112), handA = v(24, 46, 0), handB = v(24, 46, 0)}
	var keys := [[0.0, {mix = v(0.6, 1, 1)}], [0.25, tucked]]
	var at := 0.3
	for height: float in [0.09, 0.13, 0.2]:
		keys.append([at, {hip = v(0, -0.12, 0), pelvis = v(8, 0, 0), torso = v(12, 0, 0), head = v(-6, 0, 0)}])
		var air := 0.2 + height
		hop(keys, at + 0.12, air, height, v(22, 8, 0.72))
		keys.append([at + 0.12 + air * 0.5, {torso = v(-4, 0, 0), head = v(-10, 0, 0)}])
		at += 0.2 + air
	keys.append([at, {hip = v(0, -0.11, 0), torso = v(12, 0, 0), head = v(6, 0, 0)}])
	at += 0.35
	keys.append([at, {hip = v(0.03, -0.05, 0), pelvis = v(2, 0, 4), torso = v(8, 0, -6), head = v(14, 8, 22), armA = v(142, 26, 88), armB = v(130, 4, 96), handA = v(20, 30, 0), handB = v(20, 30, 0)}])
	for i in 3:
		keys.append([at + 0.18 + i * 0.36, {armA = v(100, 20, 98), armB = v(92, 6, 104), head = v(24, 10, 26)}])
		keys.append([at + 0.36 + i * 0.36, {armA = v(142, 26, 88), armB = v(130, 4, 96), head = v(14, 8, 22)}])
	at += 1.5
	keys.append([at, {hip = v(0, -0.04, 0), torso = v(2, 0, 0), head = v(-4, 0, -8), armA = v(58, 12, 112), armB = v(58, 12, 112)}])
	return _antic(keys, at + 0.5, {perk = 0.8, faces = [[0.0, "joy"], [at - 1.45, "bliss"], [at - 0.1, "calm"]]})


## Checks over both shoulders that nobody is watching, counts what it has, and snickers.
static func _coon() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.7, 1, 1)}],
		[0.3, {hip = v(0.04, -0.1, -0.02), pelvis = v(10, 12, 0), torso = v(16, 24, -4), head = v(0, 36, 4), armA = v(56, 0, 100), armB = v(56, 0, 100), handA = v(56, 10, 0), handB = v(56, 10, 0)}],
		[0.75, {torso = v(16, 24, -4), head = v(0, 40, 6), pelvis = v(10, 12, 0)}],
		[0.95, {hip = v(-0.04, -0.1, -0.02), pelvis = v(10, -12, 0), torso = v(16, -24, 4), head = v(0, -36, -4)}],
		[1.4, {torso = v(16, -24, 4), head = v(0, -40, -6), pelvis = v(10, -12, 0)}],
		[1.65, {hip = v(0, -0.17, -0.05), pelvis = v(16, 0, 0), torso = v(30, 0, 0), head = v(12, 0, 8), mix = v(0.4, 1, 1), armA = v(48, 10, 66), armB = v(48, 10, 66), handA = v(60, 10, 0), handB = v(60, 10, 0)}],
		[2.85, {hip = v(0, -0.17, -0.05), torso = v(30, 0, 0), head = v(12, 0, -8), armA = v(48, 10, 66)}],
		[3.1, {hip = v(0, -0.09, -0.02), pelvis = v(4, 0, 0), torso = v(12, 0, 0), head = v(-14, 0, 8), mix = v(0.5, 1, 1), armA = v(98, 8, 110), armB = v(94, 6, 112), handA = v(30, 20, 0), handB = v(30, 20, 0)}],
		[3.95, {hip = v(0, -0.09, -0.02), head = v(-10, 0, 10), pelvis = v(4, 0, 0), armA = v(98, 8, 110), armB = v(94, 6, 112)}],
	]
	for i in 6:
		keys.append([1.8 + i * 0.17, {armB = v(62 if i % 2 == 0 else 40, 8, 58 if i % 2 == 0 else 84)}])
	for i in 7:
		keys.append([3.2 + i * 0.1, {torso = v(8 if i % 2 == 0 else 17, 0, 0)}])
	return _antic(keys, 4.35, {faces = [[0.0, "wary"], [1.6, "curious"], [3.0, "smug"]]})


## Looks back over its shoulder at a very fine tail, gives it a flick, and winks.
static func _fox() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.6, 1, 1), stepA = v(0.0, 0.06, 20), stepB = v(-0.02, -0.03, 6)}],
		[0.4, {hip = v(-0.07, -0.05, 0.02), pelvis = v(4, -34, -10), torso = v(-6, -30, 12), head = v(8, -42, 6), armA = v(18, 40, 96), armB = v(-24, 34, 20), handA = v(-20, 30, 0), handB = v(0, 20, 0)}],
		[1.7, {hip = v(-0.07, -0.05, 0.02), pelvis = v(4, -34, -10), torso = v(-6, -30, 12), head = v(8, -46, 6), armB = v(-24, 34, 20)}],
		[1.95, {hip = v(0.02, -0.09, 0), pelvis = v(4, 10, 4), torso = v(4, 14, -4), head = v(4, 0, 0), armA = v(40, 34, 70), armB = v(40, 34, 70)}],
		[2.25, {hip = v(0.075, -0.04, 0.01), pelvis = v(-2, 14, 11), torso = v(-6, 10, -14), head = v(-6, 4, -8), armA = v(12, 44, 104), armB = v(118, 22, 104), handA = v(-20, 30, 0), handB = v(20, 10, 0)}],
		[2.5, {armB = v(110, 56, 40), handB = v(0, -20, 0), head = v(-8, 6, 14)}],
		[3.1, {hip = v(0.078, -0.045, 0.01), pelvis = v(-2, 14, 11), torso = v(-6, 10, -14), armA = v(12, 44, 104), armB = v(108, 60, 30), head = v(-8, 6, 16)}],
	]
	for i in 6:
		keys.append([0.6 + i * 0.2, {pelvis = v(4, -26 if i % 2 == 0 else -42, -10)}])
	return _antic(keys, 3.6, {wag = 0.9, perk = 0.4, faces = [[0.0, "smug"], [2.4, "wink"], [3.2, "smug"]]})


## Has had enough of standing. Straight down on its bottom, with a bounce.
static func _panda() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.5, 1, 1)}],
		[0.35, {hip = v(0, -0.02, 0.02), torso = v(-14, 0, 0), head = v(-16, 0, 6), armA = v(10, 34, 20), armB = v(10, 34, 20)}],
		[0.7, {hip = v(0, -0.07, 0), pelvis = v(0, 0, 0), torso = v(10, 0, 0), head = v(16, 0, 0), armA = v(4, 26, 10), armB = v(4, 26, 10)}],
		[0.78, {mix = v(0.4, 1, 1)}],
		[0.79, {mix = v(0.4, 0, 0), legA = v(30, 14, 0.9), legB = v(30, 14, 0.9), footA = v(0, 0, 0), footB = v(0, 0, 0)}],
		[1.0, {
			hip = v(0, -0.31, -0.08), pelvis = v(-14, 0, 0), torso = v(18, 0, 0), head = v(14, 0, 0), mix = v(0.3, 0, 0),
			legA = v(84, 30, 0.95), legB = v(84, 30, 0.95), footA = v(-6, 20, 0), footB = v(-6, 20, 0), armA = v(40, 70, 20), armB = v(40, 70, 20),
		}],
		[1.12, {hip = v(0, -0.27, -0.08), torso = v(4, 0, 0), head = v(-6, 0, 0), legA = v(98, 30, 0.9), legB = v(98, 30, 0.9)}],
		[1.3, {
			hip = v(0, -0.31, -0.08), pelvis = v(-14, 0, 0), torso = v(16, 0, 0), head = v(6, 0, 0),
			legA = v(84, 30, 0.95), legB = v(84, 30, 0.95), armA = v(26, 24, 40), armB = v(26, 24, 40),
		}],
	], {attack = 8.0, settle = 12.0, soft = true, again = &"panda_sits", faces = [[0.0, "yawn"], [0.6, "calm"], [0.98, "joy"], [1.25, "bliss"]]})


## Sits: scratches its belly, looks about, wiggles its toes.
static func _panda_sits() -> MotionClip:
	var keys := [
		[0.0, {
			hip = v(0, -0.31, -0.08), pelvis = v(-14, 0, 0), torso = v(16, 0, 0), head = v(6, 0, 0), mix = v(0.3, 0, 0),
			legA = v(84, 30, 0.95), legB = v(84, 30, 0.95), footA = v(-6, 20, 0), footB = v(-6, 20, 0),
			armA = v(26, 24, 40), armB = v(26, 24, 40), handA = v(20, 10, 0), handB = v(20, 10, 0),
		}],
		[0.5, {torso = v(8, 0, -5), head = v(10, 8, 12), pelvis = v(-14, 0, 5), handA = v(66, 14, 0)}],
		[2.1, {torso = v(8, 0, -5), head = v(8, 10, 14), pelvis = v(-14, 0, 5), armA = v(44, 20, 96), handA = v(66, 14, 0)}],
		[2.6, {torso = v(16, 0, 0), head = v(4, 0, 0), pelvis = v(-14, 0, 0), armA = v(26, 26, 40), handA = v(20, 10, 0)}],
		[3.1, {head = v(0, -32, -6), footA = v(-6, 20, 0), footB = v(-6, 20, 0)}],
		[3.8, {head = v(0, -34, -8)}],
		[4.3, {head = v(12, 0, 0), torso = v(18, 0, 0)}],
		[5.3, {head = v(12, 0, 4)}],
	]
	for i in 7:
		keys.append([0.6 + i * 0.2, {armA = v(50 if i % 2 == 0 else 38, 28 if i % 2 == 0 else 12, 92)}])
	for i in 6:
		keys.append([4.3 + i * 0.16, {footA = v(26 if i % 2 == 0 else -12, 20, 0), footB = v(-12 if i % 2 == 0 else 26, 20, 0)}])
	return MotionClip.make(keys, {loops = true, length = 5.8, attack = 12.0, settle = 12.0, soft = true, faces = [[0.0, "bliss"], [2.3, "calm"], [4.2, "joy"]]})


## The whole routine: wings out and flapping up on its toes, tail feathers shaken, then a preen under one wing.
static func _duck() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.5, 1, 1), stepA = v(0.02, 0, 24), stepB = v(0.02, 0, 24)}],
		[0.25, {hip = v(0, -0.12, 0), pelvis = v(16, 0, 0), torso = v(12, 0, 0), head = v(-6, 0, 0), armA = v(-20, 40, 40), armB = v(-20, 40, 40), handA = v(0, -30, 0), handB = v(0, -30, 0)}],
		[0.5, {hip = v(0, 0.0, 0.02), pelvis = v(-4, 0, 0), torso = v(-14, 0, 0), head = v(-14, 0, 0)}],
		[1.25, {hip = v(0, 0.004, 0.02), pelvis = v(-4, 0, 0), torso = v(-16, 0, 0), head = v(-16, 0, 0)}],
		[1.45, {hip = v(0, -0.1, 0), pelvis = v(22, 0, 0), torso = v(4, 0, 0), head = v(-10, 0, 0), armA = v(-26, 24, 14), armB = v(-26, 24, 14)}],
		[2.2, {hip = v(0, -0.09, 0), torso = v(2, 0, 0), head = v(-8, 0, 0), armA = v(-26, 24, 14), armB = v(-26, 24, 14)}],
		[2.5, {hip = v(-0.05, -0.05, 0), pelvis = v(8, 0, -6), torso = v(10, 20, 2), head = v(28, 44, 26), armA = v(30, 78, 70), armB = v(-16, 22, 14)}],
		[3.4, {hip = v(-0.05, -0.05, 0), pelvis = v(8, 0, -6), torso = v(10, 20, 2), armA = v(30, 80, 74), armB = v(-16, 22, 14)}],
	]
	for i in 7:
		keys.append([0.45 + i * 0.12, {armA = v(20, 100 if i % 2 == 0 else 42, 18), armB = v(20, 100 if i % 2 == 0 else 42, 18), handA = v(0, -34 if i % 2 == 0 else 24, 0), handB = v(0, -34 if i % 2 == 0 else 24, 0)}])
	for i in 9:
		keys.append([1.5 + i * 0.07, {pelvis = v(20, 13 if i % 2 == 0 else -13, 7 if i % 2 == 0 else -7)}])
	for i in 6:
		keys.append([2.6 + i * 0.13, {head = v(24 if i % 2 == 0 else 34, 44, 28)}])
	return _antic(keys, 3.8, {wag = 0.6, faces = [[0.0, "focused"], [0.4, "joy"], [2.3, "bliss"], [3.4, "calm"]]})


## Sits back, throws its head up and howls, all the way to the end of its breath.
static func _husky() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.4, 1, 1), stepA = v(0.04, 0, 16), stepB = v(0.04, 0, 16)}],
		[0.35, {hip = v(0, -0.12, 0), pelvis = v(12, 0, 0), torso = v(22, 0, 0), head = v(18, 0, 0), armA = v(20, 26, 50), armB = v(20, 26, 50), mix = v(0.2, 1, 1)}],
		[0.8, {hip = v(0, -0.05, 0.03), pelvis = v(-8, 0, 0), torso = v(-18, 0, 0), head = v(-34, 0, 0), armA = v(-24, 34, 40), armB = v(-24, 34, 40), handA = v(0, 30, 0), handB = v(0, 30, 0)}],
		[1.5, {hip = v(0, -0.03, 0.04), torso = v(-22, 0, 3), head = v(-40, 0, 6)}],
		[2.2, {hip = v(0, -0.04, 0.04), pelvis = v(-8, 0, 0), torso = v(-20, 0, -3), head = v(-36, 0, -6), armA = v(-26, 36, 40), armB = v(-26, 36, 40)}],
		[2.6, {hip = v(0, -0.07, 0), pelvis = v(2, 0, 0), torso = v(10, 0, 0), head = v(12, 0, 0), armA = v(4, 24, 30), armB = v(4, 24, 30), mix = v(0.6, 1, 1)}],
		[2.95, {head = v(-4, 34, 14), torso = v(0, 6, 0)}],
		[3.4, {head = v(-4, 34, 16)}],
	]
	return _antic(keys, 3.8, {perk = -0.3, faces = [[0.0, "focused"], [0.62, "howl"], [2.4, "calm"], [2.9, "curious"]]})


## Stands proud, huffs, and rolls one shoulder.
static func _husky_huff() -> MotionClip:
	return _antic([
		[0.3, {hip = v(0, -0.02, 0.03), pelvis = v(-4, 0, 0), torso = v(-15, 0, 0), head = v(-6, 0, 0), armA = v(-10, 36, 50), armB = v(-10, 36, 50)}],
		[0.62, {torso = v(-17, 0, 0), head = v(-8, 0, 0)}],
		[0.8, {hip = v(0, -0.06, 0), torso = v(9, 0, 0), head = v(10, 0, 0), armA = v(4, 22, 30), armB = v(4, 22, 30)}],
		[1.15, {torso = v(-6, -14, 8), head = v(-2, 26, 0), armA = v(-30, 30, 60), hip = v(-0.03, -0.03, 0)}],
		[1.4, {armA = v(20, 56, 90), torso = v(-6, 12, -6)}],
		[1.65, {armA = v(50, 30, 104), torso = v(-4, 0, 0), head = v(-2, 26, 0)}],
	], 2.1, {faces = [[0.0, "focused"], [0.75, "smug"]]})


## Too shy to look up: twists from side to side on one toe, then hugs itself.
static func _lop() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.5, 1, 1), stepA = v(-0.03, 0, -12), stepB = v(-0.03, 0, -12)}],
		[0.35, {hip = v(-0.045, -0.04, 0), pelvis = v(2, 16, -4), torso = v(10, 20, 4), head = v(18, 8, 14), armA = v(30, 6, 34), armB = v(30, 6, 34), handA = v(50, 0, 0), handB = v(50, 0, 0)}],
		[0.8, {pelvis = v(2, -18, -4), torso = v(10, -22, 4), head = v(18, -10, 10)}],
		[1.25, {pelvis = v(2, 18, -4), torso = v(10, 22, 4), head = v(16, 8, 14)}],
		[1.7, {hip = v(-0.045, -0.04, 0), pelvis = v(2, -16, -4), torso = v(8, -18, 4), head = v(10, -8, 6), armA = v(30, 6, 34), armB = v(30, 6, 34)}],
		[2.05, {hip = v(0, 0.0, 0), pelvis = v(0, 0, 0), torso = v(-10, 0, 0), head = v(-14, 0, 12), armA = v(70, 40, 60), armB = v(70, 40, 60), handA = v(30, 0, 0), handB = v(30, 0, 0)}],
		[2.35, {hip = v(0, -0.06, 0), torso = v(10, 0, 0), head = v(10, 0, 18), armA = v(72, -8, 100), armB = v(66, -8, 100), handA = v(30, 20, 0), handB = v(30, 20, 0)}],
		[3.4, {hip = v(0, -0.055, 0), pelvis = v(0, 0, 0), torso = v(9, 0, 0), head = v(8, 0, 18), armA = v(72, -8, 100), armB = v(66, -8, 100)}],
	]
	for i in 5:
		keys.append([2.5 + i * 0.2, {pelvis = v(0, 0, 5 if i % 2 == 0 else -5), torso = v(10, 0, -9 if i % 2 == 0 else 9)}])
	return _antic(keys, 3.9, {perk = -0.3, faces = [[0.0, "sad"], [1.9, "joy"], [2.25, "bliss"], [3.4, "calm"]]})


## Draws little circles on the floor with one toe.
static func _lop_scuff() -> MotionClip:
	var keys := [
		[0.2, {hip = v(-0.05, -0.035, 0), pelvis = v(2, 8, -6), torso = v(10, 6, 6), head = v(20, 10, 12), mix = v(0.4, 1, 1), armA = v(26, 6, 34), armB = v(26, 6, 34), handA = v(50, 0, 0), handB = v(50, 0, 0)}],
		[0.24, {mix = v(0.4, 0, 1), legA = v(22, 6, 0.94), footA = v(38, -14, 0)}],
		[1.6, {hip = v(-0.05, -0.035, 0), head = v(20, 10, 12), torso = v(10, 6, 6), pelvis = v(2, 8, -6), mix = v(0.4, 0, 1), footA = v(38, -14, 0)}],
		[1.64, {mix = v(0.4, 1, 1)}],
		[1.8, {head = v(-6, -14, 10)}],
	]
	for i in 7:
		var turn := i * TAU / 4.0
		keys.append([0.36 + i * 0.2, {legA = v(22 + 13 * cos(turn), 9 + 10 * sin(turn), 0.95)}])
	return _antic(keys, 2.2, {faces = [[0.0, "sad"], [1.7, "joy"]]})


## Licks a paw, washes behind the ear with it, then the long stretch: front down, bottom up, claws out.
static func _cat() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.5, 1, 1)}],
		[0.3, {hip = v(-0.04, -0.05, 0), pelvis = v(2, 0, -5), torso = v(6, 0, 6), head = v(16, 8, 10), armA = v(78, 6, 116), armB = v(6, 18, 24), handA = v(34, 50, 0)}],
		[1.15, {hip = v(-0.04, -0.05, 0), pelvis = v(2, 0, -5), torso = v(6, 0, 6), handA = v(34, 40, 0)}],
		[2.3, {hip = v(-0.04, -0.05, 0), pelvis = v(2, 0, -5), torso = v(6, 0, 6), head = v(6, 0, 10), armA = v(80, 14, 80), armB = v(6, 18, 24), mix = v(0.5, 1, 1)}],
		[2.8, {hip = v(0, -0.08, -0.17), pelvis = v(66, 0, 0), torso = v(12, 0, 0), head = v(-14, 0, 0), mix = v(0.2, 1, 1), armA = v(120, 24, 4), armB = v(120, 24, 4), handA = v(0, -34, 0), handB = v(0, -34, 0)}],
		[3.5, {hip = v(0, -0.07, -0.19), pelvis = v(70, 0, 0), torso = v(8, 0, 0), head = v(-22, 0, 0), armA = v(128, 26, 2), armB = v(128, 26, 2), mix = v(0.2, 1, 1), handA = v(0, -44, 0), handB = v(0, -44, 0)}],
		[3.9, {hip = v(0, 0.0, 0.03), pelvis = v(-6, 0, 0), torso = v(-14, 0, 0), head = v(-10, 0, 0), armA = v(-22, 26, 8), armB = v(-22, 26, 8), mix = v(0.5, 1, 1), handA = v(0, 0, 0), handB = v(0, 0, 0)}],
	]
	for i in 4:
		keys.append([0.45 + i * 0.19, {head = v(6 if i % 2 == 0 else 18, 8, 10), armA = v(82, 6, 118)}])
	for i in 3:
		keys.append([1.3 + i * 0.34, {armA = v(128, 20, 100), head = v(-6, 12, 18)}])
		keys.append([1.47 + i * 0.34, {armA = v(92, 12, 110), head = v(16, 4, 26)}])
	return _antic(keys, 4.4, {perk = 0.2, faces = [[0.0, "bliss"], [2.2, "calm"], [2.7, "yawn"], [3.7, "smug"]]})


## Forgets it is on land. Drifts up on its toes with one long wave going through it, then blows a bubble.
static func _axolotl() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.4, 1, 1), stepA = v(0.02, 0, 12), stepB = v(0.02, 0, 12)}],
		[3.6, {hip = v(0, -0.05, 0), pelvis = v(2, 0, 0), torso = v(8, 0, 0), head = v(-4, 0, 0), armA = v(40, 30, 60), armB = v(40, 30, 60), handA = v(30, 0, 0), handB = v(30, 0, 0)}],
		[4.0, {torso = v(-8, 0, 0), head = v(-16, 0, 0), hip = v(0, -0.02, 0.02)}],
		[4.5, {torso = v(-6, 0, 0), head = v(-26, 0, 8)}],
	]
	for i in 7:
		var t := 0.3 + i * 0.45
		var way := 1.0 if i % 2 == 0 else -1.0
		keys.append([t, {hip = v(0.07 * way, -0.02 + 0.02 * (i % 3), 0), pelvis = v(0, 10 * way, 9 * way)}])
		keys.append([t + 0.1, {torso = v(-6, -14 * way, -18 * way)}])
		keys.append([t + 0.2, {head = v(-8, 8 * way, 20 * way), armA = v(94 + 40 * way, 74, 22), armB = v(94 - 40 * way, 74, 22)}])
		keys.append([t + 0.3, {handA = v(0, 40 * way, 0), handB = v(0, -40 * way, 0)}])
	return _antic(keys, 5.0, {wag = 0.4, cues = [[3.95, "bubble"], [4.12, "bubble"], [4.3, "bubble"]], faces = [[0.0, "bliss"], [3.4, "calm"], [3.8, "awe"]]})


## Down on its bottom, and both paws to that tummy.
static func _otter() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.5, 1, 1)}],
		[0.3, {hip = v(0, -0.1, -0.03), torso = v(22, 0, 0), head = v(18, 0, 0), armA = v(30, 30, 30), armB = v(30, 30, 30)}],
		[0.38, {mix = v(0.4, 1, 1)}],
		[0.39, {mix = v(0.4, 0, 0), legA = v(36, 14, 0.85), legB = v(36, 14, 0.85), footA = v(0, 0, 0), footB = v(0, 0, 0)}],
		[0.62, {hip = v(0, -0.31, -0.06), pelvis = v(-20, 0, 0), torso = v(8, 0, 0), head = v(0, 0, 0), mix = v(0.3, 0, 0), legA = v(94, 22, 0.94), legB = v(94, 22, 0.94), footA = v(-4, 16, 0), footB = v(-4, 16, 0), armA = v(40, 60, 40), armB = v(40, 60, 40)}],
		[0.9, {hip = v(0, -0.3, -0.06), pelvis = v(-24, 0, 0), torso = v(2, 0, 0), head = v(18, 0, 0), legA = v(98, 22, 0.94), legB = v(98, 22, 0.94), armA = v(46, 20, 96), armB = v(46, 20, 96), handA = v(66, 14, 0), handB = v(66, 14, 0)}],
	], {attack = 10.0, settle = 12.0, soft = true, again = &"otter_sits", faces = [[0.0, "calm"], [0.6, "joy"]]})


## Rocks back and forth, rubbing in circles, and gives it a proper drum roll now and then.
static func _otter_sits() -> MotionClip:
	var keys := [
		[0.0, {mix = v(0.3, 0, 0), footA = v(-4, 16, 0), footB = v(-4, 16, 0), handA = v(66, 14, 0), handB = v(66, 14, 0)}],
	]
	for i in 6:
		var way := 1.0 if i % 2 == 0 else -1.0
		keys.append([i * 0.45, {
			hip = v(0.02 * way, -0.3, -0.06), pelvis = v(-24 + 4 * way, 0, 5 * way), torso = v(2, 0, -7 * way), head = v(20, 0, 8 * way),
			legA = v(98 + 6 * way, 22, 0.94), legB = v(98 - 6 * way, 22, 0.94), armA = v(56 if way > 0 else 36, 20, 92), armB = v(36 if way > 0 else 56, 20, 92),
		}])
		keys.append([i * 0.45 + 0.225, {armA = v(46, 34 if way > 0 else 8, 96), armB = v(46, 8 if way > 0 else 34, 96)}])
	keys.append([2.7, {hip = v(0, -0.3, -0.06), pelvis = v(-26, 0, 0), torso = v(-6, 0, 0), head = v(-14, 0, 0), legA = v(98, 26, 0.94), legB = v(98, 26, 0.94)}])
	for i in 8:
		keys.append([2.75 + i * 0.09, {armA = v(48, 30, 84) if i % 2 == 0 else v(40, 10, 106), armB = v(40, 10, 106) if i % 2 == 0 else v(48, 30, 84)}])
	keys.append([3.5, {head = v(-10, 0, 0), torso = v(-4, 0, 0), pelvis = v(-26, 0, 0)}])
	return MotionClip.make(keys, {loops = true, length = 3.9, attack = 12.0, settle = 12.0, soft = true, faces = [[0.0, "bliss"], [2.6, "happy"], [3.6, "bliss"]]})


## Breathes in for a mighty flame. What comes out is a cough and three puffs of cotton. It looks at them.
static func _dragon() -> MotionClip:
	return _antic([
		[0.0, {mix = v(0.5, 1, 1), stepA = v(0.05, 0, 18), stepB = v(0.05, 0, 18)}],
		[0.55, {hip = v(0, -0.02, -0.02), pelvis = v(-6, 0, 0), torso = v(-20, 0, 0), head = v(-16, 0, 0), armA = v(-14, 58, 64), armB = v(-14, 58, 64), handA = v(-20, 30, 0), handB = v(-20, 30, 0)}],
		[1.05, {hip = v(0, 0.0, -0.03), torso = v(-28, 0, 0), head = v(-22, 0, 0), armA = v(-22, 70, 76), armB = v(-22, 70, 76)}],
		[1.2, {hip = v(0, -0.12, 0.04), pelvis = v(12, 0, 0), torso = v(30, 0, 0), head = v(-8, 0, 0), armA = v(-46, 44, 20), armB = v(-46, 44, 20), mix = v(0.4, 1, 1)}],
		[1.4, {torso = v(20, 0, 0), head = v(6, 0, 0)}],
		[1.5, {torso = v(30, 0, 0), head = v(-6, 0, 0)}],
		[1.7, {torso = v(20, 0, 0), head = v(6, 0, 0)}],
		[1.8, {torso = v(30, 0, 0), head = v(-6, 0, 0)}],
		[2.15, {hip = v(0, -0.06, 0), pelvis = v(2, 0, 0), torso = v(8, 0, 0), head = v(-14, 0, 14), armA = v(6, 34, 30), armB = v(6, 34, 30)}],
		[2.75, {head = v(-18, 10, 16)}],
		[3.1, {torso = v(-10, 0, 0), head = v(-4, 0, 0), hip = v(0, -0.02, 0.02), armA = v(12, 50, 100), armB = v(12, 50, 100)}],
		[3.6, {torso = v(-12, 0, 0), head = v(-6, 0, 0), hip = v(0, -0.02, 0.02), armA = v(12, 50, 104), armB = v(12, 50, 104)}],
	], 4.1, {cues = [[1.16, "puff"], [1.48, "puff"], [1.78, "puff"]], faces = [[0.0, "focused"], [1.12, "awe"], [2.0, "curious"], [3.0, "smug"]]})
