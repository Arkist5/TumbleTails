class_name MotionMovesToys
## How animals carry toys and what they do with them. A is always the paw with the toy in it.
## The paw's thumb side is where the toy points: up when the forearm is level, back when it is raised,
## forward when it hangs. Times follow toys/toy_tuning.gd.


static func build() -> Dictionary:
	return {
		toy_carry = _worn(v(30, 26, 62), v(6, 0, 0)),
		toy_shoulder = _worn(v(34, 46, 98), v(-14, 0, 0)),
		toy_box = _worn(v(36, 24, 56), v(10, 0, 0)),
		toy_tray = _worn(v(52, 50, 84), v(-10, -46, 0)),
		toy_shield = _worn(v(62, 6, 34), v(16, 0, 0)),
		toy_glide = _worn(v(166, 14, 0), v(0, 0, 0)),
		toy_pick = _pick(), toy_toss = _toss(), toy_mallet = _mallet(),
		toy_wind = _wind(), toy_shot = _shot(), toy_blow = _blow(), toy_swat = _swat(),
		toy_aim = _worn(v(74, 10, 22), v(4, 0, 0)), toy_lug = _worn(v(50, 24, 62), v(16, 0, 0)),
		toy_pull = _pull(), toy_mount = _mount(), toy_ride = _ride(), toy_zap = _zap(), toy_bowl = _bowl(),
		toy_skate = _skate(), toy_coast = _coast(),
		toy_slap = _slap(1.0), toy_slap_back = _slap(-1.0), toy_slap_big = _slap_big(), toy_set_down = _set_down(),
	}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## Only the arm: the rest of the animal walks, runs and jumps as ever.
static func _worn(arm: Vector3, hand: Vector3) -> MotionClip:
	return MotionClip.make([
		[0.0, {armA = arm, handA = hand}],
		[0.7, {armA = arm + v(4, 1, -3), handA = hand}],
	], {loops = true, length = 1.4, attack = 24.0, settle = 18.0})


static func _ready_pose() -> Dictionary:
	return {
		hip = v(0, -0.036, 0.01), pelvis = v(3, 0, 0), torso = v(3, 0, 0), head = v(1, 0, 0),
		armB = v(12, 24, 40), handB = v(12, 12, 0),
	}


static func _ends_in(arm: Vector3) -> Dictionary:
	var out := _ready_pose()
	out.armA = arm
	out.handA = v(8, 0, 0)
	return out


## Swoop down and up with it held high: look what I found.
static func _pick() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.7, 1, 1)}],
		[0.06, {hip = v(-0.03, -0.17, 0.03), pelvis = v(22, 14, 0), torso = v(24, 18, 0), armA = v(52, 20, 6), armB = v(-30, 34, 40), head = v(4, 0, 0)}],
		[0.2, {hip = v(0, 0.01, 0.01), pelvis = v(-5, -4, 0), torso = v(-9, -6, 0), armA = v(150, 24, 14), armB = v(38, 46, 74), head = v(-12, 0, 4), handA = v(0, 0, 0)}],
		[0.34, {hip = v(0, -0.03, 0), armA = v(142, 26, 20), torso = v(-7, -5, 0)}],
		[0.52, _ends_in(v(34, 30, 70))],
	], {attack = 48.0, settle = 14.0})


## One-pawed, over the top. Leaves the paw at 0.24.
static func _toss() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.85, 1, 1), stepA = v(0.0, -0.17, 26), stepB = v(0.0, 0.2, 2)}],
		# Start turning the waist while the paw finishes drawing back. The arm can
		# then catch up without snapping forward on a running change of direction.
		[0.12, {
			hip = v(0.03, -0.07, -0.07), pelvis = v(-8, 24, -3), torso = v(-14, 38, -8), head = v(4, -10, 4),
		}],
		[0.15, {
			armA = v(128, 44, 62), armB = v(92, 40, 24), handA = v(0, -30, 0), handB = v(0, 0, 0),
		}],
		[0.26, {
			hip = v(-0.02, -0.05, 0.14), pelvis = v(18, -24, 4), torso = v(20, -38, 8), head = v(-2, 8, -6),
			armA = v(118, 24, 0), armB = v(-28, 34, 70), handA = v(0, 10, 0),
		}],
		[0.36, {
			hip = v(-0.02, -0.09, 0.16), pelvis = v(24, -30, 4), torso = v(28, -44, 8), head = v(-8, 10, -6),
			armA = v(52, 6, 12), armB = v(-38, 36, 60), handA = v(0, 30, 0),
		}],
		[0.56, _ends_in(v(34, 28, 66))],
	], {attack = 30.0, settle = 14.0, steps = [[0.04, false, 0.16]]})


