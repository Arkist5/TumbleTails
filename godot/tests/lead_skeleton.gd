extends SceneTree
## The shared skeleton has the agreed bones, faces +Z and has its left on +X.


func _initialize() -> void:
	var skin := AnimalSkin.make(0)
	var skeleton := skin.skeleton
	var ok := true
	for bone in ["root", "hips", "spine", "chest", "head", "ear_L1", "ear_R2", "upper_arm_L", "forearm_R", "hand_L", "thigh_R", "shin_L", "foot_R", "tail3"]:
		if skeleton.find_bone(bone) < 0:
			ok = false
			printerr("missing bone ", bone)
	var left := skeleton.get_bone_global_rest(skeleton.find_bone("hand_L")).origin
	var tail := skeleton.get_bone_global_rest(skeleton.find_bone("tail2")).origin
	print("hand_L ", left, " tail2 ", tail, " bones ", skeleton.get_bone_count())
	if left.x < 0.5 or tail.z > -0.3:
		ok = false
		printerr("skeleton faces the wrong way")
	skin.free()
	quit(0 if ok else 1)
