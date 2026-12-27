class_name Anatomy
## Finds bones on any fighter without knowing how it is built. Falls back to the chest.

static var _skeletons: Dictionary[int, Skeleton3D] = {}


static func skeleton(fighter: Fighter) -> Skeleton3D:
	var id := fighter.get_instance_id()
	if not _skeletons.has(id) or not is_instance_valid(_skeletons[id]):
		var found := fighter.find_children("*", "Skeleton3D", true, false)
		if found.is_empty():
			return null
		_skeletons[id] = found[0]
	return _skeletons[id]


static func at(fighter: Fighter, bone: StringName) -> Vector3:
	var bones := skeleton(fighter)
	var index := bones.find_bone(bone) if bones else -1
	return bones.global_transform * bones.get_bone_global_pose(index).origin if index >= 0 else fighter.center()


static func head(fighter: Fighter) -> Vector3:
	return at(fighter, &"head") + Vector3.UP * 0.3 if skeleton(fighter) else fighter.center() + Vector3.UP * 0.75


static func meshes(fighter: Fighter) -> Array[MeshInstance3D]:
	var bones := skeleton(fighter)
	var all: Array[MeshInstance3D] = []
	if bones:
		for node: MeshInstance3D in bones.find_children("*", "MeshInstance3D", true, false):
			if node.skin or node.get_parent() == bones:
				all.append(node)
	return all
