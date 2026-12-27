class_name MotionMovesBody
## Air, landings, ledges, being carried, getting up: the moves between the fights.


static func build() -> Dictionary:
	return {
		air = _air(), land_heavy = _land_heavy(), skid = _skid(),
		roll = _roll(), held = _held(), hang = _hang(), climb = _climb(), limp = _limp(),
		up_front = _up_front(), up_back = _up_back(), dust_off = _dust_off(),
	}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## Check the bib, two brisk swipes, chin up. The second paw has already
## started its reach when the first flicks away from the fur.
static func _dust_off() -> MotionClip:
	return MotionClip.make([
		[0.0, MotionMovesIdle.REST],
		[0.13, {
			hip = v(0.02, -0.06, -0.03), pelvis = v(4, 4, 0), torso = v(9, -10, 6), head = v(24, -8, -6),
			armA = v(44, 9, 58), handA = v(49, 14, 0), armB = v(-6, 36, 32), handB = v(6, 11, 0),
		}],
		[0.22, {
			torso = v(5, -15, 6), head = v(18, -6, -7),
			armA = v(60, -11, 48), handA = v(65, 12, 0),
		}],
		[0.31, {
			hip = v(-0.025, -0.09, -0.015), pelvis = v(2, -6, -2), torso = v(12, 8, -5), head = v(26, 8, 6),
			armA = v(30, 12, 55), handA = v(55, 12, 0), armB = v(6, 28, 26),
		}],
		[0.4, {
			torso = v(5, 17, -6), head = v(17, 14, 8),
			armA = v(-6, 49, 21), handA = v(12, -24, 0), armB = v(38, 10, 64), handB = v(46, 13, 0),
		}],
		[0.53, {
			hip = v(-0.03, -0.055, -0.03), pelvis = v(3, -5, 0), torso = v(5, 13, -7), head = v(21, 4, 8),
			armA = v(2, 33, 30), handA = v(2, 10, 0), armB = v(62, -11, 47), handB = v(64, 11, 0),
		}],
		[0.61, {
			hip = v(0.02, -0.085, -0.015), pelvis = v(4, 7, 2), torso = v(10, -7, 6), head = v(26, -10, -7),
			armB = v(29, 11, 55), handB = v(56, 14, 0),
		}],
		[0.71, {
			torso = v(-1, -16, 8), head = v(17, -14, -6),
			armA = v(-6, 24, 24), armB = v(-13, 54, 22), handB = v(12, -30, 0),
		}],
		[0.87, {
			hip = v(0, -0.008, 0.02), pelvis = v(-5, 3, 0), torso = v(-9, 5, -2), head = v(-14, 6, 5),
			armA = v(-12, 26, 28), armB = v(-14, 31, 37), handB = v(16, 12, 0),
		}],
		[1.07, MotionMovesIdle.REST],
	], {
		soft = true, attack = 22.0, settle = 16.0, wag = 0.36,
		faces = [[0.0, "queasy"], [0.13, "focused"], [0.3, "wince"], [0.41, "focused"], [0.61, "wince"], [0.78, "smug"]],
		cues = [[0.34, "fluff_a"], [0.65, "fluff_b"]],
	})


