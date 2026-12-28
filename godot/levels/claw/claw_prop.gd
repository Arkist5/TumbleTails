class_name ClawProp
extends RuinsProp
## Prizes to throw: capsules with a toy inside, beach balls and stuffed bears.

const MORE := {
	capsule = {mass = 9.0, hurt = 1.05, breaks = INF, sound = &"prize_knock"},
	beach = {mass = 4.0, hurt = 0.75, breaks = INF, sound = &"prize_bounce"},
	bear = {mass = 11.0, hurt = 1.0, breaks = INF, sound = &"plush"},
}


static func teach() -> void:
	RuinsProp.KINDS.merge(MORE)


func setup(what: String, at: Transform3D, shapes: Array, art: Node3D, shard_meshes: Array[Mesh], material: Material) -> void:
	super(what, at, shapes, art, shard_meshes, material)
	if kind == "beach":
		physics_material_override.bounce = 0.62
		angular_damp = 0.3
