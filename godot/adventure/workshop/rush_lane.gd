class_name RushLane
extends MeshInstance3D
## Telegraph drawn on the actual ramps, not a billboard through the deck.
## UV.y measures metres. Zero-to-one warning time also plays back on tape.

const PAINT := "res://adventure/workshop/rush.gdshader"
static var _ink: ShaderMaterial


func lay(line: PackedVector3Array, radius: float) -> void:
	var path := SurfaceTool.new()
	path.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var distance := 0.0
	for i in line.size():
		var along := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := along.cross(Vector3.UP).normalized() * radius
		if i:
			distance += line[i].distance_to(line[i - 1])
		for signum: float in [-1.0, 1.0]:
			path.set_uv(Vector2(signum, distance))
			path.add_vertex(line[i] + side * signum + Vector3.UP * 0.044)
	mesh = path.commit()
	if not _ink:
		_ink = ShaderMaterial.new()
		_ink.shader = load(PAINT)
	material_override = _ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	forecast(0.0)
	hide()


func forecast(fraction: float) -> void:
	set_instance_shader_parameter(&"warn", clampf(fraction, 0.0, 1.0))
