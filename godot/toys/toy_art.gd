class_name ToyArt
## The models and materials all toys share. Loaded once.

static var _meshes := {}
static var _paint: ShaderMaterial
static var _soap: ShaderMaterial
static var _film: ShaderMaterial


static func warm() -> void:
	if not _meshes.is_empty():
		return
	for file in ["res://toys/meshes/toys.glb", "res://clouds/meshes/clouds.glb"]:
		var scene: Node = (load(file) as PackedScene).instantiate()
		for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[StringName(part.name)] = part.mesh
		scene.free()
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://toys/toy.gdshader")
	_soap = ShaderMaterial.new()
	_soap.shader = load("res://toys/bubble.gdshader")
	_film = _soap.duplicate()
	_film.set_shader_parameter(&"film", true)


static func names() -> Array:
	warm()
	return _meshes.keys()


static func part(called: StringName, at := Vector3.ZERO) -> MeshInstance3D:
	warm()
	var node := _node(_meshes[called], _paint)
	node.name = called
	node.position = at
	return node


static func soap_ball(radius: float) -> MeshInstance3D:
	warm()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	var node := _node(ball, _soap)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## The skin of soap in the wand's ring.
static func soap_film(radius: float) -> MeshInstance3D:
	warm()
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * radius * 1.5
	disc.subdivide_width = 6
	disc.subdivide_depth = 6
	var node := _node(disc, _film)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _node(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node
