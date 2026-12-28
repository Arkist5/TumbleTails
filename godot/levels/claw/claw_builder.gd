class_name ClawBuilder
## Puts the cabinet together: collision from the layout, art from the GLB when it is there.

const ART := "res://levels/claw/claw.glb"
const DEEP := -2.6


static func build(arena: ClawCabinet) -> void:
	ClawProp.teach()
	var art := load_art()
	var data := arena.map.data
	for chunk: Dictionary in data.chunks:
		var poly := RuinsMap.points(chunk.poly)
		var flat := RuinsMap._middle(poly)
		var middle := Vector3(flat.x, chunk.y, flat.y)
		var shapes: Array[Shape3D] = [RuinsStone.prism(poly, middle, func(_p: Vector2) -> float: return chunk.y, minf(chunk.y - 0.7, -0.7))]
		for block: Dictionary in data.blocks:
			if block.chunk == chunk.id:
				shapes.append(RuinsStone.prism(RuinsMap.block_poly(block), middle, func(_p: Vector2) -> float: return block.y + block.size[1], block.y - 0.2))
		var skin := Node3D.new()
		if not _place(arena, skin, art, chunk.id, -middle):
			for shape in shapes:
				var plain := MeshInstance3D.new()
				plain.mesh = _solid(shape)
				plain.material_override = arena.look.plain(Color.from_hsv(hash(chunk.id) % 100 * 0.01, 0.35, 0.8))
				skin.add_child(plain)
		var stone := RuinsStone.new()
		var pieces: Array[Node3D] = [skin]
		stone.setup(chunk.id, middle, Vector3(0, 0, 1), shapes, pieces)
		arena.add_child(stone)
		arena.stones[StringName(chunk.id)] = stone
	_add_glass(arena, data.glass)
	_add_props(arena, art)
	arena.look.dress(art)


static func load_art() -> Dictionary:
	var out := {}
	if ResourceLoader.exists(ART):
		var scene: Node = (load(ART) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			out[String(node.name)] = node.mesh
		scene.free()
	return out


## On the props' layer: a body bounces off it, a camera looks straight through.
static func _add_glass(arena: ClawCabinet, glass: Dictionary) -> void:
	var wall := StaticBody3D.new()
	wall.name = "Glass"
	wall.collision_layer = Layers.PROP
	wall.collision_mask = 0
	var slick := PhysicsMaterial.new()
	slick.friction = 0.1
	slick.bounce = 0.55
	wall.physics_material_override = slick
	var deep: float = glass.front - glass.back
	var middle: float = (glass.front + glass.back) * 0.5
	var tall: float = glass.tall + 8.0
	for side: Array in [
		[Vector3(-glass.x - 0.5, 0, middle), Vector3(1, tall, deep + 2.0)], [Vector3(glass.x + 0.5, 0, middle), Vector3(1, tall, deep + 2.0)],
		[Vector3(0, 0, glass.back - 0.5), Vector3(glass.x * 2.0 + 2.0, tall, 1)], [Vector3(0, 0, glass.front + 0.5), Vector3(glass.x * 2.0 + 2.0, tall, 1)],
	]:
		var shape := BoxShape3D.new()
		shape.size = side[1]
		var part := CollisionShape3D.new()
		part.shape = shape
		part.position = side[0] + Vector3.UP * (tall * 0.5 - 8.0)
		wall.add_child(part)
	arena.add_child(wall)


## Every mesh named id or id__something, modelled in place.
static func _place(arena: ClawCabinet, holder: Node3D, art: Dictionary, id: String, offset: Vector3) -> bool:
	var found := false
	for key: String in art:
		if key == id or key.begins_with(id + "__"):
			var mesh := MeshInstance3D.new()
			mesh.name = key
			mesh.mesh = art[key]
			mesh.material_override = arena.look.made
			mesh.position = offset
			holder.add_child(mesh)
			found = true
	return found


static func _solid(shape: ConvexPolygonShape3D) -> Mesh:
	var faces := shape.points
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := faces.size() / 2
	for i in count:
		var a := faces[i * 2]
		var b := faces[(i + 1) % count * 2]
		for p: Vector3 in [faces[0], a, b, a, faces[i * 2 + 1], b, b, faces[i * 2 + 1], faces[(i + 1) % count * 2 + 1]]:
			solid.add_vertex(p)
	solid.generate_normals()
	return solid.commit()


static func _add_props(arena: ClawCabinet, art: Dictionary) -> void:
	var none: Array[Mesh] = []
	for entry: Dictionary in arena.map.data.props:
		var kind: String = entry.kind
		var prop := ClawProp.new()
		var spare := SphereMesh.new()
		var skin := MeshInstance3D.new()
		skin.mesh = art.get(kind, spare)
		skin.material_override = arena.look.made if art.has(kind) else arena.look.plain(Color("ffd15c"))
		skin.set_instance_shader_parameter(&"dye", ClawLook.DYES[int(entry.dye)])
		var at := Vector3(entry.at[0], entry.at[1] + 0.03, entry.at[2])
		at.y += {capsule = 0.44, beach = 0.52}.get(kind, 0.0)
		prop.name = "%s%d" % [kind.capitalize(), arena.props.size()]
		prop.setup(kind, Transform3D(Basis(Vector3.UP, at.x * 0.7), at), _shapes(kind), skin, none, skin.material_override)
		arena.add_child(prop)
		arena.props.append(prop)


static func _shapes(kind: String) -> Array:
	if kind == "bear":
		var body := CapsuleShape3D.new()
		body.radius = 0.36
		body.height = 1.02
		return [[body, Transform3D(Basis.IDENTITY, Vector3(0, 0.51, 0))]]
	var ball := SphereShape3D.new()
	ball.radius = 0.44 if kind == "capsule" else 0.52
	return [[ball, Transform3D.IDENTITY]]
