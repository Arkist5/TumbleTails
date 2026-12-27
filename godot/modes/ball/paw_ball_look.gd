class_name PawBallLook
extends Node3D
## The ball as you see it: patches, squash, the ribbon behind a big shot, and a ring on the floor
## under it so a high ball can still be read.

const LIFE := 0.34
const TEAMS: Array[Color] = [Color("49a2ff"), Color("ff5058")]

var ball: PawBall
var shown := true
## Overrides the ball while it is waiting to drop: 0 small, 1 full size.
var swell := 1.0

var _mesh := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _trail := MeshInstance3D.new()
var _ribbon := ImmediateMesh.new()
var _way := Vector3.UP
var _flat := 0.0
var _flat_speed := 0.0
var _points: Array[Array] = []
var _hot := 0.0
var _tint := Color.WHITE
var _clock := 0.0


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var sphere := SphereMesh.new()
	sphere.radius = PawBall.RADIUS
	sphere.height = PawBall.RADIUS * 2.0
	sphere.radial_segments = 72
	sphere.rings = 36
	_mesh.mesh = sphere
	_mesh.material_override = ParkLook.shared("ball")
	add_child(_mesh)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.4, 2.4)
	_ring.mesh = plane
	_ring.material_override = ParkLook.shared("spot")
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_trail.mesh = _ribbon
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	_trail.material_override = paint
	add_child(_trail)


func settle() -> void:
	_points.clear()
	_flat = 0.0
	_flat_speed = 0.0
	_hot = 0.0


## Pressed flat along `way`, 0 to about 0.4, then it wobbles back.
func squash(way: Vector3, amount: float) -> void:
	if way.length_squared() < 0.01 or amount < _flat * 0.8:
		return
	_way = way.normalized()
	_flat = amount
	_flat_speed = 0.0


func blaze(speed: float, team: int) -> void:
	_hot = clampf((speed - 8.0) / 10.0, 0.0, 1.0)
	_tint = TEAMS[team] if team >= 0 else Color.WHITE


func _process(delta: float) -> void:
	_clock += delta
	var at := ball.get_global_transform_interpolated()
	var steps := maxi(1, ceili(delta * 240.0))
	for step in steps:
		var bit := delta / steps
		_flat_speed += (-_flat * 900.0 - _flat_speed * 17.0) * bit
		_flat += _flat_speed * bit
	# Fast, it stretches along its path.
	var speed := ball.linear_velocity
	var thin := clampf(_flat, -0.3, 0.42)
	var way := _way
	if absf(thin) < 0.03 and speed.length() > 11.0:
		way = speed.normalized()
		thin = -clampf((speed.length() - 11.0) * 0.012, 0.0, 0.13)
	var along := 1.0 - thin
	var across := 1.0 / sqrt(maxf(along, 0.3))
	var press := Basis(
		Vector3(across, 0, 0) + way * way.x * (along - across),
		Vector3(0, across, 0) + way * way.y * (along - across),
		Vector3(0, 0, across) + way * way.z * (along - across))
	_mesh.visible = shown
	# Flattened on the floor it sinks to it, not into the air.
	var sink := way * thin * PawBall.RADIUS * 0.8 if thin > 0.0 else Vector3.ZERO
	_mesh.global_transform = Transform3D(press * at.basis.orthonormalized() * maxf(swell, 0.01), at.origin + sink)
	_draw_ring(at.origin)
	_draw_trail(at.origin, delta)


func _draw_ring(at: Vector3) -> void:
	var high := at.y - PawBall.RADIUS
	_ring.visible = shown and absf(at.x) < ParkMap.line + ParkMap.deep and high > 0.25
	if _ring.visible:
		_ring.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (0.75 + minf(high, 6.0) * 0.07)), Vector3(at.x, 0.035, at.z))
		_ring.set_instance_shader_parameter(&"strength", smoothstep(0.25, 1.6, high))


func _draw_trail(at: Vector3, delta: float) -> void:
	if not shown:
		_points.clear()
	elif ball.linear_velocity.length() > 9.5 and _hot > 0.0:
		_points.append([at, _clock, _hot])
	_hot = maxf(0.0, _hot - delta * 0.55)
	while _points and _clock - float(_points[0][1]) > LIFE:
		_points.pop_front()
	_ribbon.clear_surfaces()
	if _points.size() < 3:
		return
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	# A soft wide band in the shooter's colour and a bright one inside it.
	for layer: Array in [[0.74, 0.5, _tint], [0.34, 0.85, _tint.lerp(Color.WHITE, 0.75)]]:
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for index in _points.size():
			var here: Vector3 = _points[index][0]
			var next: Vector3 = _points[mini(index + 1, _points.size() - 1)][0]
			var before: Vector3 = _points[maxi(index - 1, 0)][0]
			var side := (next - before).cross(eye.global_position - here).normalized()
			var fresh := 1.0 - (_clock - float(_points[index][1])) / LIFE
			var colour: Color = layer[2]
			colour.a = float(layer[1]) * fresh * fresh * float(_points[index][2])
			for edge: float in [-1.0, 1.0]:
				_ribbon.surface_set_color(colour)
				_ribbon.surface_add_vertex(here + side * edge * PawBall.RADIUS * float(layer[0]) * (0.25 + 0.75 * fresh))
		_ribbon.surface_end()
