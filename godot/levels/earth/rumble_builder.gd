class_name RumbleBuilder
## Puts the mountain together: one body for each column, its art, the props and the country round it.

const ART := "res://levels/earth/meshes/earth.glb"
const DEEP := -9.0
const VARIANTS := 6


static func build(arena: RumbleRise) -> void:
	var art := load_art()
	var radius: float = arena.map.data.radius
	var shape := hexagon(radius)
	for i in arena.map.surfaces.size():
		var chunk: Dictionary = arena.map.data.chunks[i]
		var column := RumbleColumn.new()
		column.setup(i, chunk, shape, arena.look.column_art(i, chunk, art, radius))
		arena.add_child(column)
		arena.columns.append(column)
	_add_props(arena, art)
	arena.look.dress(art)


static func load_art() -> Dictionary:
	var out := {}
	if not ResourceLoader.exists(ART):
		return out
	var scene: Node = (load(ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		out[String(node.name)] = node.mesh
	scene.free()
	return out


static func hexagon(radius: float) -> ConvexPolygonShape3D:
	var cloud := PackedVector3Array()
	for i in 6:
		var corner := Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * radius
		cloud.append(Vector3(corner.x, 0, corner.y))
		cloud.append(Vector3(corner.x, DEEP, corner.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = cloud
	return shape


static func _add_props(arena: RumbleRise, art: Dictionary) -> void:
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
		body.material_override = arena.look.material_for(kind)
		var at := Vector3(entry.at[0], entry.at[1] + (0.5 if kind == "ball" else 0.02), entry.at[2])
		prop.name = "%s%d" % [kind.capitalize(), arena.props.size()]
		prop.setup(kind, Transform3D(Basis(Vector3.UP, at.x), at), RuinsBuilder._prop_shapes(kind), body, shards if kind == "pot" else none, body.material_override)
		arena.add_child(prop)
		arena.props.append(prop)
