class_name MotionFlavour
extends RefCounted
## What makes each of the twelve move like itself: how it stands, how it walks and runs, what it likes.
## Only looks. Speeds, attacks and get-ups are the same for everybody, and on the move the hips, chest and
## head stay within a few centimetres of the plain gait, so nobody is easier to hit.

## Moves made for this animal are called victory_<id>, defeat_<id>, fidget_<id> and antic_<id>.
var id := "pup"

# Standing about, added to the plain stance.
var hip := Vector3.ZERO
var pelvis := Vector3.ZERO
var torso := Vector3.ZERO
var head := Vector3.ZERO
## For both arms alike, then what only the left one does on top.
var arm := Vector3.ZERO
var hand := Vector3.ZERO
var odd_arm := Vector3.ZERO
var step := Vector3.ZERO
var breath := 1.0
var sway := 1.0

# On the move: 1 is the plain gait.
var bounce := 1.0
var roll := 1.0
var swing := 1.0
var nod := 1.0
var chest := Vector3.ZERO
var chin := 0.0
## Narrower or wider tracks, and toes out.
var track := Vector3.ZERO
## A way to carry the arms instead of pumping them: walking, running, and how much of it.
var walk_arm := Vector3.ZERO
var walk_share := 0.0
var run_arm := Vector3.ZERO
var run_share := 0.0
## How much both arms beat together, in degrees, while carried so.
var flap := 0.0

## 1 loves water, -1 cannot stand it.
var water := 0.0
## How this one takes a loss, applauds on the podium and celebrates a win.
var loses: StringName:
	get:
		return StringName("defeat_" + id)
var applause := &"clap"
var wins := &"happy"
var idle_face := &"calm"

