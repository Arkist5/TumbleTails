class_name TideBuilder
## Puts the temple together: collision from the layout, art from the GLB, plain shapes where art is missing.

const ART := "res://levels/water/meshes/water.glb"


static func build(arena: TideTemple) -> void:
	RuinsProp.KINDS[&"urn"] = {mass = 7.0, hurt = 0.95, breaks = 5.2, sound = &"pot"}
	RuinsProp.KINDS["urn"] = RuinsProp.KINDS[&"urn"]
	RuinsProp.KINDS["float"] = {mass = 5.0, hurt = 0.8, breaks = INF, sound = &"ball_bounce"}
	var art := _load_art()
	var data := arena.map.data
	for chunk: Dictionary in data.chunks:
		var poly := RuinsMap.points(chunk.poly)
		var flat := RuinsMap._middle(poly)
		var middle := Vector3(flat.x, chunk.y, flat.y)
		var shapes: Array[Shape3D] = [RuinsStone.prism(poly, middle, func(_p: Vector2) -> float: return chunk.y, -3.2)]
		for block: Dictionary in data.blocks:
			if block.chunk == chunk.id:
				shapes.append(RuinsStone.prism(RuinsMap.block_poly(block), middle, func(_p: Vector2) -> float: return block.y + block.size[1], block.y - 0.2))
		_add_stone(arena, art, chunk.id, middle, shapes)
	for ramp: Dictionary in data.ramps:
		for s in arena.map.surfaces:
			if s.id == ramp.id:
				var middle := Vector3(s.middle.x, s.height(s.middle), s.middle.y)
				_add_stone(arena, art, ramp.id, middle, [RuinsStone.prism(s.poly, middle, s.height, -3.2)])
	_add_props(arena, art)
	arena.look.dress(art)


static func _load_art() -> Dictionary:
	var out := {}
	if not ResourceLoader.exists(ART):
		return out
	var scene: Node = (load(ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		out[String(node.name)] = node.mesh
	scene.free()
	return out


static func _add_stone(arena: TideTemple, art: Dictionary, id: StringName, middle: Vector3, shapes: Array[Shape3D]) -> void:
	var holder := Node3D.new()
	for key: String in art:
		if key == String(id) or key.begins_with(String(id) + "__"):
			holder.add_child(_mesh(art[key], TideLook.material_for(key), -middle))
	if holder.get_child_count() == 0:
		for shape in shapes:
			holder.add_child(_mesh(shape.get_debug_mesh(), TideLook.material_for("plain"), Vector3.ZERO))
			var box := MeshInstance3D.new()
			box.mesh = _solid(shape as ConvexPolygonShape3D)
			box.material_override = TideLook.material_for("plain")
			holder.add_child(box)
	var stone := RuinsStone.new()
	stone.setup(id, middle, Vector3(middle.x, 0, middle.z), shapes, [holder])
	arena.add_child(stone)
	arena.stones[id] = stone


## A plain body for a prism, so the level can be played before it is modelled.
static func _solid(shape: ConvexPolygonShape3D) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := shape.points.size() / 2
	for i in range(1, count - 1):
		for k: int in [0, i, i + 1]:
			tool.add_vertex(shape.points[k * 2])
	for i in count:
		var j := (i + 1) % count
		for k: int in [i * 2, i * 2 + 1, j * 2, j * 2, i * 2 + 1, j * 2 + 1]:
			tool.add_vertex(shape.points[k])
	tool.generate_normals()
	return tool.commit()


static func _mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = material
	out.position = at
	return out


static func _plain(kind: String) -> Mesh:
	if kind == "float":
		var ball := SphereMesh.new()
		ball.radius = 0.48
		ball.height = 0.96
		return ball
	var box := BoxMesh.new()
	box.size = {raft = Vector3(2.3, 0.26, 2.3), frog = Vector3(1.4, 1.3, 1.4)}.get(kind, Vector3(0.5, 0.7, 0.5))
	return box


static func _add_props(arena: TideTemple, art: Dictionary) -> void:
	var shards: Array[Mesh] = []
	for key: String in art:
		if key.begins_with("shard"):
			shards.append(art[key])
	var none: Array[Mesh] = []
	for entry: Dictionary in arena.map.data.props:
		var kind: String = entry.kind
		var prop := RuinsProp.new()
		var shape: Shape3D
		var at := Vector3(entry.at[0], entry.at[1] + 0.02, entry.at[2])
		var offset := Vector3.ZERO
		if kind == "float":
			shape = SphereShape3D.new()
			shape.radius = 0.48
			at.y += 0.48
		else:
			shape = CylinderShape3D.new()
			shape.radius = 0.3
			shape.height = 0.72
			offset.y = 0.36
		var body := _mesh(art.get(kind, _plain(kind)), TideLook.material_for(kind), Vector3.ZERO)
		prop.name = "%s%d" % [kind.capitalize(), arena.props.size()]
		prop.setup(kind, Transform3D(Basis(Vector3.UP, at.x), at), [[shape, Transform3D(Basis.IDENTITY, offset)]], body, shards if kind == "urn" else none, body.material_override)
		if kind == "float":
			prop.physics_material_override.bounce = 0.75
		arena.add_child(prop)
		arena.props.append(prop)
	for i in arena.map.data.rafts.size():
		var spot: Array = arena.map.data.rafts[i]
		var raft := TideRaft.new()
		raft.name = "Raft%d" % i
		raft.setup(Transform3D(Basis(Vector3.UP, spot[2]), Vector3(spot[0], 0.14, spot[1])), _mesh(art.get("raft", _plain("raft")), TideLook.material_for("raft"), Vector3.ZERO))
		arena.add_child(raft)
		arena.rafts.append(raft)
	for i in arena.map.data.frogs.size():
		var entry: Dictionary = arena.map.data.frogs[i]
		var at := Vector3(entry.at[0], entry.at[1], entry.at[2])
		var frog := TideFrog.new()
		frog.name = "Frog%d" % i
		frog.map = arena.map
		frog.sea = arena.sea
		frog.look = arena.look
		var jet := _mesh(TideLook.tube(), TideLook.material_for("jet"), Vector3.ZERO)
		jet.custom_aabb = AABB(Vector3(-2, -8, -1), Vector3(4, 10, 20))
		frog.setup(Transform3D(Basis(Vector3.UP, entry.yaw), at), _mesh(art.get("frog", _plain("frog")), TideLook.material_for("frog"), Vector3.ZERO), _stone_under(arena, at), jet)
		arena.add_child(frog)
		arena.frogs.append(frog)


static func _stone_under(arena: TideTemple, at: Vector3) -> RuinsStone:
	return arena.stones[arena.map.surfaces[arena.map.surface_under(at)].chunk]
