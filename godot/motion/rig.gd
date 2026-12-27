class_name MotionRig
extends RefCounted
## Turns a small set of animator's controls into bone transforms. Every pose, layer and blend in motion/
## works on these controls; only this file knows about bones.
##
## Controls are Vector3s in one PackedVector3Array. Angles are degrees, in the animal's own frame.
##   HIP     hips offset from rest in metres
##   PELVIS, TORSO, HEAD   (pitch, yaw, roll): + leans forward, turns to its left, tips to its right.
##           TORSO is relative to the pelvis and shared by spine and chest. HEAD is relative to the chest,
##           or to the upright body by the MIX.x share.
##   ARM     (raise, spread, bend) from the chest: raise 0 hangs, 90 forward, 180 up; spread out to the side
##   HAND    (twist, flex, 0): twist turns the elbow so the forearm folds inward; flex curls the paw
##   LEG     (raise, spread, reach) from the pelvis: reach 1 is a straight leg
##   FOOT    (point, turn-out, 0) for a free foot
##   STEP    (x out, z, turn-out) where a planted foot likes to stand, relative to rest
##   MIX     (head steadiness 0..1, left foot on the ground, right foot on the ground)

enum {
	HIP, PELVIS, TORSO, HEAD, ARM_L, ARM_R, HAND_L, HAND_R,
	LEG_L, LEG_R, FOOT_L, FOOT_R, STEP_L, STEP_R, MIX, COUNT,
}

const ANKLE := 0.09
const BALL := 0.12
const HEEL := -0.07
## Radians a knee may swing about its leg in one tick.
const KNEE_TURN := 0.24
## From the wrist to the middle of the paw, and the room a paw takes up when pressed to a cheek.
const PAW := 0.085
const PAW_ROOM := 0.105
## Middle of the head, from its joint.
const HEAD_MIDDLE := Vector3(0.0, 0.33, 0.01)
## How gently paws start to slide round the head, as a share of its size.
const SOFT := 0.12

## Half the head's width, height and depth, without ears. Paws keep outside it.
var head_size := Vector3(0.49, 0.36, 0.43)

var hips := Transform3D.IDENTITY
var chest := Transform3D.IDENTITY
var head := Transform3D.IDENTITY
var leg_length := 0.0
var source: Skeleton3D

var _pose: Array[Transform3D]
var _bone := {}
var _hips := 0
var _spine := 0
var _chest := 0
var _head := 0
var _rest: Array[Transform3D] = []
var _spine_at: Vector3
var _chest_at: Vector3
var _head_at: Vector3
var _hips_at: Vector3
var _hip_basis: Basis
var _spine_basis: Basis
var _chest_basis: Basis
var _head_basis: Basis
var _arm: Array[Limb] = []
var _leg: Array[Limb] = []
var _riders: Array[Vector3i] = []
var _ride: Array[Transform3D] = []
## How far each paw is being held out of the head.
var _shove: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


class Limb:
	var side: float
	var joint: Vector3
	var upper: int
	var lower: int
	var end: int
	var upper_length: float
	var lower_length: float
	var upper_fit: Basis
	var lower_fit: Basis
	var end_fit: Basis
	## Set by the last solve, in skeleton space.
	var root := Vector3.ZERO
	var middle := Vector3.ZERO
	var tip := Vector3.ZERO
	var along := Vector3.DOWN
	var front := Vector3.ZERO


