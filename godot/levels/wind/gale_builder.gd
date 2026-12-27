class_name GaleBuilder
## Puts the islands together: collision from the layout, art from the GLB, one body for each island.

const ART := "res://levels/wind/gale.glb"
const SCATTER := "res://levels/wind/gale_scatter.json"


static func build(arena: Galesail) -> void:
	var art := {}
	if ResourceLoader.exists(ART):
		var scene: Node = (load(ART) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			art[String(node.name)] = node.mesh
		scene.free()
	var map := arena.map
	var scatter := {}
	if FileAccess.file_exists(SCATTER):
		scatter = JSON.parse_string(FileAccess.get_file_as_string(SCATTER))
	for chunk: Dictionary in map.data.chunks:
		var poly := RuinsMap.points(chunk.poly)
		var middle := _middle(poly, chunk.y)
		var shapes: Array[Shape3D] = [RuinsStone.prism(poly, middle, func(_p: Vector2) -> float: return chunk.y, chunk.y - 2.4, 0.8)]
		for block: Dictionary in map.data.blocks:
			if block.chunk == chunk.id and not block.has("own_body"):
				shapes.append(RuinsStone.prism(RuinsMap.block_poly(block), middle, func(_p: Vector2) -> float: return block.y + block.size[1], block.y - 0.2))
		var holder := _pick(art, chunk.id, middle, shapes)
		holder.add_child(arena.look.breeze_for(poly, middle, map.data.blocks.filter(func(b: Dictionary) -> bool: return b.chunk == chunk.id)))
		if scatter.has(chunk.id) and art.has("tuft"):
			var tufts := arena.look.grass_for(scatter[chunk.id], art["tuft"])
			tufts.position = -middle
			holder.add_child(tufts)
		_add_isle(arena, chunk.id, middle, shapes, holder)
	for bridge: Dictionary in map.data.bridges:
		_add_bridge(arena, bridge, art)
	for data: Dictionary in map.data.vents:
		var vent := GaleVent.new()
		var on := map.surface_under(Vector3(data.at[0], data.at[1] + 0.1, data.at[2]))
		vent.setup(data, map.surfaces[on].id)
		# Not a child of the island: only the wheel's picture goes down with it.
		arena.add_child(vent)
		arena.vents.append(vent)
		var wheel := arena.look.dress_vent(vent, art)
		if arena.stones.has(vent.chunk):
			var stone: RuinsStone = arena.stones[vent.chunk]
			stone._art[0].add_child(wheel)
			wheel.position = vent.position - stone.position
	arena.cannon = GaleCannon.new()
	arena.cannon.name = "Cannon"
	arena.cannon.setup(map.data.cannon)
	arena.add_child(arena.cannon)
	arena.look.dress_cannon(arena.cannon, art)
	_add_props(arena, art)
	arena.look.dress(art)


static func _middle(poly: PackedVector2Array, y: float) -> Vector3:
	var flat := RuinsMap._middle(poly)
	return Vector3(flat.x, y, flat.y)


static func _pick(art: Dictionary, id: StringName, middle: Vector3, shapes: Array[Shape3D]) -> Node3D:
	var holder := Node3D.new()
	for key: String in art:
		if key == String(id) or key.begins_with(String(id) + "__"):
			var mesh := MeshInstance3D.new()
			mesh.mesh = art[key]
			mesh.name = key
			mesh.position = -middle
			mesh.material_override = GaleLook.material_for(key)
			holder.add_child(mesh)
	if holder.get_child_count() == 0:
		for shape in shapes:
			var plain := MeshInstance3D.new()
			plain.mesh = _plain(shape)
			holder.add_child(plain)
	return holder


## A stand-in made from the collision shape, for as long as there is no art.
static func _plain(shape: ConvexPolygonShape3D) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var points := shape.points
	var count := points.size() / 2
	for i in count:
		var j := (i + 1) % count
		for k: int in [0, i * 2, j * 2, i * 2, i * 2 + 1, j * 2, j * 2, i * 2 + 1, j * 2 + 1]:
			tool.add_vertex(points[k])
	tool.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.86, 0.83, 0.74)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	return tool.commit()


