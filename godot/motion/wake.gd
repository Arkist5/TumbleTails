class_name MotionWake
extends RefCounted
## Carries the real, tangled lying pose into a get-up: starts exactly there and melts into the move.

const SECONDS := 0.34

var _bones := PackedInt32Array()
var _parents := PackedInt32Array()
var _hips := 0
var _turn: Array[Quaternion] = []
var _shift := Vector3.ZERO
var _left := 0.0
var _started := false
var _from: Array[Transform3D] = []


func setup(skeleton: Skeleton3D) -> void:
	_bones.clear()
	_parents.clear()
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone) == "root":
			continue
		_bones.append(bone)
		_parents.append(skeleton.get_bone_parent(bone))
	_hips = skeleton.find_bone("hips")


## `lying` is the last pose, `frame` the space it was in.
func start(lying: Array[Transform3D], frame: Transform3D) -> void:
	_from.clear()
	for at in lying:
		_from.append(frame * at)
	_left = SECONDS
	_started = false


func cancel() -> void:
	_left = 0.0
	_from.clear()


func blend(pose: Array[Transform3D], frame: Transform3D, delta: float) -> void:
	if _left <= 0.0:
		return
	if not _started:
		_started = true
		_turn.resize(_bones.size())
		var back := frame.affine_inverse()
		for i in _bones.size():
			var bone := _bones[i]
			var was := (back * _from[bone]).basis
			var now := pose[bone].basis
			if bone != _hips:
				was = (back * _from[_parents[i]]).basis.inverse() * was
				now = pose[_parents[i]].basis.inverse() * now
			_turn[i] = was.get_rotation_quaternion() * now.get_rotation_quaternion().inverse()
		_shift = back * _from[_hips].origin - pose[_hips].origin
	else:
		_left -= delta
	var k := clampf(_left / SECONDS, 0.0, 1.0)
	k = k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
	if k <= 0.0:
		return
	# Every bone's local turn is needed before any parent moves.
	var locals: Array[Transform3D] = []
	for i in _bones.size():
		locals.append(pose[_bones[i]] if _bones[i] == _hips else pose[_parents[i]].affine_inverse() * pose[_bones[i]])
	for i in _bones.size():
		var bone := _bones[i]
		var local := locals[i]
		local.basis = Basis(Quaternion.IDENTITY.slerp(_turn[i], k) * local.basis.get_rotation_quaternion())
		if bone == _hips:
			local.origin += _shift * k
			pose[bone] = local
		else:
			pose[bone] = pose[_parents[i]] * local
