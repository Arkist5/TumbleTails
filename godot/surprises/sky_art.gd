class_name SkyArt
## The models of the surprises, in the paint all toys share. Loaded once.

static var _meshes := {}


static func names() -> Array:
	if _meshes.is_empty():
		var scene: Node = (load("res://surprises/meshes/surprises.glb") as PackedScene).instantiate()
		for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[StringName(part.name)] = part.mesh
		scene.free()
	return _meshes.keys()


static func part(called: StringName) -> MeshInstance3D:
	names()
	# Any toy part brings the paint along.
	var node := ToyArt.part(&"fish")
	node.mesh = _meshes[called]
	node.name = called
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	return node


## The same, for the big ones that can stand in front of a whole animal.
static func big(called: StringName) -> MeshInstance3D:
	var node := part(called)
	node.set_instance_shader_parameter(&"melts", 1.0)
	return node


## The ring on the floor that closes in on where something comes down.
static func mark(tint: Color, wide: float) -> MeshInstance3D:
	var ring := ToyChute.make_mark()
	ring.top_level = true
	ring.scale = Vector3.ONE * wide
	ring.set_instance_shader_parameter(&"tint", tint)
	ring.set_instance_shader_parameter(&"close", 0.0)
	return ring


static func lay(ring: MeshInstance3D, at: Vector3, normal: Vector3, wide: float) -> void:
	var side := normal.cross(Vector3.BACK).normalized()
	ring.global_transform = Transform3D(Basis(side, normal, side.cross(normal)).scaled_local(Vector3.ONE * wide), at + normal * 0.05)
