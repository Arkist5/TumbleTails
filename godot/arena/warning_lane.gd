class_name WarningLane
extends MultiMeshInstance3D
## Low, moving chevrons on a charge path. A shadow under each stripe
## keeps it readable against both green grass and a white floor.

const LIMIT := 20


func _init() -> void:
	name = "WarningLane"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bar := BoxMesh.new()
	bar.size = Vector3.ONE
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	bar.material = paint
	multimesh = MultiMesh.new()
	multimesh.use_colors = true
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = bar
	multimesh.instance_count = LIMIT * 4
	visible = false


func trace(at: Vector3, to: Vector3, ink: Color, phase: float, floor_y := Callable()) -> void:
	var path := to - at
	path.y = 0.0
	var distance := path.length()
	if distance < 0.45:
		hide()
		return
	show()
	var steps := clampi(roundi(distance / 1.34), 1, LIMIT)
	var forward := path.normalized()
	var right := Vector3.UP.cross(forward)
	var written := 0
	global_position = at
	for i in steps:
		var along := path * (i + 0.15 + fposmod(phase, 1.0) * 0.7) / steps
		var slope := 0.0
		if floor_y.is_valid():
			var point := at + along
			var ground: float = floor_y.call(point)
			if not is_finite(ground):
				continue
			along.y = ground - at.y
			var front: float = floor_y.call(point + forward * 0.28)
			if is_finite(front):
				slope = clampf((front - ground) / 0.28, -0.75, 0.75)
		var aim := (forward + Vector3.UP * slope).normalized()
		var up := aim.cross(right)
		for side: float in [-1.0, 1.0]:
			var dir := (right - aim * (0.65 * side)).normalized()
			var basis := Basis(dir, up, dir.cross(up))
			var centre := along + right * (0.265 * side)
			multimesh.set_instance_transform(written, Transform3D(basis.scaled_local(Vector3(0.78, 0.05, 0.235)), centre + up * 0.056))
			multimesh.set_instance_color(written, Look.INK)
			multimesh.set_instance_transform(written + 1, Transform3D(basis.scaled_local(Vector3(0.69, 0.05, 0.15)), centre + up * 0.087))
			multimesh.set_instance_color(written + 1, ink)
			written += 2
	multimesh.visible_instance_count = written