## Seconds stand for the jump: 0 leaving the ground flat out, 0.5 the top, 1 dropping fast.
static func _air() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, 0.02, 0.03), pelvis = v(10, -6, 0), torso = v(-14, 8, 0), head = v(-10, 0, 0), mix = v(0.6, 0, 0),
			armA = v(158, 42, 14), armB = v(142, 46, 20), handA = v(0, -20, 0), handB = v(0, -20, 0),
			legA = v(-20, 5, 0.99), legB = v(8, 5, 0.86), footA = v(60, 0, 0), footB = v(42, 0, 0),
		}],
		[0.28, {
			hip = v(0, 0.02, 0.01), pelvis = v(10, -4, 0), torso = v(2, 6, 0), head = v(-4, 0, 0),
			armA = v(122, 60, 26), armB = v(108, 62, 30), handA = v(0, -10, 0), handB = v(0, -10, 0),
			legA = v(-12, 7, 0.8), legB = v(62, 8, 0.62), footA = v(48, 0, 0), footB = v(16, 0, 0),
		}],
		[0.5, {
			hip = v(0, 0.02, -0.01), pelvis = v(8, 0, 0), torso = v(14, 0, 0), head = v(-2, 0, 0),
			armA = v(92, 74, 24), armB = v(84, 74, 28), handA = v(0, 0, 0), handB = v(0, 0, 0),
			legA = v(44, 11, 0.54), legB = v(80, 11, 0.5), footA = v(24, 0, 0), footB = v(10, 0, 0),
		}],
		[0.76, {
			hip = v(0, 0.01, 0), pelvis = v(4, 0, 0), torso = v(10, 0, 0), head = v(8, 0, 0),
			armA = v(112, 70, 18), armB = v(106, 70, 22), handA = v(0, 14, 0), handB = v(0, 14, 0),
			legA = v(20, 9, 0.8), legB = v(34, 9, 0.76), footA = v(6, 0, 0), footB = v(0, 0, 0),
		}],
		[1.0, {
			hip = v(0, 0.0, 0), pelvis = v(0, 0, 0), torso = v(6, 0, 0), head = v(14, 0, 0), mix = v(0.6, 0, 0),
			armA = v(138, 58, 14), armB = v(134, 58, 18), handA = v(0, 24, 0), handB = v(0, 24, 0),
			legA = v(12, 9, 0.93), legB = v(22, 9, 0.9), footA = v(-8, 0, 0), footB = v(-12, 0, 0),
		}],
	], {attack = 34.0, settle = 30.0})


## Three-point landing: everything sinks, one paw slaps the ground, a beat, then up.
static func _land_heavy() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.35, 1, 1), stepA = v(0.06, 0.05, 28), stepB = v(0.06, -0.1, 26)}],
		[0.07, {
			hip = v(0, -0.235, -0.03), pelvis = v(38, 6, 0), torso = v(44, 12, 0), head = v(-18, 0, 0),
			armA = v(56, 16, 10), armB = v(-60, 62, 14), handA = v(0, -30, 0), handB = v(0, -20, 0),
		}],
		[0.17, {
			hip = v(0, -0.225, -0.02), pelvis = v(38, 6, 0), torso = v(46, 14, 0), head = v(-26, 0, 0),
			armA = v(58, 16, 12), armB = v(-78, 64, 8),
		}],
		[0.3, {
			hip = v(0, -0.15, 0.0), pelvis = v(22, 2, 0), torso = v(26, 6, 0), head = v(-20, 0, 0),
			armA = v(34, 24, 36), armB = v(-20, 46, 30), handA = v(8, 20, 0), handB = v(8, 0, 0),
		}],
		[0.52, {
			hip = v(0, -0.034, 0), pelvis = v(2, 0, 0), torso = v(2, 0, 0), head = v(1, 0, 0), mix = v(0.7, 1, 1),
			armA = v(8, 24, 30), armB = v(8, 24, 30), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], {attack = 60.0, settle = 14.0, soft = true})


## Heels dug in, sitting back against the slide.
static func _skid() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.13, -0.09), pelvis = v(-14, 26, 0), torso = v(8, -6, -4), head = v(8, 0, 0), mix = v(0.8, 1, 1),
			armA = v(96, 58, 24), armB = v(20, 74, 24), handA = v(0, -30, 0), handB = v(0, -30, 0),
			stepA = v(0.02, 0.08, 20), stepB = v(0.0, 0.27, 6),
		}],
		[0.09, {hip = v(0, -0.12, -0.09), armA = v(108, 60, 18), armB = v(6, 80, 16), torso = v(11, -4, 3)}],
		[0.18, {armA = v(96, 58, 24), armB = v(20, 74, 24)}],
	], {loops = true, length = 0.18, attack = 30.0, settle = 13.0})


