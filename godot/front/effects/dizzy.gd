class_name DizzyStars
extends Node3D
## Little gold stars that circle the head of a sleeping animal.

const COUNT := 4

var fighter: Fighter

var _time := 0.0
var _size := 0.0
var _stars: Array[MeshInstance3D] = []
var _leaving := false


func _init(over: Fighter, star: Mesh) -> void:
	fighter = over
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for index in COUNT:
		var mesh := MeshInstance3D.new()
		mesh.mesh = star
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stars.append(mesh)
		add_child(mesh)


func leave() -> void:
	_leaving = true


func _process(delta: float) -> void:
	if not is_instance_valid(fighter) or not fighter.visible:
		queue_free()
		return
	_time += delta
	_size = move_toward(_size, 0.0 if _leaving else 1.0, delta * 5.0)
	if _leaving and _size <= 0.0:
		queue_free()
		return
	var head := Anatomy.head(fighter)
	global_position = head + Vector3.UP * 0.22
	for index in COUNT:
		var turn := _time * 4.2 + index * TAU / COUNT
		_stars[index].position = Vector3(cos(turn) * 0.42, 0.07 * sin(turn * 2.0), sin(turn) * 0.42)
		_stars[index].rotation = Vector3(0, -turn * 1.7, 0.2)
		_stars[index].scale = Vector3.ONE * _size * (0.13 + 0.02 * sin(turn * 3.0))


static func star_mesh(colour: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = []
	for index in 10:
		var turn := index * TAU / 10.0
		var far := 1.0 if index % 2 == 0 else 0.5
		ring.append(Vector3(sin(turn) * far, cos(turn) * far, 0))
	for side: float in [1.0, -1.0]:
		var middle := Vector3(0, 0, 0.42 * side)
		for index in 10:
			var a := ring[index]
			var b := ring[(index + 1) % 10]
			for corner: Vector3 in ([middle, a, b] if side > 0.0 else [middle, b, a]):
				tool.add_vertex(corner)
	tool.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.35
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = 0.55
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	return tool.commit()
