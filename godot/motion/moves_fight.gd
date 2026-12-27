class_name MotionMovesFight
## Key poses for everything that hurts. Times come from Tuning.ATTACKS: the wind-up is reached by `load`,
## the limb is straight at `extend`, carries through to `end`, and the animal is ready again at `recover`.
## A leads (written as the left). Steps put the other foot forward so the hips can open.


static func build() -> Dictionary:
	return {
		punch = _punch(), dash = _dash(), kick = _kick(), dropkick = _dropkick(),
		haymaker = _haymaker(), headbutt = _headbutt(),
		knee = _knee(), charge = _charge(), guard = _guard(), guard_hit = _guard_hit(), reach = _reach(), hold = _hold(),
		throw_forward = _throw_forward(), throw_up = _throw_up(), throw_back = _throw_back(),
	}


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func _options(t: Dictionary, more := {}) -> Dictionary:
	var out := {length = t.recover, attack = 6.2 / t.extend, settle = 14.0}
	out.merge(more, true)
	return out


static func _punch() -> MotionClip:
	var t: Dictionary = Tuning.ATTACKS.punch
	return MotionClip.make([
		[0.0, {mix = v(0.9, 1, 1), stepA = v(0.02, -0.15, 28), stepB = v(0.0, 0.2, 4)}],
		# Start unwinding the hips a beat before the arm. The wrist still
		# straightens on t.extend, even coming out of a backwards swing.
		[t.load * 0.60, {
			hip = v(0.03, -0.075, -0.05), pelvis = v(3, 24, -3), torso = v(0, 36, -6), head = v(8, 0, 4),
		}],
		[t.load * 0.75, {
			armA = v(-42, 30, 118), armB = v(84, 44, 62), handA = v(0, 10, 0), handB = v(20, 10, 0),
		}],
		[t.extend, {
			hip = v(-0.015, -0.06, 0.12), pelvis = v(11, -27, 3), torso = v(7, -38, 6), head = v(4, 4, -6),
			armA = v(93, 60, 0), armB = v(-34, 30, 104), handA = v(0, 0, 0), handB = v(0, 20, 0),
		}],
		[t.end, {
			hip = v(-0.02, -0.068, 0.14), pelvis = v(12, -33, 4), torso = v(9, -46, 8), head = v(3, 8, -8),
			armA = v(90, 52, 3), armB = v(-46, 33, 98), handA = v(0, 14, 0),
		}],
		[t.end + 0.08, {armA = v(62, 34, 66), armB = v(-22, 30, 88), handA = v(14, 24, 0)}],
		[t.recover, {
			hip = v(0, -0.036, 0.02), pelvis = v(3, -6, 1), torso = v(3, -2, 0), head = v(1, 0, 0),
			armA = v(24, 24, 62), armB = v(14, 23, 48), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], _options(t, {steps = [[0.0, false, t.extend * 0.95]]}))


## A flat-out lunge: one long line from the back foot to the paw.
static func _dash() -> MotionClip:
	var t: Dictionary = Tuning.ATTACKS.dash
	return MotionClip.make([
		[0.0, {mix = v(0.9, 1, 1), stepA = v(0.0, -0.1, 10), stepB = v(-0.02, 0.2, 0)}],
		[t.load * 0.8, {
			hip = v(0.02, -0.13, -0.02), pelvis = v(20, 26, -4), torso = v(20, 38, -6), head = v(-6, 0, 0),
			armA = v(-36, 36, 112), armB = v(96, 46, 40), handA = v(0, 10, 0), handB = v(10, 0, 0),
			legA = v(-10, 4, 0.8), footA = v(10, 0, 0), mix = v(0.9, 1, 1),
		}],
		[t.load + 0.012, {mix = v(0.85, 0, 1)}],
		[t.load + 0.026, {armA = v(56, 46, 112)}],
		[t.extend, {
			hip = v(-0.01, -0.045, 0.17), pelvis = v(40, -26, 6), torso = v(12, -40, 6), head = v(-4, 4, -4),
			armA = v(156, 48, 0), armB = v(-52, 32, 40), handA = v(0, 0, 0), handB = v(0, 0, 0),
			legA = v(-34, 6, 0.99), footA = v(58, 0, 0),
		}],
		[t.end, {
			hip = v(-0.01, -0.07, 0.2), pelvis = v(45, -32, 8), torso = v(12, -46, 8), head = v(-8, 6, -6),
			armA = v(152, 42, 4), armB = v(-66, 36, 30), handA = v(0, 12, 0), handB = v(0, -10, 0),
			legA = v(-42, 8, 0.97), footA = v(66, 0, 0), mix = v(0.85, 0, 1),
		}],
		[t.end + 0.13, {
			hip = v(0, -0.15, 0.1), pelvis = v(26, -16, 2), torso = v(26, -16, 2), head = v(-10, 4, 0),
			armA = v(78, 34, 46), armB = v(-30, 40, 50), handA = v(10, 20, 0),
			legA = v(22, 2, 0.72), footA = v(10, 0, 0), mix = v(0.85, 0, 1), stepA = v(0, 0.12, 6), stepB = v(0, -0.1, 14),
		}],
		[t.end + 0.16, {mix = v(0.8, 1, 1)}],
		[t.recover, {
			hip = v(0, -0.04, 0.01), pelvis = v(4, 0, 0), torso = v(4, 0, 0), head = v(1, 0, 0),
			armA = v(16, 24, 48), armB = v(8, 24, 42), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], _options(t, {steps = [[0.0, false, t.extend * 0.95]]}))


## Knee up to the chest, then the whole hip snaps through behind the sole.
static func _kick() -> MotionClip:
	var t: Dictionary = Tuning.ATTACKS.kick
	return MotionClip.make([
		[0.0, {mix = v(0.9, 0, 1), stepB = v(-0.05, 0.0, 34), legB = v(-6, 4, 0.86), footB = v(10, 0, 0)}],
		[t.load * 0.85, {
			hip = v(-0.055, -0.05, -0.05), pelvis = v(2, 20, 4), torso = v(24, 16, 6), head = v(-2, 0, -4),
			armA = v(66, 40, 78), armB = v(58, 44, 80), handA = v(10, 10, 0), handB = v(10, 10, 0),
			legA = v(104, 10, 0.5), footA = v(-12, 0, 0),
		}],
		[t.extend, {
			hip = v(-0.055, -0.03, 0.1), pelvis = v(-27, -26, 7), torso = v(4, -10, 4), head = v(12, 8, -4),
			armA = v(-48, 46, 22), armB = v(70, 58, 44), handA = v(0, 0, 0), handB = v(0, 10, 0),
			legA = v(80, 4, 1.0), footA = v(-16, 0, 0),
		}],
		[t.end, {
			hip = v(-0.05, -0.04, 0.13), pelvis = v(-30, -34, 8), torso = v(-1, -16, 4), head = v(16, 12, -4),
			armA = v(-62, 50, 14), armB = v(82, 64, 34), legA = v(74, 2, 0.99), footA = v(4, 0, 0),
		}],
		[t.end + 0.1, {
			hip = v(-0.03, -0.06, 0.06), pelvis = v(-6, -10, 3), torso = v(14, -4, 2),
			legA = v(62, 4, 0.66), footA = v(18, 0, 0), armA = v(-10, 42, 40), mix = v(0.9, 0, 1), stepA = v(0, 0.12, 6),
		}],
		[t.end + 0.165, {legA = v(26, 4, 0.92), footA = v(-6, 0, 0), mix = v(0.8, 0, 1)}],
		[t.end + 0.175, {mix = v(0.8, 1, 1)}],
		[t.recover, {
			hip = v(0, -0.045, 0.03), pelvis = v(3, 0, 0), torso = v(4, 0, 0), head = v(1, 0, 0),
			armA = v(12, 25, 40), armB = v(16, 25, 44), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], _options(t, {walks = false}))


## Up into whoever is in the arms: pull down with the paws, drive up with the hip.
static func _knee() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.8, 0, 1), stepB = v(-0.04, -0.02, 20), legB = v(-6, 4, 0.9), footB = v(10, 0, 0)}],
		[0.05, {
			hip = v(-0.04, -0.1, -0.08), pelvis = v(12, 10, 2), torso = v(6, 0, 0), head = v(4, 0, 0),
			armA = v(92, 22, 16), armB = v(92, 22, 16), handA = v(30, 20, 0), handB = v(30, 20, 0),
			legA = v(-22, 4, 0.86), footA = v(40, 0, 0),
		}],
		[0.12, {
			hip = v(-0.05, -0.01, 0.07), pelvis = v(-14, -16, 6), torso = v(26, -4, 0), head = v(-2, 0, 0),
			armA = v(64, 26, 62), armB = v(64, 26, 62), legA = v(112, 2, 0.52), footA = v(44, 0, 0),
		}],
		[0.2, {hip = v(-0.05, -0.02, 0.07), legA = v(106, 3, 0.54), torso = v(28, -4, 0), pelvis = v(-14, -16, 6)}],
		[0.31, {legA = v(24, 4, 0.92), footA = v(0, 0, 0), mix = v(0.8, 0, 1), stepA = v(0, 0.08, 6)}],
		[0.32, {mix = v(0.8, 1, 1)}],
		[0.4, {
			hip = v(0, -0.06, 0), pelvis = v(0, 0, 0), torso = v(0, 0, 0), head = v(0, 0, 0),
			armA = v(84, 24, 34), armB = v(84, 24, 34), handA = v(40, 24, 0), handB = v(40, 24, 0),
		}],
	], {attack = 46.0, settle = 16.0, walks = false})


## Both soles, body laid out flat behind them, then a crouched landing.
static func _dropkick() -> MotionClip:
	var t: Dictionary = Tuning.ATTACKS.dropkick
	return MotionClip.make([
		[0.0, {mix = v(0.7, 0, 0)}],
		[t.load * 0.9, {
			hip = v(0, 0.02, -0.02), pelvis = v(-16, 6, 0), torso = v(34, 4, 0), head = v(0, 0, 0),
			armA = v(70, 40, 60), armB = v(70, 40, 60), handA = v(10, 10, 0), handB = v(10, 10, 0),
			legA = v(108, 6, 0.5), legB = v(100, 6, 0.52), footA = v(-10, 0, 0), footB = v(-10, 0, 0),
		}],
		[t.extend, {
			hip = v(0, 0.13, 0.12), pelvis = v(-70, -8, 6), torso = v(6, -4, 4), head = v(30, 0, 0), mix = v(0.35, 0, 0),
			armA = v(128, 62, 6), armB = v(104, 66, 12), handA = v(0, -10, 0), handB = v(0, -10, 0),
			legA = v(20, 3, 1.0), legB = v(16, 3, 0.97), footA = v(-14, 0, 0), footB = v(-12, 0, 0),
		}],
		[t.end, {
			hip = v(0, 0.05, 0.1), pelvis = v(-76, -10, 8), torso = v(12, -6, 4), head = v(34, 0, 0),
			armA = v(146, 60, 14), armB = v(120, 66, 18), legA = v(26, 4, 0.98), legB = v(16, 4, 0.94),
			footA = v(8, 0, 0), footB = v(6, 0, 0), mix = v(0.4, 0, 0),
		}],
		[t.end + 0.09, {
			hip = v(0, -0.14, -0.05), pelvis = v(-34, -4, 2), torso = v(44, 0, 0), head = v(2, 0, 0),
			armA = v(88, 40, 20), armB = v(84, 40, 24), legA = v(74, 8, 0.7), legB = v(68, 8, 0.7),
			footA = v(0, 0, 0), footB = v(0, 0, 0), mix = v(0.7, 0, 0), stepA = v(0.03, 0.03, 14), stepB = v(0.03, 0.0, 14),
		}],
		[t.end + 0.105, {mix = v(0.8, 1, 1)}],
		[t.end + 0.17, {
			hip = v(0, -0.18, 0.02), pelvis = v(20, 0, 0), torso = v(34, 0, 0), head = v(-12, 0, 0),
			armA = v(40, 46, 18), armB = v(36, 46, 22),
		}],
		[t.recover, {
			hip = v(0, -0.04, 0.0), pelvis = v(3, 0, 0), torso = v(3, 0, 0), head = v(1, 0, 0),
			armA = v(10, 26, 34), armB = v(10, 26, 34), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], _options(t, {walks = false}))


const COCKED := {
	hip = Vector3(0.05, -0.115, -0.075), pelvis = Vector3(-3, 34, -6), torso = Vector3(-4, 44, -10),
	head = Vector3(10, -4, 6), armA = Vector3(92, 80, 104), armB = Vector3(76, 70, 10),
	handA = Vector3(-10, 24, 0), handB = Vector3(10, -14, 0),
	stepA = Vector3(0.03, -0.17, 42), stepB = Vector3(0.0, 0.17, 0), mix = Vector3(0.95, 1, 1),
}


static func _charge() -> MotionClip:
	var sunk := COCKED.duplicate()
	sunk.hip = Vector3(0.055, -0.14, -0.09)
	sunk.torso = Vector3(-6, 50, -13)
	sunk.armA = Vector3(96, 86, 112)
	return MotionClip.make([[0.0, COCKED], [1.0, sunk]], {attack = 16.0, settle = 14.0})


## The big one. Everything unwinds from the back foot, and the animal nearly spins itself over.
static func _haymaker() -> MotionClip:
	var t: Dictionary = Tuning.ATTACKS.haymaker
	var first := COCKED.duplicate()
	return MotionClip.make([
		[0.0, first],
		[t.load * 0.8, {
			hip = v(0.055, -0.15, -0.09), pelvis = v(0, 40, -8), torso = v(-4, 54, -14), head = v(10, -4, 6),
			armA = v(98, 88, 112), armB = v(80, 72, 6), stepA = v(0.0, -0.17, 42),
		}],
		[t.load + 0.025, {pelvis = v(8, 8, 0), armA = v(112, 82, 104)}],
		[t.extend, {
			hip = v(-0.02, -0.075, 0.16), pelvis = v(17, -36, 6), torso = v(13, -44, 8), head = v(2, 6, -8),
			armA = v(124, 56, 0), armB = v(-40, 38, 86), handA = v(0, 0, 0), handB = v(0, 20, 0),
		}],
		[t.end, {
			hip = v(-0.03, -0.1, 0.19), pelvis = v(24, -56, 10), torso = v(17, -58, 14), head = v(0, 10, -12),
			armA = v(112, 34, 10), armB = v(-66, 46, 60), handA = v(0, 16, 0), stepA = v(-0.02, 0.18, 10), stepB = v(0.0, 0.05, 30),
		}],
		[t.end + 0.13, {
			hip = v(-0.03, -0.15, 0.14), pelvis = v(28, -50, 12), torso = v(24, -52, 12), head = v(-4, 6, -8),
			armA = v(52, 4, 34), armB = v(-58, 52, 40), handA = v(0, 24, 0), handB = v(0, 0, 0),
		}],
		[t.recover, {
			hip = v(0, -0.04, 0.01), pelvis = v(4, -4, 0), torso = v(4, -2, 0), head = v(1, 0, 0),
			armA = v(18, 24, 48), armB = v(10, 24, 40), handA = v(12, 12, 0), handB = v(12, 12, 0),
			stepA = v(0.015, 0.02, 9), stepB = v(0.015, 0, 9),
		}],
	], _options(t, {attack = 26.0, steps = [[t.extend, true, 0.13]]}))


static func _headbutt() -> MotionClip:
	var t: Dictionary = Tuning.ATTACKS.headbutt
	return MotionClip.make([
		[0.0, {mix = v(0.0, 1, 1), stepA = v(0.0, -0.16, 14), stepB = v(0.0, 0.2, 4)}],
		[t.load * 0.8, {
			hip = v(0, -0.095, -0.09), pelvis = v(-16, 0, 0), torso = v(-24, 0, 0), head = v(-20, 0, 0),
			armA = v(48, 52, 66), armB = v(48, 52, 66), handA = v(0, 20, 0), handB = v(0, 20, 0),
		}],
		[t.extend, {
			hip = v(0, -0.05, 0.17), pelvis = v(30, 0, 0), torso = v(32, 0, 0), head = v(2, 0, 0),
			armA = v(-74, 34, 14), armB = v(-74, 34, 14), handA = v(0, -10, 0), handB = v(0, -10, 0),
		}],
		[t.end, {
			hip = v(0, -0.075, 0.18), pelvis = v(33, 0, 0), torso = v(39, 0, 0), head = v(10, 0, 0),
			armA = v(-92, 38, 6), armB = v(-92, 38, 6), handA = v(0, -16, 0), handB = v(0, -16, 0), mix = v(0.0, 1, 1),
		}],
		[t.end + 0.13, {
			hip = v(0, -0.09, 0.07), pelvis = v(12, 0, 0), torso = v(12, 0, 0), head = v(-8, 0, 4),
			armA = v(-10, 36, 40), armB = v(-10, 36, 40), mix = v(0.4, 1, 1),
		}],
		[t.recover, {
			hip = v(0, -0.036, 0.01), pelvis = v(2, 0, 0), torso = v(2, 0, 0), head = v(1, 0, 0),
			armA = v(10, 24, 34), armB = v(10, 24, 34), handA = v(12, 12, 0), handB = v(12, 12, 0), mix = v(0.7, 1, 1),
		}],
	], _options(t, {steps = [[0.0, false, t.extend * 0.95]]}))


static func _guard() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.085, -0.02), pelvis = v(5, 14, 0), torso = v(15, -8, 0), head = v(12, 0, 0), mix = v(0.8, 1, 1),
			armA = v(94, 12, 54), armB = v(100, 14, 60), handA = v(10, 16, 0), handB = v(10, 16, 0),
			stepA = v(0.02, -0.07, 18), stepB = v(0.01, 0.09, 4),
		}],
		[0.6, {hip = v(0, -0.092, -0.02), torso = v(17, -8, 0), armA = v(92, 12, 56), armB = v(98, 14, 62)}],
	], {loops = true, length = 1.2, attack = 34.0, settle = 20.0})


