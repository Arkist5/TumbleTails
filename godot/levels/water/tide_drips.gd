class_name TideDrips
extends Node3D
## What a wet animal leaves behind: drops running off its fur, spray when it shakes, and dark wet paw
## prints on the stone that dry in the sun. Two meshes drawn many times, thrown and faded by hand.

const DROPS := 180
const MARKS := 110
const PALE := Color("d9f3fb")
## Seconds a wet mark takes to dry.
const MARK_LIFE := 6.5

var sea: TideSea
var _drops: MultiMesh
var _marks: MultiMesh
var _at := PackedVector3Array()
var _speed := PackedVector3Array()
var _floor := PackedFloat32Array()
var _size := PackedFloat32Array()
var _mark_age := PackedFloat32Array()
var _mark_look: Array[Color] = []
var _mark_y := PackedFloat32Array()
var _next_drop := 0
var _next_mark := 0
var _owed := {}
var _flying := 0


func _init(the_sea: TideSea = null) -> void:
	sea = the_sea


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_drops = _many(DROPS, _drop_mesh(), false)
	_marks = _many(MARKS, _mark_mesh(), true)
	_at.resize(DROPS)
	_speed.resize(DROPS)
	_floor.resize(DROPS)
	_size.resize(DROPS)
	_mark_age.resize(MARKS)
	_mark_y.resize(MARKS)
	_mark_look.resize(MARKS)
	reset()
	Bus.stepped.connect(_stepped)


func reset() -> void:
	_owed.clear()
	if _drops == null:
		return
	_flying = 0
	for i in DROPS:
		_size[i] = 0.0
		_drops.set_instance_transform(i, _nowhere())
	for i in MARKS:
		_mark_age[i] = MARK_LIFE
		_marks.set_instance_transform(i, _nowhere())


## Called every tick for whoever is out of the water and still wet.
func run_off(fighter: Fighter, wet: float, delta: float) -> void:
	if _drops == null or wet < 0.12:
		return
	var shaking := fighter.motion.playing() == &"shake"
	var owed: float = _owed.get(fighter, 0.0) + delta * (75.0 if shaking else 26.0 * wet * wet)
	var middle := fighter.center()
	var moving := fighter.velocity()
	while owed >= 1.0:
		owed -= 1.0
		var turn := randf() * TAU
		var out := Vector3(sin(turn), 0, cos(turn))
		if shaking:
			var up := randf_range(-0.2, 0.75)
			_throw(middle + out * 0.4 + Vector3.UP * up, moving + out * randf_range(2.2, 4.8) + Vector3.UP * randf_range(0.6, 3.2), middle.y - 0.8, randf_range(0.026, 0.05))
		else:
			_throw(middle + out * randf_range(0.26, 0.42) + Vector3.UP * randf_range(-0.35, 0.45), moving * 0.6 + out * 0.25, middle.y - 0.8, randf_range(0.02, 0.036))
	_owed[fighter] = owed


func _stepped(fighter: Fighter, foot: Vector3, _running: bool) -> void:
	var wet := sea.wetness(fighter)
	if wet < 0.1 or sea.in_water(fighter):
		return
	_mark(foot, 0.5, fighter.facing, clampf(wet * 1.3, 0.0, 1.0), 0.0)


func _throw(at: Vector3, speed: Vector3, lands: float, size: float) -> void:
	var i := _next_drop
	_next_drop = (_next_drop + 1) % DROPS
	_at[i] = at
	_speed[i] = speed
	_floor[i] = lands
	_size[i] = size
	_flying += 1


## kind 0 is a paw print, anything more is a splat of its own shape.
func _mark(at: Vector3, size: float, turn: float, strength: float, kind: float) -> void:
	for raft in sea.rafts:
		# A print on a raft would stay behind when it drifts off.
		if at.y > raft.global_position.y and raft.global_position.distance_to(at) < 1.9:
			return
	var i := _next_mark
	_next_mark = (_next_mark + 1) % MARKS
	_mark_age[i] = 0.0
	_mark_y[i] = at.y
	_mark_look[i] = Color(strength, kind, 0, 0)
	_marks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3.ONE * size), at + Vector3.UP * (0.012 + 0.0002 * (i % 12))))


func _process(delta: float) -> void:
	var level := sea.map.level() if sea and sea.map else -9.0
	if _flying > 0:
		_flying = 0
		for i in DROPS:
			if _size[i] <= 0.0:
				continue
			_speed[i] += Vector3.DOWN * 14.0 * delta
			_at[i] += _speed[i] * delta
			if _at[i].y < maxf(_floor[i], level):
				if _floor[i] > level and _size[i] > 0.031:
					_splat(_at[i], _size[i])
				_size[i] = 0.0
				_drops.set_instance_transform(i, _nowhere())
				continue
			_flying += 1
			# Stretched along the way it falls.
			var long := clampf(_speed[i].length() * 0.22, 1.0, 2.4)
			var up := _speed[i].normalized()
			var side := up.cross(Vector3(0.31, 0.12, 0.94)).normalized()
			_drops.set_instance_transform(i, Transform3D(Basis(side * _size[i], up * _size[i] * long, side.cross(up) * _size[i]), _at[i]))
	for i in MARKS:
		if _mark_age[i] >= MARK_LIFE:
			continue
		_mark_age[i] += delta
		if _mark_age[i] >= MARK_LIFE or _mark_y[i] < level:
			_mark_age[i] = MARK_LIFE
			_marks.set_instance_transform(i, _nowhere())
			continue
		var look := _mark_look[i]
		look.b = _mark_age[i] / MARK_LIFE
		_marks.set_instance_custom_data(i, look)


## Where a drop lands is only worth a look at the floor when it is big enough to leave a spot.
func _splat(at: Vector3, size: float) -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.7, at + Vector3.DOWN * 0.7, Layers.WORLD))
	if hit and hit.normal.y > 0.93:
		_mark(hit.position, size * 6.5, randf() * TAU, 0.8, 1.0 + randf() * 9.0)


static func _nowhere() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.DOWN * 60.0)


func _many(count: int, mesh: Mesh, told_apart: bool) -> MultiMesh:
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.use_custom_data = told_apart
	out.mesh = mesh
	out.instance_count = count
	var show := MultiMeshInstance3D.new()
	show.multimesh = out
	show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 40, 60))
	show.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(show)
	return out


static func _drop_mesh() -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 8
	ball.rings = 4
	var paint := StandardMaterial3D.new()
	paint.albedo_color = PALE
	paint.roughness = 0.06
	paint.emission_enabled = true
	paint.emission = PALE
	paint.emission_energy_multiplier = 0.3
	ball.material = paint
	return ball


static func _mark_mesh() -> Mesh:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var paint := ShaderMaterial.new()
	paint.shader = load("res://levels/water/shaders/wet_mark.gdshader")
	sheet.material = paint
	return sheet
