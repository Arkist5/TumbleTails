class_name BattlementLook
extends Node3D
## The seven removable pieces of one castle. The wafer ramp stays in the static mesh.
## Collision, the decision to break and the time of the warning belong to the arena.

const RECOIL := 0.23
const CRACKS := preload("res://modes/castle/shaders/breach.gdshader")

var side: int
var _walls: Array[Wall] = []
var _cake := Tray.new()
var _wafer := Tray.new()
var _random := RandomNumberGenerator.new()


func setup(art: Dictionary, team: int) -> void:
	side = team
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var icing: ShaderMaterial = CastleLook.shared("sweet").duplicate()
	icing.set_shader_parameter(&"glaze", Color("bcdcff") if side == 0 else Color("ffc6be"))
	for index in CastleMap.PARAPETS.size():
		var key := "battlement%d_%d" % [side, index]
		var wall := Wall.new()
		wall.body = CastleLook.show_mesh(art[key], icing)
		wall.body.name = key
		add_child(wall.body)
		wall.box = wall.body.get_aabb()
		wall.along = Vector3.BACK if index == 0 or wall.box.size.z > wall.box.size.x else Vector3.RIGHT
		wall.cracks.shader = CRACKS
		wall.cracks.set_shader_parameter(&"centre", wall.box.get_center())
		wall.cracks.set_shader_parameter(&"along", wall.along)
		wall.cracks.set_shader_parameter(&"slice", index == 0)
		_walls.append(wall)
	_cake.setup(self, art["morsel%d" % side], 30)
	_wafer.setup(self, art.wafer_chip, 48)
	reset()


func reset() -> void:
	_random.seed = 3412 + side
	for wall in _walls:
		wall.body.visible = true
		wall.body.position = Vector3.ZERO
		wall.body.material_overlay = null
		wall.charge = 0.0
		wall.loss = 0.0
		wall.kick = 0.0
		wall.phase = 0.0
	_cake.clear()
	_wafer.clear()
	set_process(false)


func _intact(index: int) -> bool:
	return index >= 0 and index < _walls.size() and _walls[index].body.visible


func hurt(index: int, remaining: float, at: Vector3) -> void:
	if not _intact(index):
		return
	var wall := _walls[index]
	var point := wall.surface(at, side)
	wall.loss = 1.0 - clampf(remaining, 0.0, 1.0)
	wall.kick = RECOIL
	wall.cracks.set_shader_parameter(&"impact", point)
	wall.pose(0.0)
	if remaining > 0.0:
		_chips(wall, point, 6, 0.72)
	set_process(true)


func warn(index: int, amount: float) -> void:
	if not _intact(index):
		return
	var wall := _walls[index]
	var charge := clampf(amount, 0.0, 1.0)
	if wall.charge == charge:
		return
	wall.charge = charge
	wall.pose(0.0)
	if charge > 0.0:
		set_process(true)


func break_off(index: int, at: Vector3) -> void:
	if not _intact(index):
		return
	var wall := _walls[index]
	wall.body.visible = false
	wall.body.material_overlay = null
	_chips(wall, wall.surface(at, side), 18 if index == 0 else 9, 1.0)
	if index == 0:
		_open_slice(wall.box)
	else:
		_crumble(wall)
	set_process(true)


func _chips(wall: Wall, point: Vector3, count: int, power: float) -> void:
	var out := wall.normal
	var across := Vector3.UP.cross(out) if out.y == 0.0 else Vector3.RIGHT
	var up := Vector3.UP if out.y == 0.0 else Vector3.BACK
	for i in count:
		var fan := across * _random.randf_range(-1.0, 1.0) + up * _random.randf_range(-0.55, 0.85)
		var speed := (fan + out * _random.randf_range(0.3, 1.0)) * (5.1 * power) + Vector3.UP * 2.3
		var batch := _cake if i % 4 == 0 else _wafer
		var size := _random.randf_range(0.16, 0.39) * power
		batch.toss(_random, point + fan * 0.36, speed, size, _random.randf_range(0.32, 0.59))


func _open_slice(box: AABB) -> void:
	# Break from the wafer to the thin end, flinging both halves to the sides of the path.
	var back := Vector3.RIGHT * CastleMap.way(side)
	for i in 14:
		var toward := 1.0 if i % 2 else -1.0
		var t := (floorf(i * 0.5) + _random.randf_range(0.2, 0.8)) / 7.0
		var start := box.get_center() + back * (box.size.x * (t - 0.5))
		start.z += toward * _random.randf_range(0.3, 1.08)
		start.y = lerpf(t * CastleMap.HIGH, box.end.y, _random.randf_range(0.34, 0.92))
		var speed := Vector3(0, _random.randf_range(2.0, 4.5), toward * _random.randf_range(3.0, 5.8))
		speed -= back * _random.randf_range(0.8, 3.5)
		_cake.toss(_random, start, speed, _random.randf_range(0.72, 1.35), _random.randf_range(0.58, 0.86))