static func _add_isle(arena: Galesail, id: StringName, middle: Vector3, shapes: Array[Shape3D], holder: Node3D) -> void:
	var isle := GaleIsle.new()
	var out := middle * Vector3(1, 0, 1)
	if absf(middle.x) > 6.0:
		out = Vector3(signf(middle.x), 0, middle.z * 0.06)
	isle.setup(id, middle, out, shapes, [holder])
	arena.add_child(isle)
	arena.stones[id] = isle


static func _add_bridge(arena: Galesail, bridge: Dictionary, art: Dictionary) -> void:
	var id: StringName = bridge.id
	var index := arena.map.surfaces.find_custom(func(s: RuinsMap.Surface) -> bool: return s.id == id)
	var surface := arena.map.surfaces[index]
	var middle := Vector3(surface.middle.x, surface.height(surface.middle), surface.middle.y)
	var cloud := PackedVector3Array()
	for p in surface.poly:
		var at := Vector3(p.x, surface.height(p), p.y) - middle
		cloud.append(at)
		cloud.append(at + Vector3.DOWN * 0.16)
	var shape := ConvexPolygonShape3D.new()
	shape.points = cloud
	var shapes: Array[Shape3D] = [shape]
	var span := RuinsStone.new()
	span.setup(id, middle, Vector3(0, 0, 0.3), shapes, [_pick(art, id, middle, shapes)])
	arena.add_child(span)
	arena.stones[id] = span


static func _add_props(arena: Galesail, art: Dictionary) -> void:
	RuinsProp.KINDS.merge({
		"crate": {mass = 10.0, hurt = 1.05, breaks = 7.5, sound = &"wood"},
		"barrel": {mass = 15.0, hurt = 1.15, breaks = INF, sound = &"wood"},
		"jug": {mass = 7.0, hurt = 0.95, breaks = 5.2, sound = &"pot"},
	}, true)
	for entry: Dictionary in arena.map.data.props:
		var prop := RuinsProp.new()
		var kind: String = entry.kind
		var body := MeshInstance3D.new()
		var shards: Array[Mesh] = []
		for key: String in art:
			if key.begins_with(kind + "bit"):
				shards.append(art[key])
		body.mesh = art.get(kind, _stand_in(kind))
		body.material_override = GaleLook.material_for(kind)
		var at := Vector3(entry.at[0], entry.at[1] + 0.02, entry.at[2])
		prop.name = "%s%d" % [kind.capitalize(), arena.props.size()]
		prop.setup(kind, Transform3D(Basis(Vector3.UP, entry.get("yaw", at.x)), at), _prop_shapes(kind), body, shards, body.material_override)
		arena.add_child(prop)
		arena.props.append(prop)


static func _prop_shapes(kind: String) -> Array:
	var up := func(y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
	if kind == "crate":
		var box := BoxShape3D.new()
		box.size = Vector3(0.74, 0.74, 0.74)
		return [[box, up.call(0.37)]]
	var can := CylinderShape3D.new()
	can.radius = 0.36 if kind == "barrel" else 0.28
	can.height = 0.86 if kind == "barrel" else 0.66
	return [[can, up.call(can.height / 2.0)]]


static func _stand_in(kind: String) -> Mesh:
	var tool := SurfaceTool.new()
	var mesh: PrimitiveMesh = BoxMesh.new() if kind == "crate" else CylinderMesh.new()
	if kind == "crate":
		mesh.size = Vector3.ONE * 0.74
	else:
		mesh.top_radius = 0.3
		mesh.bottom_radius = 0.3
		mesh.height = 0.8
	tool.append_from(mesh, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0)))
	return tool.commit()