static func _guard_hit() -> MotionClip:
	return MotionClip.make([
		[0.03, {
			hip = v(0, -0.13, -0.11), pelvis = v(-8, 14, 0), torso = v(24, -8, 0), head = v(20, 0, 0), mix = v(0.6, 1, 1),
			armA = v(84, 10, 84), armB = v(90, 12, 88), handA = v(10, 24, 0), handB = v(10, 24, 0),
		}],
		[0.12, {
			hip = v(0, -0.12, -0.08), pelvis = v(-2, 14, 0), torso = v(22, -8, 0), head = v(16, 0, 0),
			armA = v(90, 11, 68), armB = v(95, 13, 74),
		}],
		[0.3, {
			hip = v(0, -0.085, -0.02), pelvis = v(5, 14, 0), torso = v(15, -8, 0), head = v(12, 0, 0),
			armA = v(94, 12, 54), armB = v(100, 14, 60), handA = v(10, 16, 0), handB = v(10, 16, 0),
		}],
	], {attack = 60.0, settle = 20.0})


static func _reach() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.07, 0.05), pelvis = v(14, 0, 0), torso = v(12, 0, 0), head = v(-2, 0, 0), mix = v(0.8, 1, 1),
			armA = v(104, 14, 10), armB = v(108, 16, 14), handA = v(20, -14, 0), handB = v(20, -14, 0),
		}],
		[0.16, {armA = v(110, 12, 16), handA = v(20, 20, 0), armB = v(102, 14, 8)}],
	], {loops = true, length = 0.32, attack = 34.0, settle = 18.0})