func _init(skeleton: Skeleton3D, pose: Array[Transform3D]) -> void:
	_pose = pose
	source = skeleton
	pose.clear()
	for bone in skeleton.get_bone_count():
		var rest := skeleton.get_bone_global_rest(bone)
		rest.basis = rest.basis.orthonormalized()
		_rest.append(rest)
		pose.append(rest)
		_bone[skeleton.get_bone_name(bone)] = bone
	_hips = _bone["hips"]
	_spine = _bone["spine"]
	_chest = _bone["chest"]
	_head = _bone["head"]
	_hips_at = _at("hips")
	_spine_at = _at("spine") - _hips_at
	_chest_at = _at("chest") - _at("spine")
	_head_at = _at("head") - _at("chest")
	_hip_basis = _rest[_hips].basis
	_spine_basis = _rest[_spine].basis
	_chest_basis = _rest[_chest].basis
	_head_basis = _rest[_head].basis
	for side: String in ["L", "R"]:
		_arm.append(_limb("upper_arm_" + side, "forearm_" + side, "hand_" + side, "chest", 1.0 if side == "L" else -1.0))
		_leg.append(_limb("thigh_" + side, "shin_" + side, "foot_" + side, "hips", 1.0 if side == "L" else -1.0))
	leg_length = _leg[0].upper_length + _leg[0].lower_length
	# Ears and tail ride along; the skin swings them.
	for bone in skeleton.get_bone_count():
		var called := skeleton.get_bone_name(bone)
		if called.begins_with("ear") or called.begins_with("tail"):
			var parent := skeleton.get_bone_parent(bone)
			_riders.append(Vector3i(bone, parent, 0))
			_ride.append(_rest[parent].affine_inverse() * _rest[bone])


func _at(bone: String) -> Vector3:
	return _rest[_bone[bone]].origin


func bone(called: String) -> int:
	return _bone[called]


func _limb(upper: String, lower: String, end: String, parent: String, side: float) -> Limb:
	var limb := Limb.new()
	limb.side = side
	limb.upper = _bone[upper]
	limb.lower = _bone[lower]
	limb.end = _bone[end]
	limb.joint = _at(upper) - _at(parent)
	limb.upper_length = _at(upper).distance_to(_at(lower))
	limb.lower_length = _at(lower).distance_to(_at(end))
	var along := (_at(end) - _at(upper)).normalized()
	limb.upper_fit = _frame((_at(lower) - _at(upper)).normalized(), Vector3.BACK).transposed() * _rest[limb.upper].basis
	limb.lower_fit = _frame((_at(end) - _at(lower)).normalized(), Vector3.BACK).transposed() * _rest[limb.lower].basis
	limb.end_fit = _frame(along, Vector3.BACK).transposed() * _rest[limb.end].basis
	if parent == "hips":
		limb.end_fit = _rest[limb.end].basis
	return limb


static func _frame(along: Vector3, front: Vector3) -> Basis:
	front = (front - along * front.dot(along)).normalized()
	return Basis(along.cross(front), along, front)


static func turn(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * (PI / 180.0))


## Hips, spine, chest, head and both arms.
func solve_body(c: PackedVector3Array) -> void:
	var at := _hips_at + c[HIP]
	var pelvis := turn(c[PELVIS])
	hips = Transform3D(pelvis, at)
	_pose[_hips] = Transform3D(pelvis * _hip_basis, at)
	var half := turn(c[TORSO] * 0.5)
	var spine := pelvis * half
	at += pelvis * _spine_at
	_pose[_spine] = Transform3D(spine * _spine_basis, at)
	var top := spine * half
	at += spine * _chest_at
	chest = Transform3D(top, at)
	_pose[_chest] = Transform3D(top * _chest_basis, at)
	at += top * _head_at
	var steady := c[MIX].x
	var look := top
	if steady > 0.001:
		look = Basis(top.get_rotation_quaternion().slerp(Quaternion.IDENTITY, minf(steady, 1.0)))
	look = look * turn(c[HEAD])
	head = Transform3D(look, at)
	_pose[_head] = Transform3D(look * _head_basis, at)
	_solve_arm(0, c[ARM_L], c[HAND_L])
	_solve_arm(1, c[ARM_R], c[HAND_R])


