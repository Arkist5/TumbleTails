class_name BossLook
extends Node3D
## Light, floor marks, bursts and everything in the attic that moves but does not matter.

const SHADERS := "res://modes/boss/shaders/"
const LAMP := Color(1.0, 0.80, 0.55)
const MOON := Color(0.52, 0.68, 1.0)

var arena: Node
var environment: Environment
var bursts := Bursts.new()
## 0 as it was, 1 his temper colours the room.
var temper := 0.0
var glory := 0.0

var _lamp: DirectionalLight3D
var _moon: DirectionalLight3D
var _treasure: OmniLight3D
var _marks: Array[BossMark] = []
var _waves: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _train: Array[Node3D] = []
var _wood := ShaderMaterial.new()
var _motes: GPUParticles3D
var _time := 0.0
var _temper := 0.0
var _debris: Array[RigidBody3D] = []


func setup(in_arena: Node) -> void:
	arena = in_arena
	add_child(bursts)
	_add_air()
	_add_lights()
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADERS + "mark.gdshader")
	for i in 5:
		var mark := BossMark.new(paint)
		_marks.append(mark)
		add_child(mark)
	var ripple := ShaderMaterial.new()
	ripple.shader = load(SHADERS + "wave.gdshader")
	for i in 4:
		var wave := MeshInstance3D.new()
		wave.mesh = PlaneMesh.new()
		wave.material_override = ripple
		wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		wave.visible = false
		wave.set_meta(&"age", 1.0)
		wave.set_meta(&"life", 1.0)
		_waves.append(wave)
		add_child(wave)
	var star := DizzyStars.star_mesh(Color("ffd21f"))
	for i in 5:
		var one := MeshInstance3D.new()
		one.mesh = star
		one.visible = false
		one.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_stars.append(one)
		add_child(one)


func _add_air() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.21, 0.25, 0.58)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.50, 0.55, 0.95)
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.08
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.055, 0.06, 0.17)
	environment.fog_density = 0.8
	environment.fog_depth_begin = 30.0
	environment.fog_depth_end = 85.0
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 1.5
	environment.ssao_light_affect = 0.1
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.15
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.12
	environment.adjustment_saturation = 1.16
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	# The lamp over the table, from the camera's left, so every face is lit.
	_lamp = DirectionalLight3D.new()
	_lamp.name = "Lamp"
	_lamp.light_color = LAMP
	_lamp.light_energy = 2.9
	_lamp.light_cull_mask = 1
	_lamp.shadow_enabled = true
	_lamp.shadow_blur = 1.3
	_lamp.shadow_bias = 0.04
	_lamp.shadow_normal_bias = 1.2
	_lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_lamp.directional_shadow_split_1 = 0.45
	_lamp.directional_shadow_max_distance = 48.0
	add_child(_lamp)
	_lamp.look_at_from_position(Vector3(-0.42, 1.0, 0.46), Vector3.ZERO)
	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.light_color = MOON
	_moon.light_energy = 1.7
	_moon.light_specular = 0.5
	add_child(_moon)
	_moon.look_at_from_position(Vector3(0.5, 0.55, -1.0), Vector3.ZERO)
	_treasure = OmniLight3D.new()
	_treasure.light_color = Color(1.0, 0.78, 0.32)
	_treasure.omni_range = 16.0
	_treasure.position = Vector3(0, 3.6, -8.4)
	_treasure.visible = false
	add_child(_treasure)


## Meshes that are only looked at.
func dress(art: Dictionary, paint: Material) -> void:
	_add_loft()
	var far := MeshInstance3D.new()
	far.mesh = art.attic
	far.material_override = paint
	far.layers = 2
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)
	var boards := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 130)
	boards.mesh = plane
	boards.position = Vector3(0, -8.0, -20)
	_wood.shader = load(SHADERS + "attic.gdshader")
	_wood.set_shader_parameter(&"grain_map", load("res://arena/textures/stone.png"))
	_wood.set_shader_parameter(&"loft_light", load("res://modes/boss/meshes/loft_light.png"))
	boards.material_override = _wood
	boards.layers = 2
	boards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boards)
	for i in 4:
		var wagon := MeshInstance3D.new()
		wagon.mesh = art.engine if i == 0 else art.car
		wagon.material_override = paint
		wagon.layers = 2
		wagon.scale = Vector3(0.84, 1.0, 1.0)
		wagon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 0:
			wagon.set_instance_shader_parameter(&"glow", Color(1.0, 0.72, 0.26, 0.22))
		wagon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(wagon)
		_train.append(wagon)
	_run_train()
	_motes = GPUParticles3D.new()
	_motes.amount = 90
	_motes.lifetime = 9.0
	_motes.preprocess = 9.0
	_motes.visibility_aabb = AABB(Vector3(-14, -4, -12), Vector3(28, 14, 24))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(12, 3.5, 9)
	move.gravity = Vector3.ZERO
	move.initial_velocity_min = 0.05
	move.initial_velocity_max = 0.3
	move.spread = 180.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.35
	move.scale_min = 0.4
	move.scale_max = 1.2
	_motes.process_material = move
	_motes.draw_pass_1 = RuinsLook._dot(0.05, Color(1.0, 0.86, 0.6, 0.5), 1.2)
	_motes.position = Vector3(0, 3.2, 0)
	add_child(_motes)


