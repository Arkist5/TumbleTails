class_name Bakery
extends Playset
## A roof garden around three kitchen islands. The centre crossings are
## short. The two raised serving galleries go all the way to the bells.

const FOLDER := "res://adventure/bakery/"
const DATA := FOLDER + "bakery.json"
const ITEM := FOLDER + "props.glb"
const TABLE := FOLDER + "terrace.glb"
const STREET := FOLDER + "city.glb"

var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
var bells: Array[Vector3] = []
var biscuits: Array[Vector3] = []
var van := Vector3.ZERO
var cake := Vector3.ZERO
var van_radius := 2.15

var _floor := Node3D.new()


func _init() -> void:
	title = Trail.STOPS[0].title
	music = &"music_bakery"
	ambience = &"amb_bistro"
	kill_height = -4.6


func build() -> void:
	name = "BirthdayBakery"
	light(Color("398be9"), Color("ffdec9"), Color("ffe4c1"), Color("ffb9c8"), Color("bfc6ff"))
	_floor.name = "ServingBoards"
	add_child(_floor)
	_terrace()
	_district()
	art.load_models(ITEM)
	_boards()
	_kitchen()


func _terrace() -> void:
	var terrace := (load(TABLE) as PackedScene).instantiate()
	_floor.add_child(terrace)
	var glaze := ShaderMaterial.new()
	glaze.shader = load(FOLDER + "table.gdshader")
	glaze.set_shader_parameter(&"noise_map", load("res://arena/textures/cloud.png"))
	glaze.set_shader_parameter(&"weave", load("res://animals/fur/strands.png"))
	for piece: MeshInstance3D in terrace.find_children("*", "MeshInstance3D", true, false):
		piece.material_override = glaze


func _district() -> void:
	var city := (load(STREET) as PackedScene).instantiate()
	add_child(city)
	var vista := ShaderMaterial.new()
	vista.shader = load(FOLDER + "rooftops.gdshader")
	for area: MeshInstance3D in city.find_children("*", "MeshInstance3D", true, false):
		area.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		area.material_override = vista
		if area.name in [&"wheel", &"carriages"]:
			area.extra_cull_margin = 0.64
			area.set_instance_shader_parameter(&"moving", 1 if area.name == &"wheel" else 2)
		elif String(area.name).begins_with("balloon_"):
			area.extra_cull_margin = 2.6
			area.set_instance_shader_parameter(&"moving", 3 + String(area.name).to_int())