## Too heavy by half: heaved up and back on both paws, a teeter at the top, then everything comes down.
static func _mallet() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.7, 1, 1), stepA = v(0.03, -0.16, 22), stepB = v(0.02, 0.18, 8)}],
		[0.12, {
			hip = v(0, -0.15, 0.02), pelvis = v(12, 10, 0), torso = v(14, 14, 0), head = v(-4, 0, 0),
			armA = v(70, 26, 70), armB = v(70, 26, 60), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.34, {
			hip = v(0, 0.02, -0.1), pelvis = v(-16, 4, 0), torso = v(-26, 4, 0), head = v(10, 0, 0),
			armA = v(186, 30, 26), armB = v(186, 30, 26), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.46, {
			hip = v(0, 0.035, -0.12), pelvis = v(-19, 4, 0), torso = v(-31, 4, 0), head = v(14, 0, 0),
			armA = v(192, 30, 34), armB = v(192, 30, 34),
		}],
		[0.53, {
			hip = v(0, -0.02, 0.06), pelvis = v(10, 0, 0), torso = v(10, 0, 0), head = v(-4, 0, 0),
			armA = v(122, 20, 4), armB = v(122, 20, 4), mix = v(0.7, 1, 1),
		}],
		[0.6, {
			hip = v(0, -0.17, 0.12), pelvis = v(32, 0, 0), torso = v(34, 0, 0), head = v(-22, 0, 0),
			armA = v(34, 12, 0), armB = v(34, 12, 0), mix = v(0.5, 1, 1),
		}],
		[0.68, {hip = v(0, -0.14, 0.08), torso = v(30, 0, 0), armA = v(38, 12, 2), armB = v(38, 12, 2)}],
		# Stuck. Tug. Tug.
		[0.78, {hip = v(0, -0.17, 0.02), pelvis = v(26, 0, 0), torso = v(34, 0, 0), armA = v(36, 12, 0), armB = v(36, 12, 0), head = v(-16, 0, 0)}],
		[0.84, {hip = v(0, -0.12, -0.05), pelvis = v(20, 0, 0), torso = v(24, 0, 0)}],
		[0.9, {hip = v(0, -0.16, 0.01), pelvis = v(24, 0, 0), torso = v(30, 0, 0), armA = v(40, 14, 4), armB = v(40, 14, 10)}],
		[0.98, {hip = v(0, -0.06, -0.09), pelvis = v(-4, 0, 0), torso = v(-8, 0, 0), armA = v(70, 30, 50), armB = v(40, 34, 60), head = v(6, 0, 0)}],
		[1.12, _ends_in(v(34, 44, 92))],
	], {attack = 22.0, settle = 14.0, steps = [[0.03, false, 0.14]]})


## Hug the box, brace, squint.
static func _wind() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.8, 1, 1), stepA = v(0.02, -0.18, 24), stepB = v(0.0, 0.16, 6)}],
		[0.12, {
			hip = v(0, -0.12, -0.06), pelvis = v(8, 6, 0), torso = v(12, 8, 0), head = v(6, 0, 6),
			armA = v(28, 20, 72), armB = v(40, 10, 60), handA = v(10, 0, 0), handB = v(10, 0, 0),
		}],
		[0.3, {hip = v(0, -0.14, -0.08), torso = v(15, 8, 0), armA = v(24, 20, 78)}],
	], {attack = 34.0, settle = 14.0, steps = [[0.0, false, 0.12]]})


static func _shot() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.6, 1, 1), armA = v(44, 18, 44), armB = v(50, 14, 40)}],
		[0.05, {
			hip = v(0, -0.06, -0.16), pelvis = v(-16, 0, 0), torso = v(-24, 0, 0), head = v(-14, 0, 0),
			armA = v(72, 18, 34), armB = v(78, 30, 40), handA = v(0, 0, 0),
		}],
		[0.2, {hip = v(0, -0.08, -0.12), pelvis = v(-10, 0, 0), torso = v(-14, 0, 0), head = v(-6, 0, 0), armA = v(56, 18, 40), armB = v(60, 26, 46)}],
		[0.5, _ends_in(v(36, 24, 56))],
	], {attack = 60.0, settle = 14.0})


