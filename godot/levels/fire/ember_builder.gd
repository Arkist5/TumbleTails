class_name EmberBuilder
## Puts the forge together: collision from the layout, art from the GLB when it is there.

const ART := "res://levels/fire/meshes/ember.glb"


static func build(arena: Ember) -> void:
	EmberProp.add_kinds()
	var art := load_art()
	var data := arena.map.data
	for chunk: Dictionary in data.chunks:
		var poly := RuinsMap.points(chunk.poly)
		var flat := RuinsMap._middle(poly)
		var middle := Vector3(flat.x, chunk.y, flat.y)
		var bottom: float = chunk.y - 0.35 if chunk.id == "catwalk" else minf(chunk.y - 1.5, -2.4)
		var shapes: Array[Shape3D] = [RuinsStone.prism(poly, middle, func(_p: Vector2) -> float: return chunk.y, bottom)]
		for block: Dictionary in data.blocks:
			if block.chunk == chunk.id:
				shapes.append(RuinsStone.prism(RuinsMap.block_poly(block), middle, func(_p: Vector2) -> float: return block.y + block.size[1], block.y - 0.2))
		for rail: Dictionary in data.rails:
			if rail.chunk == chunk.id:
				shapes.append(RuinsStone.prism(RuinsMap.block_poly(rail), middle, func(_p: Vector2) -> float: return rail.y + rail.size[1], rail.y - 0.2))
		var look := Node3D.new()
		if not _place(look, art, chunk.id, -middle):
			for shape in shapes:
				_plain(look, shape)
		var stone := RuinsStone.new()
		var pieces: Array[Node3D] = [look]
		stone.setup(chunk.id, middle, Vector3(middle.x, 0, middle.z), shapes, pieces)
		stone._sink = 6.0
		arena.add_child(stone)
		arena.stones[StringName(chunk.id)] = stone
	arena.grates = EmberGrates.new()
	arena.grates.name = "Grates"
	arena.add_child(arena.grates)
	arena.grates.setup(arena)
	arena.hammer = EmberHammer.new()
	arena.hammer.name = "Hammer"
	arena.add_child(arena.hammer)
	arena.hammer.setup(arena, piece(art, "hammer", BoxMesh.new()))
	for entry: Dictionary in data.levers:
		var lever := EmberLever.new()
		lever.setup(arena, entry)
		arena.add_child(lever)
		arena.levers.append(lever)
	for entry: Array in data.crusts:
		var crust := EmberCrust.new()
		var disc := CylinderMesh.new()
		disc.height = 0.3
		disc.top_radius = 1.0
		disc.bottom_radius = 0.9
		var skin := piece(art, "crust", disc)
		skin.scale = Vector3(entry[2], 1.0, entry[2])
		skin.rotation.y = entry[0] * 2.1
		crust.setup(arena, Vector2(entry[0], entry[1]), entry[2], skin)
		arena.add_child(crust)
		arena.crusts.append(crust)
	_add_props(arena, art)
	arena.look.dress(art)


static func load_art() -> Dictionary:
	var out := {}
	if ResourceLoader.exists(ART):
		var scene: Node = (load(ART) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			out[String(node.name)] = node.mesh
		scene.free()
	# The pot and its shards are the ruins' own.
	var ruins: Node = (load(RuinsBuilder.ART) as PackedScene).instantiate()
	for node: MeshInstance3D in ruins.find_children("*", "MeshInstance3D", true, false):
		if node.name == "pot" or String(node.name).begins_with("shard"):
			out[String(node.name)] = node.mesh
	ruins.free()
	return out


static func piece(art: Dictionary, key: String, spare: Mesh) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = key
	mesh.mesh = art.get(key, spare)
	mesh.material_override = EmberLook.material_for(key)
	return mesh


## Every mesh named id or id__something, modelled in place.
static func _place(holder: Node3D, art: Dictionary, id: String, offset: Vector3) -> bool:
	var found := false
	for key: String in art:
		if key == id or key.begins_with(id + "__"):
			var mesh := piece(art, key, null)
			mesh.position = offset
			holder.add_child(mesh)
			found = true
	return found


static func _plain(holder: Node3D, shape: Shape3D) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape.get_debug_mesh()
	var faces := (shape as ConvexPolygonShape3D).points
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := faces.size() / 2
	for i in count:
		var a := faces[i * 2]
		var b := faces[(i + 1) % count * 2]
		for p: Vector3 in [faces[0], a, b, a, faces[i * 2 + 1], b, b, faces[i * 2 + 1], faces[(i + 1) % count * 2 + 1]]:
			solid.add_vertex(p)
	solid.generate_normals()
	mesh.mesh = solid.commit()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.3, 0.32, 0.4)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = paint
	holder.add_child(mesh)


static func _add_props(arena: Ember, art: Dictionary) -> void:
	var shards: Array[Mesh] = []
	for key: String in art:
		if key.begins_with("shard"):
			shards.append(art[key])
	var none: Array[Mesh] = []
	for entry: Dictionary in arena.map.data.props:
		var kind: String = entry.kind
		var prop := EmberProp.new()
		var spare := SphereMesh.new()
		spare.radius = 0.34
		spare.height = 0.68
		var skin := piece(art, kind, spare)
		var at := Vector3(entry.at[0], entry.at[1] + 0.02, entry.at[2])
		if kind == "coal":
			at.y += 0.36
		prop.name = "%s%d" % [kind.capitalize(), arena.props.size()]
		prop.setup(kind, Transform3D(Basis(Vector3.UP, at.x), at), _prop_shapes(kind), skin, shards if kind == "pot" else none, skin.material_override)
		arena.add_child(prop)
		arena.props.append(prop)


static func _prop_shapes(kind: String) -> Array:
	if kind == "coal":
		var ball := SphereShape3D.new()
		ball.radius = 0.36
		return [[ball, Transform3D.IDENTITY]]
	var can := CylinderShape3D.new()
	can.radius = 0.36 if kind == "barrel" else 0.3
	can.height = 0.94 if kind == "barrel" else 0.72
	return [[can, Transform3D(Basis.IDENTITY, Vector3(0, can.height / 2.0, 0))]]
