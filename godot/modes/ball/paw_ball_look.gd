class_name PawBallLook
extends Node3D
## The ball as you see it: patches, squash, the ribbon behind a big shot, and a ring on the floor
## under it so a high ball can still be read.

const LIFE := 0.34
const TRAIL_SAMPLES := 64
const TEAMS: Array[Color] = [Color("49a2ff"), Color("ff5058")]

var ball: PawBall
var shown := true
## Overrides the ball while it is waiting to drop: 0 small, 1 full size.
var swell := 1.0

var _mesh := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _trail := MeshInstance3D.new()
var _ribbon := ShaderMaterial.new()
var _path := PackedVector4Array()
var _lit := false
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
	# Build the surface with the pitch. A fast shot updates its centre
	# line without rebuilding two meshes or compiling a new material.
	var strip := ArrayMesh.new()
	var vertices := PackedVector3Array()
	for index in TRAIL_SAMPLES:
		vertices.append(Vector3(index, -1, 0))
		vertices.append(Vector3(index, 1, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_trail.mesh = strip
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	_ribbon.shader = preload("res://modes/ball/shaders/shot.gdshader")
	_path.resize(TRAIL_SAMPLES)
	_ribbon.set_shader_parameter(&"path", _path)
	_ribbon.set_shader_parameter(&"radius", PawBall.RADIUS)
	_trail.material_override = _ribbon
	add_child(_trail)


func settle() -> void:
	_points.clear()
	_put_away()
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
	if _points.size() < 3:
		_put_away()
		return
	# Keep the full tail in slow motion and on displays over 180 Hz.
	var count := mini(_points.size(), TRAIL_SAMPLES)
	var stride := float(_points.size() - 1) / float(count - 1)
	for i in count:
		var point := _points[roundi(i * stride)]
		var centre: Vector3 = point[0]
		var fresh := clampf(1.0 - (_clock - float(point[1])) / LIFE, 0.0, 1.0)
		_path[i] = Vector4(centre.x, centre.y, centre.z, fresh * sqrt(float(point[2])))
	_ribbon.set_shader_parameter(&"path", _path)
	_ribbon.set_shader_parameter(&"team", _tint)
	_ribbon.set_shader_parameter(&"stripe", _tint.lerp(Color.WHITE, 0.75))
	_ribbon.set_shader_parameter(&"samples", count)
	_lit = true


func _put_away() -> void:
	if _lit:
		_ribbon.set_shader_parameter(&"samples", 0)
		_lit = false