## A deep breath with the wand held up to the mouth, then all of it at once.
static func _blow() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.4, 1, 1)}],
		[0.2, {
			hip = v(0, -0.02, -0.06), pelvis = v(-10, 0, 0), torso = v(-20, 0, 0), head = v(-10, 0, 0),
			armA = v(64, 2, 62), armB = v(-24, 44, 60), handA = v(34, 0, 0), handB = v(0, 10, 0),
		}],
		[0.33, {
			hip = v(0, -0.07, 0.08), pelvis = v(12, 0, 0), torso = v(18, 0, 0), head = v(4, 0, 0),
			armA = v(74, 2, 46), armB = v(-44, 48, 40), handA = v(30, 0, 0),
		}],
		[0.48, {hip = v(0, -0.08, 0.09), pelvis = v(13, 0, 0), torso = v(20, 0, 0), head = v(6, 0, 0), armA = v(76, 4, 42)}],
		[0.7, _ends_in(v(36, 24, 56))],
	], {attack = 26.0, settle = 14.0})


## Shut and round: a fly swatter with a crook handle.
static func _swat() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.85, 1, 1), stepA = v(0.0, -0.14, 26), stepB = v(0.0, 0.18, 2)}],
		[0.13, {
			hip = v(0.03, -0.08, -0.05), pelvis = v(0, 30, -3), torso = v(2, 44, -6), head = v(4, -8, 4),
			armA = v(96, 78, 74), armB = v(66, 40, 60), handA = v(0, 0, 0), handB = v(10, 10, 0),
		}],
		[0.24, {
			hip = v(-0.02, -0.07, 0.12), pelvis = v(10, -28, 3), torso = v(12, -40, 6), head = v(0, 6, -4),
			armA = v(54, 24, 0), armB = v(-36, 34, 70),
		}],
		[0.32, {
			hip = v(-0.02, -0.08, 0.13), pelvis = v(12, -36, 4), torso = v(14, -52, 8), head = v(0, 10, -6),
			armA = v(46, -18, 10), armB = v(-42, 36, 60),
		}],
		[0.55, _ends_in(v(34, 44, 92))],
	], {attack = 40.0, settle = 14.0, steps = [[0.0, false, 0.16]]})


## There, and back. `way` 1 slaps across to the other side, -1 returns.
static func _slap(way: float) -> MotionClip:
	var from := v(62, 62, 66) if way > 0.0 else v(66, -34, 74)
	var to := v(52, -26, 16) if way > 0.0 else v(56, 66, 18)
	return MotionClip.make([
		[0.0, {mix = v(0.9, 1, 1), stepA = v(0.0, 0.12 * way, 14), stepB = v(0.0, -0.1 * way, 14)}],
		[0.04, {
			hip = v(0.02 * way, -0.06, 0.0), pelvis = v(4, 18 * way, 0), torso = v(6, 34 * way, 0), head = v(4, -6 * way, 0),
			armA = from, armB = v(18, 40, 86), handA = v(0, 0, 0), handB = v(10, 10, 0),
		}],
		[0.12, {
			hip = v(-0.02 * way, -0.06, 0.07), pelvis = v(8, -18 * way, 0), torso = v(12, -38 * way, 0), head = v(2, 6 * way, 0),
			armA = to, armB = v(-14, 38, 76),
		}],
		[0.24, {
			hip = v(0, -0.05, 0.03), pelvis = v(5, -8 * way, 0), torso = v(7, -16 * way, 0), head = v(1, 0, 0),
			armA = to + v(0, 0, 40), armB = v(12, 26, 50), handB = v(12, 12, 0),
		}],
	], {attack = 60.0, settle = 14.0, steps = [[0.0, way < 0.0, 0.1]]})


## The fifth: all the way round, twice as far as it needs.
static func _slap_big() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.7, 1, 1), stepA = v(0.0, -0.18, 30), stepB = v(0.0, 0.2, 2)}],
		[0.13, {
			hip = v(0.04, -0.1, -0.08), pelvis = v(-4, 40, -4), torso = v(-6, 50, -8), head = v(4, -20, 6),
			armA = v(120, 70, 60), armB = v(86, 34, 30), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.205, {hip = v(0.04, -0.11, -0.09), pelvis = v(-5, 44, -4), torso = v(-8, 53, -8), armA = v(120, 66, 60)}],
		[0.285, {
			hip = v(-0.02, -0.06, 0.12), pelvis = v(10, 2, 2), torso = v(12, 4, 4), head = v(0, 0, -4),
			armA = v(74, 26, 0), armB = v(-40, 40, 60),
		}],
		[0.4, {
			hip = v(-0.03, -0.09, 0.15), pelvis = v(14, -46, 6), torso = v(18, -52, 10), head = v(0, 22, -8),
			armA = v(50, -26, 14), armB = v(-60, 44, 40),
		}],
		[0.56, {hip = v(0, -0.08, 0.06), pelvis = v(6, -20, 0), torso = v(8, -28, 0), armA = v(40, 0, 50), armB = v(-10, 36, 50)}],
		[0.82, _ends_in(v(36, 24, 56))],
	], {attack = 40.0, settle = 14.0, steps = [[0.16, false, 0.14]]})


