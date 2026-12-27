class_name MotionFeed
extends RefCounted
## Tells Motion what it cannot see for itself: the ground under each foot, what the paws are doing,
## edges nearby and how the body lies.

const LOOK_EVERY := 12
const EDGE := 0.34
## Roughly one stride's warning. A stair or a step down is fine.
const PEEK := 0.19
const DROP := 1.65
## A foot due to land this close to where the ground was felt goes by the same answer.
const NEAR := 0.02

var inputs: MotionInputs

var _f: Fighter
var _skeleton: Skeleton3D
var _next_look := 0
var _placed := false
var _rival: Fighter
var _part_of: PackedInt32Array = []
var _paws_busy := true
## Where each foot last felt for the ground, and for how many more poses that answer will do.
var _felt: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _felt_for: Array[int] = [0, 0]


func _init(fighter: Fighter) -> void:
	_f = fighter
	_skeleton = fighter.skin.skeleton
	inputs = fighter.motion.inputs
	inputs.has_frame = true
	inputs.knows_buttons = true
	_next_look = randi() % LOOK_EVERY
	for bone in _skeleton.get_bone_count():
		_part_of.append(Ragdoll.BONES.find(_skeleton.get_bone_name(bone)))


## The bodies still occupy their old world coordinates during spawn. Look
## for a rival on the next turn, after all the teleports are done.
func forget_spot() -> void:
	_rival = null
	# There are no stale poses on a fighter's first entrance. Keep the
	# staggered scan from _init so the whole lineup doesn't look at once.
	if _placed:
		_next_look = maxi(2, _next_look)
	_placed = true
	inputs.look_at = MotionInputs.NOWHERE
	inputs.edge = Vector3.ZERO
	inputs.at_speed = false


## `at` and `yaw` are where the driver will be when the pose is due, `ticks` how long since the last one.
func fill(at: Vector3, yaw: float, ticks: int) -> void:
	var driver := _f.driver
	# Motion smooths stairs itself.
	driver.rise = 0.0
	inputs.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	inputs.facing = yaw
	inputs.floor_velocity = driver.ride
	inputs.ground_normal = driver.normal if driver.grounded else Vector3.UP
	_read_paws()
	_feel_for_feet()
	inputs.ledge = _f.ledge.lip() if _f.state == Fighter.State.HANGING and not _f.grip.clinging else MotionInputs.NOWHERE
	inputs.dizzy = _f.hurt.groggy
	_next_look -= ticks
	if _next_look <= 0:
		_next_look = LOOK_EVERY
		_rival = _nearest()
		inputs.edge = _edge()
	var looking := is_instance_valid(_rival) and _rival.state != Fighter.State.OUT
	inputs.look_at = _rival.body.bodies[Ragdoll.HEAD].global_position if looking else MotionInputs.NOWHERE


func _read_paws() -> void:
	var grip := _f.grip
	var strikes := _f.strikes
	var caught := _f.state == Fighter.State.SNARED
	var busy := caught or strikes.guarding or strikes.windup > 0.0 or not grip.is_idle() or grip.holder != null
	if not busy and not _paws_busy:
		return
	_paws_busy = busy
	inputs.guarding = _f.strikes.guarding
	inputs.holding = grip.is_busy()
	inputs.reaching = grip.is_reaching()
	inputs.carry = grip.carry()
	inputs.burden = 1.0 if grip.prey else clampf(grip.prop.mass / 20.0, 0.0, 1.0) if grip.prop else 0.0
	inputs.charge = _f.charge()
	inputs.charge_side = -_f.strikes.side
	inputs.struggle = (1. if _f.is_held(Fighter.JUMP) else .61) if caught else 0.35 + 0.65 * grip.fight()


func _feel_for_feet() -> void:
	if not _f.driver.grounded:
		inputs.foot_hit[0] = false
		inputs.foot_hit[1] = false
		_felt_for[0] = 0
		_felt_for[1] = 0
		return
	var still := _f.driver.ride == Vector3.ZERO
	for i in 2:
		var at := _f.motion.probe[i]
		_felt_for[i] -= 1
		if still and _felt_for[i] > 0 and at.distance_squared_to(_felt[i]) < NEAR * NEAR:
			continue
		_felt[i] = at
		_felt_for[i] = 8
		var hit := _f.driver.look(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.6)
		inputs.foot_hit[i] = not hit.is_empty()
		if hit:
			inputs.foot_point[i] = hit.position
			inputs.foot_normal[i] = hit.normal


## Look one stride ahead while running. A parapet between the animal and
## the abyss is safe. When standing still, feel all the way round instead.
func _edge() -> Vector3:
	var driver := _f.driver
	inputs.at_speed = false
	if not driver.grounded or inputs.water > 0.2:
		return Vector3.ZERO
	var travel := Vector3(driver.flow.x, 0.0, driver.flow.z)
	if travel.length_squared() > 1.0:
		var lead := travel.normalized()
		var ahead := driver.global_position + lead * clampf(travel.length() * PEEK, EDGE, 1.45)
		if driver.look(ahead + Vector3.UP * 0.45, ahead + Vector3.DOWN * DROP):
			return Vector3.ZERO
		var waist := Vector3.UP * 0.58
		if driver.look(driver.global_position + waist, ahead + waist):
			return Vector3.ZERO
		inputs.at_speed = true
		return lead
	var open := Vector3.ZERO
	for i in 8:
		var way := Vector3.BACK.rotated(Vector3.UP, i * TAU / 8.0)
		var at := driver.global_position + way * EDGE
		if driver.look(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.9).is_empty():
			open += way
	return (open / 2.4).limit_length(1.0)


func _nearest() -> Fighter:
	var best: Fighter
	var least := MotionWits.NEAR * MotionWits.NEAR
	var eye := _f.center() + Vector3.UP * 0.35
	var forward := _f.forward()
	for other in Fighter.all:
		if other == _f or other.state == Fighter.State.OUT or _f.is_ally(other):
			continue
		var gap := other.center() + Vector3.UP * 0.35 - eye
		if gap.length_squared() < least and gap.dot(forward) > -0.2 and _f.driver.look(eye, eye + gap).is_empty():
			least = gap.length_squared()
			best = other
	return best


## Where every bone of the limp body is. Only the last limp pose matters, for a get-up to start from,
## so it is worked out once here instead of through `inputs.actual` every tick.
func show_lying() -> void:
	var pose := _f.motion.pose
	var back := _f.motion.frame.affine_inverse()
	for bone in _skeleton.get_bone_count():
		var part := _part_of[bone]
		if part >= 0:
			pose[bone] = back * _f.body.bone_at(part)
	for bone in _skeleton.get_bone_count():
		if _part_of[bone] < 0:
			var up := _skeleton.get_bone_parent(bone)
			pose[bone] = pose[up] * _skeleton.get_bone_rest(bone) if up >= 0 else Transform3D.IDENTITY
