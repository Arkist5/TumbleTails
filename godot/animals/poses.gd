class_name Poses
## Hard poses for judging the skins: what fights and knockouts will do to them.

const ALL := {
	rest = {},
	idle = {upper_arm_L = Vector3(0, -12, -34), upper_arm_R = Vector3(0, 12, 34), forearm_L = Vector3(0, -28, 0), forearm_R = Vector3(0, 28, 0)},
	cheer = {upper_arm_L = Vector3(0, 0, 100), upper_arm_R = Vector3(0, 0, -100), forearm_L = Vector3(0, 0, 18), forearm_R = Vector3(0, 0, -18), head = Vector3(-10, 0, 0)},
	fold = {spine = Vector3(38, 0, 0), chest = Vector3(38, 0, 0), head = Vector3(32, 0, 0), thigh_L = Vector3(-105, 0, 0), thigh_R = Vector3(-105, 0, 0),
		shin_L = Vector3(100, 0, 0), shin_R = Vector3(100, 0, 0), upper_arm_L = Vector3(0, -80, -10), upper_arm_R = Vector3(0, 80, 10), forearm_L = Vector3(0, -80, 0), forearm_R = Vector3(0, 80, 0)},
	splay = {thigh_L = Vector3(-20, 0, 65), thigh_R = Vector3(25, 0, -65), shin_L = Vector3(40, 0, 0), shin_R = Vector3(70, 0, 0), upper_arm_L = Vector3(0, 40, 55),
		upper_arm_R = Vector3(0, -30, -80), forearm_L = Vector3(0, -95, 0), forearm_R = Vector3(0, 110, 0), spine = Vector3(-15, 15, 10), chest = Vector3(-15, 15, 10), head = Vector3(-20, 30, 20)},
	punch = {chest = Vector3(8, 32, 0), spine = Vector3(4, 16, 0), head = Vector3(0, -40, 0), upper_arm_R = Vector3(0, 50, -32), forearm_R = Vector3(0, 8, 0),
		upper_arm_L = Vector3(0, -40, -30), forearm_L = Vector3(0, -110, 0), thigh_L = Vector3(-30, 0, 0), shin_L = Vector3(35, 0, 0), thigh_R = Vector3(25, 0, 0), shin_R = Vector3(20, 0, 0)},
	sit = {thigh_L = Vector3(-88, 0, 16), thigh_R = Vector3(-88, 0, -16), upper_arm_L = Vector3(0, -30, -45), upper_arm_R = Vector3(0, 30, 45), forearm_L = Vector3(0, -30, 0), forearm_R = Vector3(0, 30, 0), hips = Vector3(-6, 0, 0)},
}


## Turns are in degrees about the animal's own right-handed axes, on top of the rest pose.
static func strike(skeleton: Skeleton3D, pose: Dictionary, share := 1.0) -> void:
	for bone in skeleton.get_bone_count():
		var turn: Vector3 = pose.get(skeleton.get_bone_name(bone), Vector3.ZERO) * share
		var parent := skeleton.get_bone_parent(bone)
		var above := skeleton.get_bone_global_rest(parent).basis if parent >= 0 else Basis.IDENTITY
		var spin := Basis.from_euler(turn * PI / 180.0)
		skeleton.set_bone_pose_rotation(bone, (above.inverse() * spin * above * skeleton.get_bone_rest(bone).basis).get_rotation_quaternion())
		skeleton.set_bone_pose_position(bone, skeleton.get_bone_rest(bone).origin)