## A tight ball; the Fighter turns it over. Opens out in time to land on its feet.
static func _roll() -> MotionClip:
	return MotionClip.make([
		[0.08, {
			hip = v(0, 0.02, 0), pelvis = v(20, 0, 0), torso = v(58, 0, 0), head = v(34, 0, 0), mix = v(0, 0, 0),
			armA = v(62, 22, 82), armB = v(62, 22, 82), handA = v(40, 20, 0), handB = v(40, 20, 0),
			legA = v(112, 10, 0.5), legB = v(106, 10, 0.52), footA = v(10, 0, 0), footB = v(10, 0, 0),
		}],
		[0.36, {
			hip = v(0, 0.02, 0), pelvis = v(20, 0, 0), torso = v(56, 0, 0), head = v(32, 0, 0), mix = v(0, 0, 0),
			armA = v(62, 22, 82), armB = v(62, 22, 82), legA = v(110, 10, 0.5), legB = v(104, 10, 0.52),
		}],
		[0.56, {
			hip = v(0, -0.08, 0), pelvis = v(8, 0, 0), torso = v(18, 0, 0), head = v(2, 0, 0), mix = v(0.5, 0, 0),
			armA = v(50, 56, 20), armB = v(50, 56, 20), handA = v(0, 0, 0), handB = v(0, 0, 0),
			legA = v(30, 8, 0.84), legB = v(14, 8, 0.88), footA = v(-4, 0, 0), footB = v(0, 0, 0),
		}],
	], {attack = 40.0, settle = 22.0})


static func _held() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, 0, 0), pelvis = v(-8, 14, 8), torso = v(12, 18, -10), head = v(-6, -14, 8), mix = v(0.2, 0, 0),
			armA = v(128, 56, 24), armB = v(52, 66, 58), handA = v(0, -20, 0), handB = v(0, 20, 0),
			legA = v(74, 12, 0.66), legB = v(-26, 12, 0.94), footA = v(8, 0, 0), footB = v(48, 0, 0),
		}],
		[0.24, {
			pelvis = v(-8, -14, -8), torso = v(12, -18, 10), legA = v(-26, 12, 0.94), legB = v(74, 12, 0.66),
			footA = v(48, 0, 0), footB = v(8, 0, 0),
		}],
		[0.29, {
			head = v(-6, 14, -8), armA = v(52, 66, 58), armB = v(128, 56, 24), handA = v(0, 20, 0), handB = v(0, -20, 0),
		}],
	], {loops = true, length = 0.48, attack = 22.0, settle = 18.0})


static func _hang() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0.012, -0.02, 0), pelvis = v(4, 4, 5), torso = v(-4, -3, -4), head = v(-16, 0, 3), mix = v(0.5, 0, 0),
			armA = v(152, 24, 8), armB = v(152, 24, 8), handA = v(0, 46, 0), handB = v(0, 46, 0),
			legA = v(14, 5, 0.9), legB = v(-10, 6, 0.96), footA = v(28, 0, 0), footB = v(44, 0, 0),
		}],
		[0.75, {
			hip = v(-0.012, -0.03, 0), pelvis = v(8, -4, -5), torso = v(-7, 3, 4), head = v(-12, 0, -3),
			legA = v(-12, 6, 0.96), legB = v(24, 5, 0.84), footA = v(44, 0, 0), footB = v(22, 0, 0),
		}],
	], {loops = true, length = 1.5, attack = 24.0, settle = 20.0})