func _crumble(wall: Wall) -> void:
	var count := clampi(roundi(wall.box.size.dot(wall.along) / 0.68), 3, 9)
	var across := Vector3.UP.cross(wall.along)
	for i in count:
		var offset := wall.box.size * wall.along * ((i + 0.5) / count - 0.5)
		var speed := across * _random.randf_range(-3.3, 3.3) + wall.along * _random.randf_range(-1.6, 1.6)
		speed.y = _random.randf_range(1.8, 3.7)
		_cake.toss(_random, wall.box.get_center() + offset, speed, _random.randf_range(0.56, 1.08), 0.64)


func _process(delta: float) -> void:
	var active := false
	for wall in _walls:
		if wall.body.visible and (wall.kick > 0.0 or wall.charge > 0.0):
			wall.pose(delta)
			active = true
	_cake.advance(delta)
	_wafer.advance(delta)
	if not active and _cake.flying.is_empty() and _wafer.flying.is_empty():
		set_process(false)


class Wall:
	var body: MeshInstance3D
	var cracks := ShaderMaterial.new()
	var box: AABB
	var along: Vector3
	var normal: Vector3
	var loss := 0.0
	var kick := 0.0
	var charge := 0.0
	var phase := 0.0


	# Snap an impact slightly inside the collision box out to its closest face.
	func surface(at: Vector3, side: int) -> Vector3:
		var centre := box.get_center()
		var offset := (at - centre) if at.is_finite() else Vector3.ZERO
		var scaled := offset / box.size
		if scaled.length_squared() < 0.01:
			scaled = Vector3.LEFT * CastleMap.way(side) if along.z > 0.0 else Vector3.BACK * signf(centre.z)
		var axis := scaled.abs().max_axis_index()
		normal = Vector3.ZERO
		normal[axis] = signf(scaled[axis])
		offset[axis] = normal[axis] * box.size[axis] * 0.5
		return (centre + offset).clamp(box.position, box.end)


	func pose(delta: float) -> void:
		kick = maxf(kick - delta, 0.0)
		phase += delta * (10.0 + 9.0 * charge)
		var strength := kick / RECOIL
		var jolt := sin((1.0 - strength) * TAU * 1.7) * strength * strength
		body.position = -normal * (jolt * 0.072)
		body.position += (along * sin(phase * 3.2) + Vector3.UP * absf(sin(phase * 2.0))) * charge * 0.023
		body.material_overlay = cracks if maxf(loss, maxf(strength, charge)) > 0.0 else null
		cracks.set_shader_parameter(&"damage", loss)
		cracks.set_shader_parameter(&"warning", charge)
		cracks.set_shader_parameter(&"pulse", 0.5 + 0.5 * sin(phase))
		cracks.set_shader_parameter(&"flash", strength * strength)


class Crumb:
	var base: Vector3
	var speed: Vector3
	var axis: Vector3
	var angle: float
	var spin: float
	var shape: Vector3
	var life: float
	var age := 0.0


## One batch per mesh, regardless of how many walls fall at once. No physics bodies.
class Tray:
	var batch := MultiMesh.new()
	var flying: Array[Crumb] = []


	func setup(parent: Node3D, mesh: Mesh, limit: int) -> void:
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = limit
		batch.visible_instance_count = 0
		var view := MultiMeshInstance3D.new()
		view.multimesh = batch
		view.material_override = CastleLook.shared("sweet")
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(view)


	func clear() -> void:
		flying.clear()
		batch.visible_instance_count = 0


	func toss(random: RandomNumberGenerator, start: Vector3, velocity: Vector3, size: float, duration: float) -> void:
		var crumb := Crumb.new() if flying.size() < batch.instance_count else flying.pop_front() as Crumb
		crumb.base = start
		crumb.speed = velocity
		crumb.axis = Vector3(random.randf_range(-1, 1), 0.6, random.randf_range(-1, 1)).normalized()
		crumb.angle = random.randf_range(-0.6, 0.6)
		crumb.spin = random.randf_range(6.0, 14.0) * (1.0 if random.randf() > 0.5 else -1.0)
		crumb.shape = Vector3(random.randf_range(0.66, 1.18), random.randf_range(0.63, 1.2), 1.0) * size
		crumb.life = duration
		crumb.age = 0.0
		flying.append(crumb)


	func advance(delta: float) -> void:
		if flying.is_empty():
			return
		var count := 0
		for crumb in flying:
			crumb.age += delta
			if crumb.age >= crumb.life:
				continue
			var t := crumb.age
			var at := crumb.base + crumb.speed * t + Vector3.DOWN * (10.5 * t * t)
			var size := crumb.shape * (1.0 - smoothstep(0.61, 1.0, t / crumb.life))
			var turn := Basis(crumb.axis, crumb.angle + t * crumb.spin).scaled_local(size)
			batch.set_instance_transform(count, Transform3D(turn, at))
			flying[count] = crumb
			count += 1
		flying.resize(count)
		batch.visible_instance_count = count