const EACH: Array[Dictionary] = [
	{id = "pup", torso = Vector3(4, 0, 0), head = Vector3(-6, 0, 0), arm = Vector3(6, 4, 14), breath = 1.35, sway = 0.8,
		bounce = 1.3, swing = 1.15, nod = 1.5, chin = -4.0, water = 0.7},
	{id = "bun", hip = Vector3(0, -0.02, 0), torso = Vector3(5, 0, 0), arm = Vector3(48, -8, 78), hand = Vector3(14, 34, 0), step = Vector3(-0.03, 0, -4), breath = 1.9, sway = 0.5,
		bounce = 1.45, nod = 1.3, walk_arm = Vector3(56, 12, 108), walk_share = 0.8, run_arm = Vector3(58, 14, 110), run_share = 0.62, flap = 10.0, track = Vector3(-0.015, 0, 0)},
	{id = "coon", hip = Vector3(0, -0.035, -0.015), pelvis = Vector3(5, 0, 0), torso = Vector3(13, 0, 0), head = Vector3(-5, 0, 0), arm = Vector3(44, -8, 52), hand = Vector3(40, 12, 0), step = Vector3(0.03, 0, 6), breath = 1.2,
		bounce = 0.6, roll = 0.7, nod = 0.5, chest = Vector3(6, 0, 0), chin = -4.0, walk_arm = Vector3(52, 14, 84), walk_share = 0.6, applause = &"slow_clap"},
	{id = "fox", hip = Vector3(0.03, 0.006, 0), pelvis = Vector3(-2, 0, 5), torso = Vector3(-4, 0, -6), head = Vector3(-4, 0, 5), arm = Vector3(-2, -5, -8), odd_arm = Vector3(6, 20, 74), step = Vector3(-0.045, 0, 2), breath = 0.85, sway = 1.15,
		bounce = 0.8, roll = 1.25, swing = 0.7, nod = 0.6, chest = Vector3(-3, 0, 0), chin = -5.0, track = Vector3(-0.05, 0, 2), applause = &"slow_clap", wins = &"smug"},
	{id = "panda", hip = Vector3(0, -0.02, 0.03), pelvis = Vector3(-7, 0, 0), torso = Vector3(-4, 0, 0), head = Vector3(8, 0, 0), arm = Vector3(4, 13, -10), step = Vector3(0.035, 0, 9), breath = 0.6, sway = 1.5,
		bounce = 0.75, roll = 1.55, swing = 0.7, nod = 1.2, chest = Vector3(-4, 0, 0), chin = 3.0, track = Vector3(0.03, 0, 10)},
	{id = "duck", hip = Vector3(0, 0, -0.02), pelvis = Vector3(11, 0, 0), torso = Vector3(-12, 0, 0), head = Vector3(-2, 0, 0), arm = Vector3(-30, 13, -12), hand = Vector3(0, -34, 0), step = Vector3(0.0, 0, 15), breath = 1.1, sway = 1.3,
		bounce = 0.8, roll = 1.8, nod = 1.8, chest = Vector3(-5, 0, 0), walk_arm = Vector3(-26, 42, 14), walk_share = 0.85, run_arm = Vector3(-20, 74, 26), run_share = 0.85, flap = 24.0, track = Vector3(0.0, 0, 16), water = 1.0},
	{id = "husky", hip = Vector3(0, 0.006, 0.01), torso = Vector3(-7, 0, 0), head = Vector3(-2, 0, 0), arm = Vector3(-4, 9, 22), hand = Vector3(0, 24, 0), step = Vector3(0.03, 0, 5), breath = 0.9, sway = 0.7,
		bounce = 1.1, swing = 1.25, nod = 0.7, chest = Vector3(-3, 0, 0), chin = -3.0, water = 0.4, wins = &"roar"},
	{id = "lop", hip = Vector3(0, -0.012, -0.01), torso = Vector3(7, 0, 4), head = Vector3(4, 0, 9), arm = Vector3(26, -11, 34), hand = Vector3(44, 8, 0), step = Vector3(-0.035, 0, -19), breath = 1.3, sway = 0.8,
		bounce = 1.2, roll = 0.8, track = Vector3(-0.02, 0, -9), walk_arm = Vector3(34, 10, 66), walk_share = 0.6, run_arm = Vector3(18, 76, 34), run_share = 0.8, flap = 16.0, water = -0.4},
	{id = "cat", hip = Vector3(-0.03, 0, 0), pelvis = Vector3(3, 0, -4), torso = Vector3(-4, 0, 5), head = Vector3(-3, 0, -4), arm = Vector3(0, -5, -14), step = Vector3(-0.055, 0, -2), breath = 0.7, sway = 1.2,
		bounce = 0.45, roll = 1.4, swing = 0.8, nod = 0.3, chest = Vector3(4, 0, 0), chin = -4.0, track = Vector3(-0.06, 0, 0), water = -1.0, applause = &"slow_clap", wins = &"smug"},
	{id = "axolotl", torso = Vector3(-3, 0, 0), head = Vector3(-3, 0, 0), arm = Vector3(18, 30, 2), hand = Vector3(0, -22, 0), step = Vector3(0.02, 0, 8), breath = 0.7, sway = 1.7,
		bounce = 0.85, roll = 1.45, nod = 1.2, walk_arm = Vector3(20, 62, 20), walk_share = 0.6, run_arm = Vector3(-42, 40, 12), run_share = 0.8, flap = 14.0, water = 1.0},
	{id = "otter", hip = Vector3(0, -0.01, 0.025), pelvis = Vector3(-7, 0, 0), torso = Vector3(-2, 0, 0), head = Vector3(6, 0, 0), arm = Vector3(30, 2, 66), hand = Vector3(46, 6, 0), step = Vector3(0.015, 0, 8), breath = 0.95, sway = 1.1,
		bounce = 1.05, roll = 1.4, swing = 0.9, chest = Vector3(-3, 0, 0), track = Vector3(0, 0, 6), water = 1.0},
	{id = "dragon", hip = Vector3(0, -0.005, 0.015), pelvis = Vector3(-3, 0, 0), torso = Vector3(-8, 0, 0), head = Vector3(3, 0, 0), arm = Vector3(2, 24, 26), hand = Vector3(-20, 26, 0), step = Vector3(0.055, 0, 11), breath = 0.65,
		bounce = 1.2, roll = 1.35, nod = 0.8, chest = Vector3(-4, 0, 0), chin = 3.0, walk_arm = Vector3(8, 50, 62), walk_share = 0.55, track = Vector3(0.035, 0, 11), water = -0.5, wins = &"roar"},
]


static func of(animal: int) -> MotionFlavour:
	var out := MotionFlavour.new()
	var own := EACH[animal % EACH.size()]
	for key: String in own:
		out.set(key, own[key])
	return out


## Lets go of what does not suit wide heads or busy arms: `share` 0..1 of the stance.
func stand(c: PackedVector3Array, share: float) -> void:
	c[MotionRig.HIP] += hip * share
	c[MotionRig.PELVIS] += pelvis * share
	c[MotionRig.TORSO] += torso * share
	c[MotionRig.HEAD] += head * share
	c[MotionRig.ARM_L] += (arm + odd_arm) * share
	c[MotionRig.ARM_R] += arm * share
	c[MotionRig.HAND_L] += hand * share
	c[MotionRig.HAND_R] += hand * share
	c[MotionRig.STEP_L] += step * share
	c[MotionRig.STEP_R] += step * share