## Seconds stand for `carry`: 0 hugged in front, 1 hoisted overhead.
static func _hold() -> MotionClip:
	return MotionClip.make([
		[0.0, {
			hip = v(0, -0.08, -0.04), pelvis = v(-4, 0, 0), torso = v(-5, 0, 0), head = v(0, 0, 0), mix = v(0.7, 1, 1),
			armA = v(84, 24, 34), armB = v(84, 24, 34), handA = v(40, 24, 0), handB = v(40, 24, 0),
			stepA = v(0.03, -0.02, 18), stepB = v(0.03, 0.02, 18),
		}],
		[0.45, {
			hip = v(0, -0.17, 0.0), pelvis = v(8, 0, 0), torso = v(-10, 0, 0), head = v(4, 0, 0),
			armA = v(112, 34, 74), armB = v(112, 34, 74), handA = v(0, 10, 0), handB = v(0, 10, 0),
		}],
		[1.0, {
			hip = v(0, -0.06, 0.0), pelvis = v(-2, 0, 0), torso = v(-5, 0, 0), head = v(8, 0, 0), mix = v(0.5, 1, 1),
			armA = v(170, 36, 10), armB = v(170, 36, 10), handA = v(0, -40, 0), handB = v(0, -40, 0),
		}],
	], {attack = 18.0, settle = 16.0})