## The Fighter lifts the driver over the lip during the first 0.36 s; the pose does the hauling.
static func _climb() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.05, 0), pelvis = v(8, 0, 0), torso = v(2, 0, 0), head = v(-22, 0, 0), mix = v(0.4, 0, 0),
			armA = v(152, 24, 14), armB = v(152, 24, 14), handA = v(0, 46, 0), handB = v(0, 46, 0),
			legA = v(10, 8, 0.8), legB = v(0, 8, 0.95), footA = v(30, 0, 0), footB = v(40, 0, 0),
		}],
		[0.12, {
			hip = v(0, 0.0, 0.02), pelvis = v(26, 6, -8), torso = v(28, 0, 0), head = v(-28, 0, 0),
			armA = v(108, 26, 92), armB = v(108, 26, 92), handA = v(-10, 10, 0), handB = v(-10, 10, 0),
			legA = v(64, 30, 0.6), legB = v(-14, 6, 0.97), footB = v(54, 0, 0), footA = v(10, 0, 0),
		}],
		[0.25, {
			hip = v(0, -0.02, 0.04), pelvis = v(48, 4, -10), torso = v(30, 0, 0), head = v(-34, 0, 0),
			armA = v(46, 24, 16), armB = v(46, 24, 16), handA = v(0, -40, 0), handB = v(0, -40, 0),
			legA = v(98, 26, 0.5), legB = v(-24, 6, 0.9), footA = v(0, 0, 0),
		}],
		[0.34, {
			hip = v(0, -0.16, 0.03), pelvis = v(34, 0, -4), torso = v(28, 0, 0), head = v(-26, 0, 0), mix = v(0.5, 0, 0),
			legA = v(84, 14, 0.56), legB = v(30, 8, 0.62), footB = v(20, 0, 0), stepA = v(0.02, 0.08, 14), stepB = v(0.02, -0.08, 14),
			armA = v(24, 30, 24), armB = v(24, 30, 24),
		}],
		[0.355, {mix = v(0.6, 1, 1)}],
		[0.55, {
			hip = v(0, -0.036, 0), pelvis = v(3, 0, 0), torso = v(3, 0, 0), head = v(1, 0, 0), mix = v(0.7, 1, 1),
			armA = v(8, 24, 32), armB = v(8, 24, 32), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], {attack = 26.0, settle = 14.0})


static func _limp() -> MotionClip:
	return MotionClip.make([[0.0, {
		hip = v(0, -0.26, 0), pelvis = v(-84, 0, 0), torso = v(4, 0, 0), head = v(8, 14, 0), mix = v(0, 0, 0),
		armA = v(20, 64, 20), armB = v(10, 70, 30), handA = v(0, 10, 0), handB = v(0, 10, 0),
		legA = v(2, 16, 0.96), legB = v(10, 14, 0.9), footA = v(30, 10, 0), footB = v(30, 10, 0),
	}]], {attack = 14.0})