func _solve_arm(i: int, arm: Vector3, hand: Vector3) -> void:
	var limb := _arm[i]
	var raise := deg_to_rad(arm.x)
	var spread := deg_to_rad(arm.y)
	var flat := cos(spread)
	var along := Vector3(limb.side * sin(spread), -flat * cos(raise), flat * sin(raise))
	var front := Vector3(0.0, sin(raise), cos(raise))
	var twist := deg_to_rad(hand.x)
	front = front * cos(twist) + along.cross(front) * (sin(twist) * limb.side)
	along = chest.basis * along
	front = chest.basis * front
	var bend := deg_to_rad(arm.z)
	limb.root = chest * limb.joint
	limb.middle = limb.root + along * limb.upper_length
	_pose[limb.upper] = Transform3D(Basis(along.cross(front), along, front) * limb.upper_fit, limb.root)
	_finish_arm(limb, along, front, bend, deg_to_rad(hand.y))


func _finish_arm(limb: Limb, along: Vector3, front: Vector3, bend: float, flex: float) -> void:
	var lower := along * cos(bend) + front * sin(bend)
	var lower_front := front * cos(bend) - along * sin(bend)
	_pose[limb.lower] = Transform3D(Basis(lower.cross(lower_front), lower, lower_front) * limb.lower_fit, limb.middle)
	limb.tip = limb.middle + lower * limb.lower_length
	var paw := lower * cos(flex) + lower_front * sin(flex)
	limb.along = paw
	var back := lower_front * cos(flex) - lower * sin(flex)
	_pose[limb.end] = Transform3D(Basis(paw.cross(back), paw, back) * limb.end_fit, limb.tip)


## Pulls a paw from its hand-made place toward a point (the wrist goes there), keeping the elbow's side.
func reach(i: int, target: Vector3, weight: float, flex := 0.0) -> void:
	var limb := _arm[i]
	target = limb.tip.lerp(target, weight)
	var way := target - limb.root
	var far := clampf(way.length(), 0.1, (limb.upper_length + limb.lower_length) * 0.997)
	way = way.normalized()
	var pole := limb.middle - limb.root
	pole = pole - way * pole.dot(way)
	if pole.length_squared() < 1e-6:
		pole = Vector3.DOWN - way * way.dot(Vector3.DOWN)
	pole = pole.normalized()
	var a := limb.upper_length
	var b := limb.lower_length
	var cosine := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var sine := sqrt(1.0 - cosine * cosine)
	var along := way * cosine + pole * sine
	limb.middle = limb.root + along * a
	var lower := (limb.root + way * far - limb.middle) / b
	var front := (lower - along * lower.dot(along))
	front = -pole if front.length_squared() < 1e-6 else front.normalized()
	_pose[limb.upper] = Transform3D(Basis(along.cross(front), along, front) * limb.upper_fit, limb.root)
	_finish_arm(limb, along, front, acos(clampf(lower.dot(along), -1.0, 1.0)), flex)


## Slides a paw out of the head to the nearest cheek, leaving it alone when it is clear. `ease` is the
## share of the way to go this tick, so a paw flung past an ear is never snatched.
func clear_head(i: int, flex: float, ease: float) -> void:
	var limb := _arm[i]
	var was := limb.tip
	var room := head_size + Vector3.ONE * PAW_ROOM
	var back := head.affine_inverse()
	if _shove[i] == Vector3.ZERO and ((back * (was + limb.along * PAW) - HEAD_MIDDLE) / room).length_squared() >= (1.0 + SOFT) * (1.0 + SOFT):
		return
	var fold := _pose[limb.upper].basis * limb.upper_fit.transposed()
	var aim := was
	for again in 5:
		var spot := (back * (limb.tip + limb.along * PAW) - HEAD_MIDDLE) / room
		var far := spot.length()
		if far >= 1.0 + SOFT:
			break
		var want := 1.0
		if far > 1.0 - SOFT:
			want += (far - 1.0 + SOFT) * (far - 1.0 + SOFT) / (4.0 * SOFT)
		# Deep inside, leave by the paw's own side, so it never flips from front to back.
		var way := (spot + Vector3(limb.side * 0.9, 0.0, 0.25) * maxf(0.0, 1.0 - far)).normalized()
		aim += head.basis * ((way * want - spot) * room)
		_bring(limb, was, aim, fold.z, flex)
	_shove[i] = _shove[i].lerp(aim - was, ease)
	if aim != was or _shove[i].length_squared() > 1e-8:
		_bring(limb, was, was + _shove[i], fold.z, flex)
	else:
		_shove[i] = Vector3.ZERO