static func _throw_forward() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.85, 1, 1), stepA = v(0.0, -0.15, 24), stepB = v(0.0, 0.2, 0)}],
		[0.05, {
			hip = v(0, -0.08, -0.06), pelvis = v(-14, 8, 0), torso = v(-22, 8, 0), head = v(8, 0, 0),
			armA = v(178, 34, 40), armB = v(178, 34, 40), handA = v(0, -30, 0), handB = v(0, -30, 0),
		}],
		[0.14, {
			hip = v(0, -0.05, 0.14), pelvis = v(24, -10, 0), torso = v(26, -8, 0), head = v(-4, 0, 0),
			armA = v(132, 20, 0), armB = v(132, 20, 0), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.24, {
			hip = v(0, -0.09, 0.17), pelvis = v(34, -16, 0), torso = v(34, -10, 0), head = v(-10, 0, 0),
			armA = v(64, 16, 8), armB = v(56, 18, 10), handA = v(0, 30, 0), handB = v(0, 30, 0),
		}],
		[0.52, {
			hip = v(0, -0.036, 0.01), pelvis = v(3, 0, 0), torso = v(3, 0, 0), head = v(1, 0, 0),
			armA = v(12, 24, 34), armB = v(10, 24, 34), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], {attack = 48.0, settle = 14.0, steps = [[0.0, false, 0.13]]})


static func _throw_up() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.6, 1, 1), stepA = v(0.03, -0.02, 16), stepB = v(0.03, 0.02, 16)}],
		[0.05, {
			hip = v(0, -0.19, -0.02), pelvis = v(14, 0, 0), torso = v(12, 0, 0), head = v(-6, 0, 0),
			armA = v(138, 36, 86), armB = v(138, 36, 86), handA = v(0, -40, 0), handB = v(0, -40, 0),
		}],
		[0.14, {
			hip = v(0, 0.02, 0.02), pelvis = v(-6, 0, 0), torso = v(-14, 0, 0), head = v(-26, 0, 0),
			armA = v(176, 32, 0), armB = v(176, 32, 0), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.28, {
			hip = v(0, 0.0, 0.0), pelvis = v(-8, 0, 0), torso = v(-18, 0, 0), head = v(-34, 0, 0),
			armA = v(168, 46, 6), armB = v(168, 46, 6), handA = v(0, -20, 0), handB = v(0, -20, 0),
		}],
		[0.55, {
			hip = v(0, -0.036, 0), pelvis = v(2, 0, 0), torso = v(2, 0, 0), head = v(-6, 0, 0),
			armA = v(14, 26, 34), armB = v(14, 26, 34), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], {attack = 48.0, settle = 14.0})


static func _throw_back() -> MotionClip:
	return MotionClip.make([
		[0.0, {mix = v(0.2, 1, 1), stepA = v(0.04, 0.08, 20), stepB = v(0.04, 0.02, 20)}],
		[0.05, {
			hip = v(0, -0.15, -0.03), pelvis = v(20, 0, 0), torso = v(16, 0, 0), head = v(0, 0, 0),
			armA = v(120, 30, 40), armB = v(120, 30, 40), handA = v(0, 0, 0), handB = v(0, 0, 0),
		}],
		[0.15, {
			hip = v(0, -0.09, 0.13), pelvis = v(-24, 0, 0), torso = v(-34, 0, 0), head = v(-28, 0, 0),
			armA = v(196, 34, 0), armB = v(196, 34, 0), handA = v(0, -20, 0), handB = v(0, -20, 0),
		}],
		[0.27, {
			hip = v(0, -0.12, 0.15), pelvis = v(-27, 0, 0), torso = v(-41, 0, 0), head = v(-32, 0, 0), mix = v(0.2, 1, 1),
			armA = v(208, 46, 10), armB = v(208, 46, 10),
		}],
		[0.6, {
			hip = v(0, -0.04, 0), pelvis = v(2, 0, 0), torso = v(2, 0, 0), head = v(1, 0, 0), mix = v(0.7, 1, 1),
			armA = v(20, 30, 40), armB = v(20, 30, 40), handA = v(12, 12, 0), handB = v(12, 12, 0),
		}],
	], {attack = 44.0, settle = 12.0})
