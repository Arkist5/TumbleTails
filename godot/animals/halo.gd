class_name Halo
extends Node3D
## Felt stars that circle a dizzy head and sleepy Zs that drift off a sleeping one. They stay
## upright in the world however the body lies, so a knockout reads from across the arena.

const STARS := 4
const SLEEPS := 3

static var _star: ArrayMesh
static var _zed: ArrayMesh

var _stars: Array[MeshInstance3D] = []
var _zeds: Array[MeshInstance3D] = []
var _dizzy := 0.0
var _sleepy := 0.0
var _time := 0.0


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func follow(head: Transform3D, dizzy: float, sleepy: float, delta: float) -> void:
	_time += delta
	_dizzy = lerpf(_dizzy, dizzy, 1.0 - exp(-delta * 8.0))
	_sleepy = lerpf(_sleepy, sleepy, 1.0 - exp(-delta * 4.0))
	visible = _dizzy > 0.02 or _sleepy > 0.02
	if not visible:
		return
	if _stars.is_empty():
		_make()
	var middle := head * Vector3(0.0, 0.30, 0.0)
	global_transform = Transform3D(Basis.from_scale(Vector3.ONE * head.basis.y.length()), middle)
	for i in STARS:
		var turn := _time * 3.6 + TAU * i / STARS
		var star := _stars[i]
		star.visible = _dizzy > 0.02
		star.position = Vector3(cos(turn) * 0.46, 0.46 + sin(_time * 5.0 + i * 1.6) * 0.035, sin(turn) * 0.46)
		star.rotation = Vector3(0.0, _time * 2.5 + i, 0.3)
		star.scale = Vector3.ONE * maxf(_dizzy, 0.01) * (0.12 if i % 2 == 0 else 0.09)
	var camera := get_viewport().get_camera_3d()
	for i in SLEEPS:
		var age := fposmod(_time * 0.42 + float(i) / SLEEPS, 1.0)
		var zed := _zeds[i]
		zed.visible = _sleepy > 0.02
		zed.position = Vector3(0.20 + age * 0.30 + sin(age * 9.0) * 0.05, 0.36 + age * 0.62, 0.0)
		if camera:
			zed.rotation = Vector3(0.0, camera.global_rotation.y, sin(age * 7.0) * 0.25)
		zed.scale = Vector3.ONE * maxf(_sleepy * sin(clampf(age * 1.05, 0.0, 1.0) * PI) * (0.10 + age * 0.10), 0.001)


func _make() -> void:
	if not _star:
		var star := PackedVector2Array()
		for i in 10:
			star.append(Vector2.UP.rotated(-TAU * i / 10.0) * (-1.0 if i % 2 == 0 else -0.5))
		_star = _cut(star, 0.22, Color("ffc01a"))
		_zed = _cut(PackedVector2Array([Vector2(-0.8, 0.8), Vector2(-0.8, 0.4), Vector2(0.15, 0.4), Vector2(-0.8, -0.5),
			Vector2(-0.8, -0.85), Vector2(0.8, -0.85), Vector2(0.8, -0.45), Vector2(-0.15, -0.45), Vector2(0.8, 0.45), Vector2(0.8, 0.8)]), 0.2, Color("6fb4ff"))
	for i in STARS:
		_stars.append(_add(_star))
	for i in SLEEPS:
		_zeds.append(_add(_zed))


func _add(mesh: ArrayMesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func _cut(outline: PackedVector2Array, thick: float, color: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var tris := Geometry2D.triangulate_polygon(outline)
	for z: float in [thick, -thick]:
		for i in range(0, tris.size(), 3):
			for k: int in ([0, 1, 2] if z > 0.0 else [0, 2, 1]):
				var p := outline[tris[i + k]]
				tool.add_vertex(Vector3(p.x, p.y, z))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for v: Vector3 in [Vector3(a.x, a.y, thick), Vector3(b.x, b.y, -thick), Vector3(b.x, b.y, thick),
				Vector3(a.x, a.y, thick), Vector3(a.x, a.y, -thick), Vector3(b.x, b.y, -thick)]:
			tool.add_vertex(v)
	tool.generate_normals()
	var felt := StandardMaterial3D.new()
	felt.albedo_color = color
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	felt.roughness = 0.8
	felt.emission_enabled = true
	felt.emission = color
	felt.emission_energy_multiplier = 0.4
	tool.set_material(felt)
	return tool.commit()