## Turns the whole arm about the shoulder until the wrist, solved at `was`, is at `target`, and folds or
## opens the elbow to fit. The elbow stays on its own side even when the arm is straight.
func _bring(limb: Limb, was: Vector3, target: Vector3, front: Vector3, flex: float) -> void:
	var a := limb.upper_length
	var b := limb.lower_length
	var way := target - limb.root
	var far := clampf(way.length(), 0.12, (a + b) * 0.998)
	way = way.normalized()
	front = Quaternion((was - limb.root).normalized(), way) * front
	var pole := (way * way.dot(front) - front).normalized()
	var cosine := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var sine := sqrt(1.0 - cosine * cosine)
	var along := way * cosine + pole * sine
	front = way * sine - pole * cosine
	limb.middle = limb.root + along * a
	_pose[limb.upper] = Transform3D(Basis(along.cross(front), along, front) * limb.upper_fit, limb.root)
	var lower := (limb.root + way * far - limb.middle) / b
	_finish_arm(limb, along, front, atan2(lower.dot(front), lower.dot(along)), flex)


func paw(i: int) -> Vector3:
	return _arm[i].tip


func hip_joint(i: int) -> Vector3:
	return hips * _leg[i].joint


## Ankle of a free leg from its LEG control.
func free_ankle(i: int, leg: Vector3) -> Vector3:
	var limb := _leg[i]
	var raise := deg_to_rad(leg.x)
	var spread := deg_to_rad(leg.y)
	var flat := cos(spread)
	var along := Vector3(limb.side * sin(spread), -flat * cos(raise), flat * sin(raise))
	return hips * (limb.joint + along * (leg.z * leg_length))


## Two-bone IK. `toe_side` is the foot's own left, so knees follow the toes. Returns the free-foot turn.
func solve_leg(i: int, ankle: Vector3, toe_side: Vector3) -> Basis:
	var limb := _leg[i]
	var root := hips * limb.joint
	var way := ankle - root
	var far := clampf(way.length(), 0.09, leg_length * 0.998)
	way = way.normalized()
	var across := hips.basis.x + toe_side * 0.7
	var front := way.cross(across)
	front = hips.basis.z if front.length_squared() < 1e-5 else front.normalized()
	# The knee swings round the leg at a limited rate, so it can never flip.
	var was := limb.front - way * way.dot(limb.front)
	if was.length_squared() > 0.05:
		was = was.normalized()
		var off := atan2(was.cross(front).dot(way), was.dot(front))
		front = was.rotated(way, clampf(off * 0.4, -KNEE_TURN, KNEE_TURN))
	limb.front = front
	var a := limb.upper_length
	var b := limb.lower_length
	var cosine := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var sine := sqrt(1.0 - cosine * cosine)
	var along := way * cosine + front * sine
	var knee := root + along * a
	var side := front * cosine - way * sine
	_pose[limb.upper] = Transform3D(Basis(along.cross(side), along, side) * limb.upper_fit, root)
	limb.root = root
	limb.middle = knee
	limb.tip = root + way * far
	var lower := (limb.tip - knee) / b
	var lower_front := lower.cross(front.cross(way))
	var shin := Basis(lower.cross(lower_front), lower, lower_front)
	_pose[limb.lower] = Transform3D(shin * limb.lower_fit, knee)
	# A relaxed foot sits square to the shin: undo the straight-down rest direction.
	return Basis(-shin.x, -shin.y, shin.z)


func set_foot(i: int, facing: Basis) -> void:
	var limb := _leg[i]
	_pose[limb.end] = Transform3D(facing * limb.end_fit, limb.tip)


func ankle_of(i: int) -> Vector3:
	return _leg[i].tip


func solve_riders() -> void:
	for i in _riders.size():
		var rider := _riders[i]
		_pose[rider.x] = _pose[rider.y] * _ride[i]
