class_name Anatomy
## Bone positions on a fighter or a menu stand-in. Falls back to the chest.


## The skin owns these bones for exactly as long as we need them.
static func skeleton(fighter: Fighter) -> Skeleton3D:
	return fighter.skin.skeleton if is_instance_valid(fighter.skin) else null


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
