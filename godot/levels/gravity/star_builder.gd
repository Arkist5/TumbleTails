class_name StarBuilder
## Puts the observatory together: collision from the layout, art from the GLB.

const ART := "res://levels/gravity/star.glb"


static func build(arena: Star) -> void:
	var art := load_art()
	var data := arena.map.data
	for chunk: Dictionary in data.chunks:
		_add_piece(arena, chunk, art)
	_add_dial(arena, art)
	_add_props(arena, art)
	arena.orrery = StarOrrery.new()
	arena.orrery.name = "Orrery"
	arena.add_child(arena.orrery)
	arena.orrery.setup(arena.map)
	arena.look.dress(art, arena)


static func load_art() -> Dictionary:
	var out := {}
	if not ResourceLoader.exists(ART):
		return out
	var scene: Node = (load(ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		out[String(node.name)] = node.mesh
	scene.free()
	return out


static func _add_piece(arena: Star, chunk: Dictionary, art: Dictionary) -> void:
	var middle := Vector3.ZERO
	if chunk.kind != "core":
		var mean := RuinsMap._middle(RuinsMap.points(chunk.poly))
		middle = Vector3(mean.x, chunk.y, mean.y)
	var shapes: Array[Shape3D] = []
	for piece: Array in chunk.pieces:
		shapes.append(RuinsStone.prism(RuinsMap.points(piece), middle, func(_p: Vector2) -> float: return chunk.y, -1.1))
	for s in arena.map.surfaces:
		for ramp: Dictionary in arena.map.data.ramps:
			if s.id == StringName(ramp.id) and ramp.chunk == chunk.id:
				shapes.append(RuinsStone.prism(s.poly, middle, s.height, -0.3))
	for block: Dictionary in arena.map.data.blocks:
		if block.chunk == chunk.id and block.kind != "dial":
			shapes.append(RuinsStone.prism(RuinsMap.block_poly(block), middle, func(_p: Vector2) -> float: return block.y + block.size[1], block.y - 0.2))
	var holder := Node3D.new()
	for key: String in art:
		if key == String(chunk.id) or key.begins_with(String(chunk.id) + "__"):
			var mesh := MeshInstance3D.new()
			mesh.mesh = art[key]
			mesh.position = -middle
			mesh.material_override = arena.look.material_for(key)
			holder.add_child(mesh)
	if holder.get_child_count() == 0:
		for shape in shapes:
			var plain := MeshInstance3D.new()
			plain.mesh = shape.get_debug_mesh()
			holder.add_child(plain)
	var stone := StarPiece.new()
	var looks: Array[Node3D] = [holder]
	stone.setup(chunk.id, middle, middle, shapes, looks)
	stone.climb = -sin(deg_to_rad(chunk.middle))
	arena.add_child(stone)
	arena.stones[StringName(chunk.id)] = stone


static func _add_dial(arena: Star, art: Dictionary) -> void:
	arena.dial = StarDial.new()
	arena.dial.name = "Dial"
	arena.add_child(arena.dial)
	arena.dial.setup(arena.gravity)
	arena.look.dress_dial(arena.dial, art)


static func _add_props(arena: Star, art: Dictionary) -> void:
	StarProp.teach()
	var shards: Array[Mesh] = []
	for key: String in art:
		if key.begins_with("shard"):
			shards.append(art[key])
	var none: Array[Mesh] = []
	for entry: Dictionary in arena.map.data.props:
		var prop := StarProp.new()
		var kind: String = entry.kind
		var body := MeshInstance3D.new()
		body.mesh = art.get(kind)
		body.material_override = arena.look.material_for(kind)
		var at := Vector3(entry.at[0], entry.at[1] + 0.03, entry.at[2])
		if kind == "globe":
			at.y += 0.5
		elif kind == "scope":
			at.y += 0.2
		prop.name = "%s%d" % [kind.capitalize(), arena.props.size()]
		prop.setup(kind, Transform3D(Basis(Vector3.UP, entry.yaw), at), _shapes(kind), body, shards if kind == "pot" else none, body.material_override)
		arena.add_child(prop)
		arena.props.append(prop)


static func _shapes(kind: String) -> Array:
	match kind:
		"globe":
			var ball := SphereShape3D.new()
			ball.radius = 0.5
			return [[ball, Transform3D.IDENTITY]]
		"scope":
			var tube := CylinderShape3D.new()
			tube.radius = 0.2
			tube.height = 1.35
			return [[tube, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)]]
		"book":
			var book := BoxShape3D.new()
			book.size = Vector3(0.85, 0.24, 0.62)
			return [[book, Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0))]]
	var pot := CylinderShape3D.new()
	pot.radius = 0.3
	pot.height = 0.7
	return [[pot, Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0))]]
