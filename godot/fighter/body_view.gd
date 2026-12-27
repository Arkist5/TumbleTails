class_name BodyView
extends RefCounted
## Draws the skeleton from the bodies, between physics ticks so it is smooth on any screen.
## Ears and tail belong to the skin and are left alone.

var _skin: AnimalSkin
var _skeleton: Skeleton3D
var _body: Ragdoll
var _bone: PackedInt32Array = []
var _hips_rest := Transform3D.IDENTITY
var _spine := -1
var _spine_rest := Transform3D.IDENTITY
var _tips: PackedInt32Array = []
var _tip_parts: PackedInt32Array = []
var _tip_rest: Array[Quaternion] = []
var _springs: Array[SkeletonModifier3D] = []
var _seat := 0
var _level := 0


func _init(skin: AnimalSkin, body: Ragdoll, seat: int) -> void:
	_seat = seat
	_skin = skin
	_body = body
	_skeleton = skin.skeleton
	skin.top_level = true
	skin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# The bones are written once per drawn frame, so that is when ears and tail have something to follow.
	_skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
	for child in _skeleton.get_children():
		if child is SkeletonModifier3D:
			_springs.append(child)
	for bone in Ragdoll.BONES:
		_bone.append(_skeleton.find_bone(bone))
	_hips_rest = _skeleton.get_bone_global_rest(_skeleton.get_bone_parent(_bone[Ragdoll.HIPS])).affine_inverse()
	_spine = _skeleton.find_bone(&"spine")
	_spine_rest = _skeleton.get_bone_rest(_spine)
	var ends := {&"hand_L": Ragdoll.PAW_L, &"hand_R": Ragdoll.PAW_R, &"foot_L": Ragdoll.FOOT_L, &"foot_R": Ragdoll.FOOT_R}
	for bone: StringName in ends:
		_tips.append(_skeleton.find_bone(bone))
		_tip_parts.append(ends[bone])
		_tip_rest.append(_skeleton.get_bone_rest(_tips[-1]).basis.get_rotation_quaternion())


func draw(yaw: float, pose: Array[Transform3D], muscle: float) -> void:
	if Overload.level > 0 or _level > 0:
		_spare()
	var skeleton := _skeleton
	var hips := _body.bone_now(Ragdoll.HIPS)
	var place := Transform3D(Basis(Vector3.UP, yaw), hips.origin - Vector3.UP * 0.5)
	_skin.global_transform = place
	var back := skeleton.global_transform.affine_inverse()
	# Only turns matter from the chest outward, so the limbs never leave the world's space.
	var turns: Array[Quaternion] = []
	for part in Ragdoll.COUNT:
		turns.append(_body.turn_now(part))
	hips = back * hips
	var chest := back * _body.bone_now(Ragdoll.CHEST)
	_write(_bone[0], _hips_rest * hips)
	var middle := hips.basis.get_rotation_quaternion().slerp(chest.basis.get_rotation_quaternion(), 0.5)
	var spine := Transform3D(Basis(middle), hips * _spine_rest.origin)
	skeleton.set_bone_pose_rotation(_spine, (hips.basis.inverse() * spine.basis).get_rotation_quaternion())
	_write(_bone[1], spine.affine_inverse() * chest)
	for part in range(2, Ragdoll.COUNT):
		skeleton.set_bone_pose_rotation(_bone[part], turns[Ragdoll.PARENT[part]].inverse() * turns[part])
	for i in _tips.size():
		var bone := _tips[i]
		if muscle <= 0.0:
			skeleton.set_bone_pose_rotation(bone, _tip_rest[i])
			continue
		var want := (pose[_bone[_tip_parts[i]]].basis.inverse() * pose[bone].basis).get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(bone, _tip_rest[i].slerp(want, muscle) if muscle < 1.0 else want)


## Under load the animals take turns at moving their faces, and at the worst ears and tails keep still.
func _spare() -> void:
	_level = Overload.level
	if (Engine.get_process_frames() + _seat) % (_level + 1) != 0:
		_skin.defer_details()
	for spring in _springs:
		spring.active = _level < Overload.MOST


func _write(bone: int, local: Transform3D) -> void:
	_skeleton.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())
	_skeleton.set_bone_pose_position(bone, local.origin)