## One opaque surface, out of the play light and its shadow map.
func _add_loft() -> void:
	var scene: Node = (load("res://modes/boss/meshes/loft.glb") as PackedScene).instantiate()
	var source: MeshInstance3D = scene if scene is MeshInstance3D else scene.find_child("Loft", true, false)
	# Like the rest of the scenery, keep it a direct child for the attic timing pass.
	var loft := MeshInstance3D.new()
	loft.name = "Loft"
	loft.mesh = source.mesh
	scene.free()
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADERS + "loft.gdshader")
	paint.set_shader_parameter(&"grain_map", load("res://arena/textures/stone.png"))
	loft.material_override = paint
	loft.layers = 2
	loft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(loft)


func _run_train() -> void:
	for i in _train.size():
		# Approximate equal distances around the oval. Constant angular spacing
		# used to squeeze the wagons through one another at the tight turns.
		var phase := _time * 0.16 - i * 0.245
		var a := phase + 0.08 * sin(2.0 * phase) + 0.008 * sin(4.0 * phase)
		var at := Vector3(cos(a) * 13.8, -7.7, sin(a) * 13.8 * 0.72 - 2.0)
		var ahead := Vector3(-sin(a), 0, cos(a) * 0.72).normalized()
		_train[i].position = at
		_train[i].rotation.y = atan2(ahead.x, ahead.z)
		if i == 0:
			var spot := at + ahead * 2.95
			_wood.set_shader_parameter(&"headlight", Vector4(spot.x, spot.z, ahead.x, ahead.z))


# ---- Things that happen -----------------------------------------------------------------

func reset() -> void:
	for mark in _marks:
		mark.clear()
	for wave in _waves:
		wave.visible = false
		wave.set_meta(&"age", 1.0)
	stars_off()
	temper = 0.0
	_temper = 0.0
	glory = 0.0
	for bit in _debris:
		if is_instance_valid(bit):
			bit.queue_free()
	_debris.clear()


func mark() -> BossMark:
	for one in _marks:
		if one.is_free():
			return one
	_marks[0].clear()
	return _marks[0]


## A ring running out along the floor to this radius.
func wave(at: Vector3, radius: float, seconds: float) -> void:
	for one in _waves:
		if one.visible:
			continue
		one.visible = true
		one.position = at + Vector3.UP * 0.07
		one.scale = Vector3(radius, 1, radius)
		one.set_meta(&"age", 0.0)
		one.set_meta(&"life", seconds)
		return


func thump(at: Vector3, big: float) -> void:
	bursts.one(Bursts.Kind.FLASH, Color("fff0c8"), at + Vector3.UP * 0.2, Vector3.ZERO, 0.14, {size = 1.6 * big})
	var count := int(16 * big)
	for i in count:
		var turn := i * TAU / count + randf() * 0.3
		bursts.one(Bursts.Kind.PUFF, Effects.DUST[i % 3], at + Vector3(sin(turn), 0.1, cos(turn)) * 0.8 * big, Vector3(sin(turn), 0.18, cos(turn)) * randf_range(4.0, 7.0) * big, randf_range(0.4, 0.7), {size = 0.42 * big, drag = 4.0, growth = 2.0})
	bursts.spray(Bursts.Kind.STREAK, Effects.GOLD, int(8 * big), at + Vector3.UP * 0.2, Vector3.ZERO, 8.0, 7.0, 0.3, {size = 0.09, drag = 2.5, stretch = 5.0, gravity = 9.0})


func bonk(at: Vector3, way: Vector3, much: float) -> void:
	bursts.one(Bursts.Kind.FLASH, Color("fff6d0", 0.84), at, Vector3.ZERO, 0.13, {size = 0.62 + 0.72 * much})
	bursts.one(Bursts.Kind.RING, Color("fff2a8", 0.85), at, Vector3.ZERO, 0.3, {size = 0.38, growth = 2.4 + 2.1 * much})
	bursts.spray(Bursts.Kind.STAR, Effects.HOT, int(4 + 7 * much), at, -way, 5.0, 4.5, 0.5, {size = 0.2, gravity = 11.0, drag = 1.2, spin = 9.0})


