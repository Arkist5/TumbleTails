class_name RuinsBuilder
## Puts the ruins together: collision from the layout, art from the GLB, one body for each stone.

const ART := "res://arena/meshes/ruins.glb"
const GRASS := "res://arena/ruins_scatter.json"


static func build(arena: Ruins) -> void:
	var art := _load_art()
	var data := arena.map.data
	var grass: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GRASS))
	var middle_of_all := Vector3(0, 0, -0.6)
	for chunk: Dictionary in data.chunks:
		var poly := RuinsMap.points(chunk.poly)
		var middle := _middle(poly, chunk.y)
		var shapes: Array[Shape3D] = [RuinsStone.prism(poly, middle, func(_p: Vector2) -> float: return chunk.y, -2.6)]
		if data.stairs.chunk == chunk.id:
			shapes.append(_surface_shape(arena.map, &"stairs", middle, -0.2))
		for block: Dictionary in data.blocks:
			if block.chunk == chunk.id:
				shapes.append(RuinsStone.prism(RuinsMap.block_poly(block), middle, func(_p: Vector2) -> float: return block.y + block.size[1], block.y - 0.2))
		var look := _pick(art, chunk.id, middle)
		if grass.has(chunk.id) and art.has("tuft"):
			var tufts := arena.look.grass_for(grass[chunk.id], art["tuft"])
			tufts.position = -middle
			look[0].add_child(tufts)
		_add_stone(arena, chunk.id, middle, middle - middle_of_all, shapes, look)
	_add_bridge(arena, art)
	_add_pier(arena)
	_add_bell(arena, art)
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


static func _middle(poly: PackedVector2Array, y: float) -> Vector3:
	var flat := RuinsMap._middle(poly)
	return Vector3(flat.x, y, flat.y)


static func _surface_shape(map: RuinsMap, id: StringName, middle: Vector3, bottom: float) -> Shape3D:
	for s in map.surfaces:
		if s.id == id:
			return RuinsStone.prism(s.poly, middle, s.height, bottom)
	return null


static func _add_stone(arena: Ruins, id: StringName, middle: Vector3, outward: Vector3, shapes: Array[Shape3D], art: Array[Node3D]) -> void:
	var stone := RuinsStone.new()
	outward.y = 0.0
	stone.setup(id, middle, outward, shapes, art)
	arena.add_child(stone)
	arena.stones[id] = stone


## Every mesh named id or id_something belongs to that stone. Meshes are modelled in place.
static func _pick(art: Dictionary, id: StringName, middle: Vector3) -> Array[Node3D]:
	var holder := Node3D.new()
	for key: String in art:
		if key == String(id) or key.begins_with(String(id) + "__"):
			var mesh := MeshInstance3D.new()
			mesh.mesh = art[key]
			mesh.name = key
			mesh.position = -middle
			mesh.material_override = RuinsLook.material_for(key)
			holder.add_child(mesh)
	return [holder]


static func _add_bridge(arena: Ruins, art: Dictionary) -> void:
	var bridge: Dictionary = arena.map.data.bridge
	var from := Vector3(bridge.from[0], bridge.from[1], bridge.from[2])
	var to := Vector3(bridge.to[0], bridge.to[1], bridge.to[2])
	var along := (to - from).normalized()
	var start := from - along * float(bridge.tail)
	var end := to + along * float(bridge.tail)
	var count := int(bridge.drums)
	var up := Vector3(0, 0, 1).cross(along)
	for i in count:
		var a := start.lerp(end, float(i) / count)
		var b := start.lerp(end, float(i + 1) / count)
		var middle := (a + b) / 2.0 - up * float(bridge.radius)
		var cloud := PackedVector3Array()
		var half: float = bridge.half
		var radius: float = bridge.radius
		for tip: Vector3 in [a, b]:
			for corner: Vector2 in [Vector2(-half, 0), Vector2(half, 0), Vector2(-radius, -0.42), Vector2(radius, -0.42), Vector2(-radius, -1.1), Vector2(radius, -1.1), Vector2(-half, -1.6), Vector2(half, -1.6)]:
				cloud.append(tip + up * corner.y + Vector3(0, 0, corner.x) - middle)
		var shape := ConvexPolygonShape3D.new()
		shape.points = cloud
		var shapes: Array[Shape3D] = [shape]
		var id := StringName("drum%d" % i)
		_add_stone(arena, id, middle, Vector3(0.0, 0, -0.2 if i != 1 else 0.3), shapes, _pick(art, id, middle))


static func _add_pier(arena: Ruins) -> void:
	var pier := StaticBody3D.new()
	pier.name = "Pier"
	pier.collision_layer = 1
	pier.collision_mask = 0
	var holder := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.05
	shape.height = 20.0
	holder.shape = shape
	pier.position = Vector3(arena.map.data.arch.pier[0], 0, arena.map.data.arch.pier[1])
	pier.add_child(holder)
	arena.add_child(pier)


static func _add_bell(arena: Ruins, art: Dictionary) -> void:
	var data: Dictionary = arena.map.data.bell
	var body := MeshInstance3D.new()
	body.mesh = art.get("bell")
	body.material_override = RuinsLook.material_for("bell")
	arena.bell = RuinsBell.new()
	arena.bell.name = "BellRig"
	arena.add_child(arena.bell)
	arena.bell.setup(data, body, art.get("link"), RuinsLook.material_for("link"))


static func _add_props(arena: Ruins, art: Dictionary) -> void:
	var shards: Array[Mesh] = []
	for key: String in art:
		if key.begins_with("shard"):
			shards.append(art[key])
	var none: Array[Mesh] = []
	for entry: Dictionary in arena.map.data.props:
		var prop := RuinsProp.new()
		var kind: String = entry.kind
		var body := MeshInstance3D.new()
		body.mesh = art.get(kind)
		body.material_override = RuinsLook.material_for(kind)
		var at := Vector3(entry.at[0], entry.at[1] + 0.02, entry.at[2])
		if kind == "ball":
			at.y += 0.48
		prop.name = "%s%d" % [kind.capitalize(), arena.props.size()]
		prop.setup(kind, Transform3D(Basis(Vector3.UP, entry.get("yaw", at.x)), at), _prop_shapes(kind), body, shards if kind == "pot" else none, body.material_override)
		arena.add_child(prop)
		arena.props.append(prop)


static func _prop_shapes(kind: String) -> Array:
	match kind:
		"pot":
			var pot := CylinderShape3D.new()
			pot.radius = 0.3
			pot.height = 0.72
			return [[pot, Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0))]]
		"ball":
			var ball := SphereShape3D.new()
			ball.radius = 0.48
			return [[ball, Transform3D.IDENTITY]]
		"bench":
			return [_box(Vector3(1.7, 0.12, 0.46), Vector3(0, 0.46, 0)), _box(Vector3(0.14, 0.42, 0.4), Vector3(-0.6, 0.21, 0)), _box(Vector3(0.14, 0.42, 0.4), Vector3(0.6, 0.21, 0))]
	return [_box(Vector3(1.3, 0.12, 0.5), Vector3(0, 0.06, 0)), _box(Vector3(1.1, 1.05, 0.14), Vector3(0, 0.72, 0))]


static func _box(size: Vector3, at: Vector3) -> Array:
	var box := BoxShape3D.new()
	box.size = size
	return [box, Transform3D(Basis.IDENTITY, at)]