static func _point(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func _kitchen() -> void:
	cake = _point(layout.cake)
	van = _point(layout.van)
	for pair: Array in layout.bells:
		bells.append(Vector3(pair[0], layout.high, pair[1]))
	for entry: Array in layout.cookies:
		biscuits.append(_point(entry))
	for item: Array in layout.stock:
		var yaw := deg_to_rad(item[3])
		var at := Vector3(item[1], 0, item[2])
		var size := Vector3(item[4], item[5], item[6])
		block(solid, at + Vector3.UP * size.y * 0.5, size, Vector3.UP * yaw)
		art.prop(self, item[0], at, yaw)
	for rail: Array in layout.rail:
		var base := ground(Vector3(rail[0], 0, rail[1]))
		var spot := Vector3(rail[0], base + 0.34, rail[1])
		block(solid, spot, Vector3(rail[2], 0.68, 0.21))
	drum(solid, cake * Vector3(1, 0.5, 1), 1.13, cake.y)


func _slab(at: Vector3, size: Vector3, normal := Vector3.ZERO) -> void:
	var centre := at - Basis.from_euler(normal) * Vector3.UP * (size.y * 0.5)
	block(solid, centre, size, normal)


func _boards() -> void:
	var edge: float = layout.edge
	var deep: float = layout.deep
	var mid: float = layout.mid
	var side: float = layout.side
	var rise: float = layout.rise
	var high: float = layout.high
	var lip: float = layout.shoulder
	var out: float = layout.out
	var foot: float = layout.foot
	var lane: float = layout.bridge
	_slab(Vector3.ZERO, Vector3(mid * 2, 0.85, deep * 2))
	for s: float in [-1.0, 1.0]:
		_slab(Vector3(s * (edge + side) * 0.5, 0, 0), Vector3(edge - side, 0.85, deep * 2))
		_slab(Vector3(s * (side + mid) * 0.5, 0, 0), Vector3(side - mid, 0.4, lane * 2))
		_slab(Vector3(0, high, s * (lip + deep) * 0.5), Vector3(mid * 2, 0.7, deep - lip))
		var ramp := Vector2(lip - rise, high)
		_slab(Vector3(0, high * 0.5, s * (rise + lip) * 0.5), Vector3(mid * 2, 0.32, ramp.length()), Vector3(-s * ramp.angle(), 0, 0))
		for d: float in [-1.0, 1.0]:
			var z := d * (lip + out) * 0.5
			_slab(Vector3(s * (side + mid) * 0.5, high, z), Vector3(side - mid, 0.41, out - lip))
			ramp = Vector2(foot - side, high)
			_slab(Vector3(s * (foot + side) * 0.5, high * 0.5, z), Vector3(ramp.length(), 0.36, out - lip), Vector3(0, 0, -s * ramp.angle()))


func spawn_points() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for n in crew_size():
		var z := 0.0 if crew_size() < 2 else (-1.35 if n == 0 else 1.35)
		spots.append(stand(Vector3(-13.41, 0.06, z), Vector3(1.0, 0.06, z)))
	for point: Vector3 in [Vector3(10.8, 0.1, 0), Vector3(3.4, 0.82, -6.2), Vector3(-3.4, 0.82, 6.2), Vector3(13, 0.1, -1.0), Vector3(4, 0.1, 1.0)]:
		spots.append(stand(point, Vector3(-12, 0, 0)))
	return spots


func focus() -> AABB:
	return AABB(Vector3(-layout.edge, 0, -layout.deep), Vector3(layout.edge * 2, 3.9, layout.deep * 2))


func ground(at: Vector3) -> float:
	var x := absf(at.x)
	var z := absf(at.z)
	if x > layout.edge or z > layout.deep:
		return -INF
	if x <= layout.mid:
		return clampf(inverse_lerp(layout.rise, layout.shoulder, z), 0, 1) * float(layout.high)
	if z >= layout.shoulder and z <= layout.out:
		return clampf(inverse_lerp(layout.foot, layout.side, x), 0, 1) * float(layout.high)
	return 0.0 if x >= layout.side or z <= layout.bridge else -INF


func is_safe(at: Vector3, _ahead := 1.0) -> bool:
	return is_finite(ground(at)) and absf(at.x) < layout.edge - 0.36 and absf(at.z) < layout.deep - 0.4


## If a curtain of empty space separates the bot and its quarry, line up
## with the best bridge before crossing. A fleeing thief can still jump.
func path_step(from: Vector3, to: Vector3) -> Vector3:
	var dir := signf(to.x - from.x)
	if dir == 0.0:
		return to
	for s: float in [-dir, dir]:
		var near: float = s * (layout.mid if s == dir else layout.side)
		var far: float = s * (layout.side if s == dir else layout.mid)
		if (to.x - near) * dir <= 0 or (from.x - far) * dir >= 0:
			continue
		var line := 0.0
		var side: float = (layout.shoulder + layout.out) * 0.5
		if absf(from.z) > 4.85 or from.z * to.z > 11.0:
			line = signf(from.z) * side
		if absf(from.z - line) > 1.1 and (near - from.x) * dir > -0.25:
			return Vector3(near - dir, 0.7 if line else 0.0, line)
		return Vector3(far + dir * 0.82, 0.7 if line else 0.0, line)
	return to