## Down on the hams, place it just so, back away.
static func _set_down() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.6, 1, 1), stepA = v(0.04, -0.06, 26), stepB = v(0.04, 0.06, 26)}],
		[0.2, {
			hip = v(0, -0.17, -0.06), pelvis = v(34, 0, 0), torso = v(38, 0, 0), head = v(-18, 0, 0),
			armA = v(104, 6, 4), armB = v(104, 8, 4), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.3, {hip = v(0, -0.17, -0.02), torso = v(40, 0, 0), armA = v(98, 8, 0), armB = v(98, 8, 0)}],
		[0.5, _ends_in(v(36, 24, 56))],
	], {attack = 34.0, settle = 14.0})


## Leaning back against it with both paws, shaken to the bone.
static func _pull() -> MotionClip:
	var keys: Array = [[0.0, {mix = v(0.5, 1, 1), stepA = v(0.05, -0.2, 26), stepB = v(0.05, 0.2, 4)}]]
	for i in 8:
		var way := 1.0 if i % 2 == 0 else -1.0
		keys.append([0.1 + 0.05 * i, {
			hip = v(0.008 * way, -0.12 - 0.006 * way, -0.12), pelvis = v(-8, 0, 0), torso = v(-12 + 2.0 * way, 0, 2.5 * way), head = v(12, 0, -3.0 * way),
			armA = v(76 + 3.0 * way, 14, 30), armB = v(80 - 3.0 * way, 26, 34), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}])
	return MotionClip.make(keys, {loops = true, length = 0.5, attack = 26.0, settle = 14.0})


## Off the back, under the seat, and a hop on.
static func _mount() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.4, 1, 1)}],
		[0.1, {hip = v(0, -0.16, -0.04), pelvis = v(12, 0, 0), torso = v(16, 0, 0), armA = v(-30, 40, 60), armB = v(-30, 40, 60), head = v(-6, 0, 0)}],
		[0.2, {hip = v(0, 0.12, 0.0), pelvis = v(-4, 0, 0), torso = v(-6, 0, 0), armA = v(130, 40, 20), armB = v(130, 40, 20), mix = v(0.2, 0, 0), legA = v(50, 34, 0.8), legB = v(50, 34, 0.8)}],
		[0.34, _astride(0.0)],
	], {attack = 40.0, settle = 20.0})


static func _astride(way: float) -> Dictionary:
	return {
		mix = v(0.0, 0, 0), hip = v(0, 0.02 + 0.008 * way, -0.04), pelvis = v(16, 0, 0), torso = v(24 + 1.5 * way, 0, 1.5 * way), head = v(-26, 0, 0),
		armA = v(58 + 2.0 * way, 10, 22), armB = v(58 - 2.0 * way, 10, 22), handA = v(-10, 0, 0), handB = v(-10, 0, 0),
		legA = v(38 + 3.0 * way, 36, 0.8), legB = v(38 - 3.0 * way, 36, 0.8), footA = v(-24, 0, 0), footB = v(-24, 0, 0),
	}


## Hanging on for dear life, ears back, feet out.
static func _ride() -> MotionClip:
	var keys: Array = []
	for i in 6:
		keys.append([0.04 * i, _astride(1.0 if i % 2 == 0 else -1.0)])
	return MotionClip.make(keys, {loops = true, length = 0.24, attack = 40.0, settle = 14.0, wag = 1.0, perk = 0.6})


## Both eyes on the target, then the kick of it.
static func _zap() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.8, 1, 1), stepA = v(0.02, 0.12, 6), stepB = v(0.03, -0.14, 26)}],
		[0.14, {
			hip = v(0, -0.09, 0.03), pelvis = v(4, -14, 0), torso = v(8, -20, 0), head = v(6, 14, 8),
			armA = v(86, 8, 6), armB = v(70, -6, 44), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.2, {armA = v(86, 8, 4)}],
		[0.25, {
			hip = v(0, -0.06, -0.08), pelvis = v(-8, -8, 0), torso = v(-14, -10, 0), head = v(-6, 6, 4),
			armA = v(118, 14, 34), armB = v(40, 30, 50),
		}],
		[0.42, {hip = v(0, -0.06, -0.02), torso = v(-2, -8, 0), armA = v(92, 12, 20), armB = v(20, 26, 46)}],
		[0.6, _ends_in(v(74, 10, 22))],
	], {attack = 46.0, settle = 14.0, steps = [[0.0, true, 0.12]]})