## A blow that did nothing but ring.
func clink(at: Vector3) -> void:
	bursts.one(Bursts.Kind.RING, Color(1, 1, 1, 0.8), at, Vector3.ZERO, 0.2, {size = 0.3, growth = 2.0})
	bursts.spray(Bursts.Kind.PUFF, Effects.DUST, 3, at, Vector3.ZERO, 1.6, 0.8, 0.35, {size = 0.18, drag = 3.0, growth = 1.6})


func burst(at: Vector3, much: float) -> void:
	bursts.spray(Bursts.Kind.PUFF, Effects.DUST, int(8 * much), at, Vector3.ZERO, 3.0, 1.0, 0.45, {size = 0.34, drag = 3.4, growth = 1.8})
	bursts.spray(Bursts.Kind.STAR, Effects.GOLD, int(8 * much), at, Vector3.ZERO, 4.0, 4.0, 0.6, {size = 0.18, gravity = 9.0, spin = 8.0})


func steam(at: Vector3, way: Vector3) -> void:
	bursts.spray(Bursts.Kind.PUFF, [Color("ffffff"), Color("ffe3e0")], 2, at, way, 4.0, 1.4, 0.5, {size = 0.26, drag = 2.6, growth = 2.4})


func confetti(at: Vector3, count: int, spread: float, up := 9.0) -> void:
	for i in count:
		bursts.one(Bursts.Kind.CONFETTI, Effects.PARTY[i % Effects.PARTY.size()], at + Vector3(randf_range(-spread, spread) * 0.4, 0, randf_range(-0.6, 0.6)),
			Vector3(randf_range(-spread, spread), randf_range(up * 0.4, up), randf_range(0.0, spread)), randf_range(2.2, 4.0), {size = randf_range(0.07, 0.14), gravity = 5.0, drag = 1.1, spin = randf_range(-7.0, 7.0), delay = randf_range(0.0, 0.25)})


## Stars going round over his head.
func stars_at(at: Vector3, left: float) -> void:
	for i in _stars.size():
		var turn := _time * 3.4 + i * TAU / _stars.size()
		var one := _stars[i]
		one.visible = true
		one.global_position = at + Vector3(cos(turn) * 1.35, 0.18 * sin(turn * 2.0), sin(turn) * 1.35 * 0.8)
		one.rotation = Vector3(0, -turn * 1.7, 0.3)
		one.scale = Vector3.ONE * 0.36 * clampf(left * 2.0, 0.05, 1.0)


func stars_off() -> void:
	for one in _stars:
		one.visible = false


## A piece of him comes off and clatters away.
func throw_piece(piece: MeshInstance3D, speed: Vector3, spin: Vector3) -> void:
	var box := piece.mesh.get_aabb()
	var bit := RigidBody3D.new()
	bit.collision_layer = 0
	bit.collision_mask = Layers.WORLD
	bit.mass = 2.0
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size * 0.8
	holder.shape = shape
	bit.add_child(holder)
	var skin := MeshInstance3D.new()
	skin.mesh = piece.mesh
	skin.material_override = piece.material_override
	skin.position = -box.get_center()
	bit.add_child(skin)
	add_child(bit)
	bit.global_transform = piece.global_transform.orthonormalized().translated_local(box.get_center())
	bit.linear_velocity = speed
	bit.angular_velocity = spin
	_debris.append(bit)


func _process(delta: float) -> void:
	_time += delta
	for wave_ in _waves:
		if wave_.visible:
			var age: float = wave_.get_meta(&"age") + delta / float(wave_.get_meta(&"life"))
			wave_.set_meta(&"age", age)
			wave_.set_instance_shader_parameter(&"age", minf(age, 1.0))
			wave_.visible = age < 1.0
	_run_train()
	_temper = lerpf(_temper, temper, 1.0 - exp(-2.0 * delta))
	var throb := _temper * (0.8 + 0.2 * sin(_time * 5.0))
	_lamp.light_color = LAMP.lerp(Color(1.0, 0.60, 0.46), throb * 0.75)
	_lamp.light_energy = 2.9 - 0.35 * _temper
	environment.ambient_light_color = Color(0.50, 0.55, 0.95).lerp(Color(0.72, 0.42, 0.85), _temper * 0.7)
	_treasure.visible = glory > 0.01
	_treasure.light_energy = glory * 9.0


## 2 high, 1 medium, 0 low.
func set_quality(level: int) -> void:
	environment.ssao_enabled = level >= 2
	_lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	if _motes:
		_motes.amount_ratio = [0.25, 0.6, 1.0][level]
	if arena and arena.boss:
		arena.boss.rig.set_quality(level)
