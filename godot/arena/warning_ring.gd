class_name WarningRing
extends MultiMeshInstance3D
## A dotted outline of the actual danger area. The gold beads count down
## clockwise to coral. Fit each one to the ground, including ramps and gaps.

const BEADS := 36
const DARK := Color("a5204a")
const HOT := Color("ff4852")
const SOON := Color("ffd642")

var _points := PackedVector3Array()
var _last := Vector3.INF
var _wide := -1.0


func _init() -> void:
	name = "Warning"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dot := SphereMesh.new()
	dot.radius = 1
	dot.height = 2
	dot.radial_segments = 10
	dot.rings = 5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	dot.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = dot
	multimesh.instance_count = BEADS * 2
	_points.resize(BEADS)
	visible = false


func trace(at: Vector3, wide: float, countdown: float, floor_y := Callable()) -> void:
	var moved := not visible or _wide != wide or not _last.is_finite() or _last.distance_squared_to(at) > 0.0025
	visible = true
	if moved:
		_last = at
		_wide = wide
		global_position = at
	var beat := 0.5 + 0.5 * cos(TAU * 3.0 * countdown)
	var half := wide * PI / BEADS
	var written := 0
	for i in BEADS:
		var yaw := i * TAU / BEADS
		if moved:
			var point := Vector3(sin(yaw), 0.0, cos(yaw)) * wide
			if floor_y.is_valid():
				point.y = float(floor_y.call(point + at)) - at.y
			_points[i] = point
		var place := _points[i]
		if not place.is_finite() or absf(place.y) > 1.8:
			continue
		var ink := HOT if float(i) / BEADS <= countdown else SOON
		var big := 0.074 + 0.035 * beat + 0.026 * countdown
		var basis := Basis(Vector3.UP, yaw)
		var rim := Vector3(half * 0.9, 0.045, big + 0.032)
		multimesh.set_instance_transform(written, Transform3D(basis.scaled_local(rim), place + Vector3.UP * 0.058))
		multimesh.set_instance_color(written, DARK)
		var body := Vector3(half * 0.79, 0.055, big)
		multimesh.set_instance_transform(written + 1, Transform3D(basis.scaled_local(body), place + Vector3.UP * 0.084))
		multimesh.set_instance_color(written + 1, ink.lerp(Color.WHITE, beat * 0.17))
		written += 2
	multimesh.visible_instance_count = written