## Back it swings, a long low lunge, and there it goes. Off at 0.36.
static func _bowl() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.7, 1, 1), stepA = v(0.0, -0.1, 14), stepB = v(0.0, 0.1, 4)}],
		[0.2, {
			hip = v(0.02, -0.06, -0.07), pelvis = v(10, 22, 0), torso = v(14, 34, -4), head = v(-6, -20, 0),
			armA = v(-46, 24, 6), armB = v(50, 40, 30), handA = v(0, 0, 0), handB = v(0, 0, 0),
			stepA = v(0.0, -0.18, 20), stepB = v(0.0, 0.22, 2),
		}],
		[0.36, {
			hip = v(-0.03, -0.19, 0.16), pelvis = v(26, -14, 4), torso = v(28, -20, 8), head = v(-26, 10, -4),
			armA = v(34, 6, 0), armB = v(-40, 60, 20),
			stepA = v(-0.1, -0.34, 34), stepB = v(0.0, 0.3, 0),
		}],
		[0.46, {hip = v(-0.03, -0.18, 0.17), pelvis = v(24, -20, 4), torso = v(20, -28, 8), armA = v(140, 10, 10), armB = v(-50, 64, 20)}],
		[0.6, {hip = v(-0.02, -0.15, 0.12), armA = v(150, 14, 20)}],
		[0.8, _ends_in(v(50, 24, 62))],
	], {attack = 34.0, settle = 13.0, steps = [[0.06, false, 0.2]]})


## One long push after the other, arms swinging across. A pushes first.
static func _skate() -> MotionClip:
	var glide_a := {
		hip = v(0.06, -0.12, 0.05), pelvis = v(14, -10, 5), torso = v(20, 16, -5), head = v(-22, -6, 0), mix = v(0.0, 1, 1),
		armA = v(-46, 34, 26), armB = v(66, 14, 50), handA = v(0, 0, 0), handB = v(0, 0, 0),
		stepA = v(-0.08, 0.06, 0), stepB = v(0.24, -0.28, 34),
	}
	var glide_b := {
		hip = v(-0.06, -0.12, 0.05), pelvis = v(14, 10, -5), torso = v(20, -16, 5), head = v(-22, 6, 0),
		armA = v(66, 14, 50), armB = v(-46, 34, 26),
		stepA = v(0.24, -0.28, 34), stepB = v(-0.08, 0.06, 0),
	}
	return MotionClip.make([
		[0.0, glide_a],
		[0.14, {stepB = v(0.2, -0.3, 30), hip = v(0.055, -0.1, 0.05)}],
		[0.3, {hip = v(0.0, -0.15, 0.04), stepA = v(-0.05, 0.05, 4), stepB = v(-0.03, 0.0, 6)}],
		[0.45, glide_b],
		[0.59, {stepA = v(0.2, -0.3, 30), hip = v(-0.055, -0.1, 0.05)}],
		[0.75, {hip = v(0.0, -0.15, 0.04), stepA = v(-0.03, 0.0, 6), stepB = v(-0.05, 0.05, 4)}],
	], {loops = true, length = 0.9, attack = 16.0, settle = 14.0})


## Rolling along, not entirely sure about it.
static func _coast() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0.0, -0.12, -0.02), pelvis = v(8, 8, 0), torso = v(6, 4, 4), head = v(-8, 0, 0), mix = v(0.0, 1, 1),
			armA = v(40, 66, 16), armB = v(20, 70, 16), handA = v(0, 0, 0), handB = v(0, 0, 0),
			stepA = v(0.02, 0.13, 2), stepB = v(0.02, -0.12, 8),
		}],
		[0.3, {torso = v(0, 0, -7), armA = v(70, 60, 10), armB = v(-10, 76, 10), hip = v(0.01, -0.13, -0.03)}],
		[0.65, {torso = v(9, -3, 6), armA = v(10, 76, 12), armB = v(60, 62, 10), hip = v(-0.01, -0.11, 0.0)}],
	], {loops = true, length = 1.0, attack = 14.0, settle = 14.0})