## Lying on the belly, head toward +Z. Press up, bottom in the air, feet scoot under, unroll with the head last.
static func _up_front() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.27, -0.05), pelvis = v(86, 0, 0), torso = v(0, 0, 0), head = v(-28, 16, 0), mix = v(0, 0, 0),
			armA = v(120, 52, 86), armB = v(120, 52, 86), handA = v(0, -20, 0), handB = v(0, -20, 0),
			legA = v(-4, 8, 0.97), legB = v(-4, 10, 0.95), footA = v(56, 0, 0), footB = v(56, 0, 0),
			stepA = v(0.04, -0.04, 18), stepB = v(0.04, 0.06, 18),
		}],
		[0.15, {
			hip = v(0, -0.2, -0.1), pelvis = v(74, 0, 0), torso = v(2, 0, 0), head = v(-26, 0, 0),
			armA = v(78, 34, 34), armB = v(78, 34, 34), handA = v(0, -46, 0), handB = v(0, -46, 0),
			legA = v(38, 14, 0.66), legB = v(20, 14, 0.8), footA = v(40, 0, 0), footB = v(46, 0, 0),
		}],
		[0.3, {
			hip = v(0, -0.1, -0.1), pelvis = v(66, 0, 0), torso = v(16, 0, 0), head = v(-16, 0, 0), mix = v(0, 0, 0),
			armA = v(66, 26, 10), armB = v(66, 26, 10), legA = v(72, 12, 0.72), legB = v(66, 12, 0.78),
			footA = v(6, 0, 0), footB = v(8, 0, 0),
		}],
		[0.315, {mix = v(0, 1, 1)}],
		[0.46, {
			hip = v(0, -0.17, -0.02), pelvis = v(38, 0, 0), torso = v(34, 0, 0), head = v(12, 0, 0),
			armA = v(28, 22, 16), armB = v(28, 22, 16), handA = v(0, 10, 0), handB = v(0, 10, 0),
		}],
		[0.62, {
			hip = v(0, -0.07, 0.02), pelvis = v(8, 0, 0), torso = v(18, 0, 0), head = v(24, 0, 0), mix = v(0.2, 1, 1),
			armA = v(6, 30, 24), armB = v(6, 30, 24),
		}],
		[0.78, {
			hip = v(0, -0.03, 0), pelvis = v(1, 0, 0), torso = v(-4, 0, 0), head = v(-4, 0, 0), mix = v(0.7, 1, 1),
			armA = v(6, 26, 30), armB = v(6, 26, 30), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], {settle = 12.0, walks = false})


## Lying on the back, feet toward +Z. Knees to chest, rock up over the bottom, and stand out of the squat.
static func _up_back() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.27, 0), pelvis = v(-86, 0, 0), torso = v(2, 0, 0), head = v(10, 12, 0), mix = v(0, 0, 0),
			armA = v(24, 62, 20), armB = v(24, 62, 20), handA = v(0, 10, 0), handB = v(0, 10, 0),
			legA = v(4, 12, 0.97), legB = v(4, 12, 0.95), footA = v(20, 8, 0), footB = v(20, 8, 0),
			stepA = v(0.05, 0.06, 20), stepB = v(0.05, 0.04, 20),
		}],
		[0.16, {
			hip = v(0, -0.23, -0.03), pelvis = v(-104, 0, 0), torso = v(38, 0, 0), head = v(28, 0, 0),
			armA = v(60, 40, 30), armB = v(60, 40, 30), legA = v(124, 10, 0.56), legB = v(120, 10, 0.58),
			footA = v(0, 0, 0), footB = v(0, 0, 0),
		}],
		[0.33, {
			hip = v(0, -0.27, 0.0), pelvis = v(-34, 0, 0), torso = v(46, 0, 0), head = v(12, 0, 0), mix = v(0, 0, 0),
			armA = v(100, 24, 6), armB = v(100, 24, 6), handA = v(0, -10, 0), handB = v(0, -10, 0),
			legA = v(82, 14, 0.82), legB = v(78, 14, 0.82), footA = v(-6, 0, 0), footB = v(-6, 0, 0),
		}],
		[0.345, {mix = v(0, 1, 1)}],
		[0.47, {
			hip = v(0, -0.21, 0.06), pelvis = v(22, 0, 0), torso = v(42, 0, 0), head = v(-14, 0, 0),
			armA = v(76, 26, 10), armB = v(76, 26, 10), handA = v(0, 10, 0), handB = v(0, 10, 0),
		}],
		[0.62, {
			hip = v(0, -0.07, 0.04), pelvis = v(6, 0, 0), torso = v(12, 0, 0), head = v(8, 0, 0), mix = v(0.3, 1, 1),
			armA = v(14, 34, 20), armB = v(14, 34, 20),
		}],
		[0.8, {
			hip = v(0, -0.03, 0), pelvis = v(1, 0, 0), torso = v(-3, 0, 0), head = v(-3, 0, 0), mix = v(0.7, 1, 1),
			armA = v(6, 26, 30), armB = v(6, 26, 30), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], {settle = 12.0, walks = false})
