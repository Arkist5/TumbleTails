class_name CastleFlood
extends MeshInstance3D
## The moving edge is both paint and gameplay. The sheet covers solid
## ground only. The darker river and the drops beside the bridges remain.
## Keep the timing functions paired with shaders/surge.gdshaderinc.

const LENGTH := 16.3
const TRACKS := 8
const EDGE := 9.55
const SAUCE := preload("res://modes/castle/shaders/spill.gdshader")

var age := -1.0
var _river: ShaderMaterial
var _puddle := ShaderMaterial.new()
var _rings := PackedVector4Array()
var _next := 0


func setup(river: ShaderMaterial) -> void:
	name = "ChocolateFlood"
	_river = river
	_puddle.shader = SAUCE
	_puddle.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	material_override = _puddle
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 0.25
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 2:
		var way := CastleMap.way(side)
		_rect(sheet, way * CastleMap.BANK, way * EDGE, -CastleMap.DEEP, CastleMap.DEEP, 0.0, 0.0)
		var ford: Array = CastleMap.SLOPES[2]
		_rect(sheet, way * ford[0], way * ford[2], ford[1], ford[3], ford[4], ford[5])
	for i in 2:
		var deck: Array = CastleMap.CROSSINGS[i]
		_rect(sheet, deck[0], deck[2], deck[1], deck[3], deck[4], deck[4])
	sheet.index()
	mesh = sheet.commit()
	_rings.resize(TRACKS)
	clear()


func _rect(sheet: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var along := maxi(2, ceili((z1 - z0) * 2.2))
	var across := maxi(2, ceili(absf(x1 - x0) * 2.3))
	var normal := Vector3(-(y1 - y0) / (x1 - x0), 1, 0).normalized()
	for i in along:
		var front := lerpf(z0, z1, float(i) / along)
		var back := lerpf(z0, z1, float(i + 1) / along)
		for column in across:
			for corner: int in [0, 1, 3, 0, 3, 2]:
				var u := float(column + corner % 2) / across
				sheet.set_normal(normal)
				sheet.add_vertex(Vector3(lerpf(x0, x1, u), lerpf(y0, y1, u), back if corner >= 2 else front))


func clear() -> void:
	age = -1.0
	hide()
	_rings.fill(Vector4(0, 0, 4, 0))
	_next = 0
	_river.set_shader_parameter(&"flood_age", age)
	_puddle.set_shader_parameter(&"flood_age", age)
	_puddle.set_shader_parameter(&"tracks", _rings)


func at_time(seconds: float, delta: float) -> void:
	age = seconds
	visible = age > 2.38 and age < 14.4
	_river.set_shader_parameter(&"flood_age", age)
	if visible:
		_puddle.set_shader_parameter(&"flood_age", age)
		for index in TRACKS:
			_rings[index].z += delta
		_puddle.set_shader_parameter(&"tracks", _rings)


func _since(z: float) -> float:
	return age - maxf(0.0, z + 17.6) / 15.0


func level(z: float) -> float:
	if age < 0.0:
		return CastleArena.RIVER_DEEP
	var t := _since(z)
	var rise := smoothstep(0.55, 2.8, t) * (1.0 - smoothstep(10.3, 13.9, t))
	return CastleArena.RIVER_DEEP + rise * lerpf(0.44, 1.6, smoothstep(1.62, 3.0, absf(z - 11.5)))


## 0 dry, 1 deep in the spill. No status effect in the air, under
## the tunnel, on a box, or when the wave has passed.
func cover(at: Vector3) -> float:
	if not visible or absf(at.x) > EDGE or absf(at.z) > CastleMap.DEEP:
		return 0.0
	if absf(at.x) < 5.4 and absf(at.z + 12.1) < 1.82:
		return 0.0
	var t := _since(at.z)
	var more := smoothstep(2.4, 4.9, t) * (1.0 - smoothstep(9.0, 12.0, t))
	if more < 0.005 or absf(at.y - CastleMap.floor_at(at.x, at.z)) > 0.24:
		return 0.0
	var width := 4.72 + 0.64 * sin(0.73 * at.z - 1.42 * t + signf(at.x)) + 0.23 * sin(1.73 * at.z + 2.2 * t)
	var edge := CastleMap.BANK + more * width - absf(at.x)
	return smoothstep(0.0, 0.42, edge) * smoothstep(0.0, 0.18, more)


func footstep(at: Vector3) -> void:
	_rings[_next] = Vector4(at.x, at.z, 0, 0.88)
	_next = (_next + 1) % TRACKS
