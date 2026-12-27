class_name TideLook
extends Node3D
## Everything you see that is not solid: light, sky, the water itself, splashes, spray and palms.

const SHADERS := "res://levels/water/shaders/"
const LAGOON := "res://levels/water/meshes/lagoon.glb"
const RUINS := "res://arena/"
const SUN_WAY := Vector3(-0.72, 0.70, -0.30)
const POOL := 8

static var _materials := {}

var environment: Environment
var sun: DirectionalLight3D
var map: TideMap
var sea: TideSea
var _fill: DirectionalLight3D
var _water: MeshInstance3D
var _drops: Array[GPUParticles3D] = []
var _next := 0
var _rings: Array[Vector4] = []
var _ring_at := 0
var _bubbles: GPUParticles3D
var _spray: GPUParticles3D
var _lip_spray: GPUParticles3D
var _column: MeshInstance3D
var _spout_age := -1.0
var _dust: Array[GPUParticles3D] = []
var _spin := 0.0
var _motes: GPUParticles3D


static func material_for(key: String) -> Material:
	if key.ends_with("__leaf"):
		return _shared("palm")
	match key:
		"jet", "column", "water", "palm", "bed":
			return _shared(key)
		"raft", "urn", "float", "palm_wood", "shard0", "goods":
			return _shared("goods")
	return _shared("coral")


static func _shared(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var material := ShaderMaterial.new()
	var file: String = {palm = RUINS + "shaders/foliage.gdshader", column = SHADERS + "jet.gdshader", dust = RUINS + "shaders/dust.gdshader", bed = SHADERS + "coral.gdshader"}.get(kind, SHADERS + kind + ".gdshader")
	material.shader = load(file)
	material.set_shader_parameter(&"stone_map", load(RUINS + "textures/stone.png"))
	material.set_shader_parameter(&"cloud_map", load(RUINS + "textures/cloud.png"))
	match kind:
		"column":
			material.set_shader_parameter(&"column", true)
		"bed":
			material.set_shader_parameter(&"sand", 1.0)
		"palm":
			material.set_shader_parameter(&"sway", 0.22)
			material.set_shader_parameter(&"glow_through", 0.8)
	_materials[kind] = material
	return material


## Unit tube for jets: UV.y runs along it, the shader bends it.
static func tube() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 26
	var sides := 14
	for k in rows + 1:
		for i in sides + 1:
			var a := TAU * i / sides
			tool.set_uv(Vector2(float(i) / sides, float(k) / rows))
			tool.set_normal(Vector3(cos(a), sin(a), 0))
			tool.add_vertex(Vector3(cos(a), sin(a), 0))
	for k in rows:
		for i in sides:
			var a := k * (sides + 1) + i
			var b := a + sides + 1
			for v: int in [a, a + 1, b, b, a + 1, b + 1]:
				tool.add_index(v)
	return tool.commit()


func setup(the_map: TideMap, the_sea: TideSea) -> void:
	map = the_map
	sea = the_sea
	for i in POOL:
		_rings.append(Vector4(0, 0, 99, 0))
	_add_sky()
	_add_lights()
	_add_lagoon()
	_add_water()


func dress(art: Dictionary) -> void:
	for key: String in art:
		if key.begins_with("scenery") or key == "bed" or key == "palm_wood":
			var mesh := MeshInstance3D.new()
			mesh.name = key
			mesh.mesh = art[key]
			mesh.material_override = material_for(key)
			if key == "bed":
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mesh)
	for i in 6:
		_drops.append(_droplets(46, 1.1))
	for i in 3:
		_dust.append(_puff())
	_bubbles = _make_bubbles()
	_spray = _make_spray()
	_lip_spray = _make_lip_spray()
	_motes = _make_motes()
	_column = MeshInstance3D.new()
	_column.mesh = tube()
	_column.material_override = _shared("column")
	_column.custom_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 12, 6))
	_column.visible = false
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_column)


func _add_sky() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "sky.gdshader")
	material.set_shader_parameter(&"cloud_map", load(RUINS + "textures/cloud.png"))
	material.set_shader_parameter(&"sun_way", SUN_WAY)
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.46, 0.66, 0.90)
	environment.ambient_light_energy = 0.52
	environment.ambient_light_sky_contribution = 0.3
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 0.92
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.80, 0.92, 0.88)
	environment.fog_light_energy = 0.9
	environment.fog_sun_scatter = 0.2
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = 0.6
	environment.fog_depth_begin = 34.0
	environment.fog_depth_end = 130.0
	environment.fog_depth_curve = 0.9
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 1.5
	environment.ssao_light_affect = 0.1
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.5
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.14
	environment.adjustment_saturation = 1.2
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.80, 0.54)
	sun.light_energy = 5.05
	sun.light_specular = 0.62
	sun.shadow_enabled = true
	sun.shadow_blur = 0.9
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 50.0
	sun.look_at_from_position(SUN_WAY, Vector3.ZERO)
	add_child(sun)
	_fill = DirectionalLight3D.new()
	_fill.name = "Fill"
	_fill.light_color = Color(1.0, 0.90, 0.84)
	_fill.light_energy = 0.5
	_fill.light_specular = 0.1
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_fill.look_at_from_position(Vector3(0.45, 0.75, 1.0), Vector3.ZERO)
	add_child(_fill)


## One painted mesh below and beyond the arena. No bodies or lights in the distance.
func _add_lagoon() -> void:
	if not ResourceLoader.exists(LAGOON):
		return
	var scene := (load(LAGOON) as PackedScene).instantiate()
	scene.name = "Lagoon"
	var parts := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		parts.append(scene)
	var material := _shared("lagoon")
	material.set_shader_parameter(&"brink", map.brink)
	for part: MeshInstance3D in parts:
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(scene)


## One sheet: fine around the temple, coarse far out, and bent over the brink into the fall.
func _add_water() -> void:
	var xs := PackedFloat32Array()
	var x := -90.0
	while x < 90.0:
		xs.append(x)
		x += 0.45 if absf(x + 0.2) < 13.0 else 1.2 if absf(x) < 24.0 else 6.0
	xs.append(90.0)
	var rows := PackedVector2Array()
	var z := -110.0
	while z < map.brink - 0.01:
		rows.append(Vector2(z, 0))
		z += 0.45 if z > -11.0 else 1.2 if z > -24.0 else 6.0
	rows.append(Vector2(map.brink, 0))
	for k in range(1, 25):
		var t := k * 0.052
		rows.append(Vector2(map.brink + 1.5 * t, -9.0 * t * t))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows:
		for at in xs:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(at, -row.y))
			tool.add_vertex(Vector3(at, row.y, row.x))
	for k in rows.size() - 1:
		for i in xs.size() - 1:
			var a := k * xs.size() + i
			var b := a + xs.size()
			for v: int in [a, a + 1, b, b, a + 1, b + 1]:
				tool.add_index(v)
	_water = MeshInstance3D.new()
	_water.name = "Water"
	_water.mesh = tool.commit()
	_water.material_override = _shared("water")
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.extra_cull_margin = 4.0
	_water.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_water)
	_shared("water").set_shader_parameter(&"brink", map.brink)


static func _dot_mesh(size: float, tint: Color, power := 1.0) -> QuadMesh:
	return RuinsLook._dot(size, tint, power)


static func _fade() -> CurveTexture:
	var curve := Curve.new()
	for p: Vector2 in [Vector2(0, 0.2), Vector2(0.08, 1), Vector2(0.6, 0.8), Vector2(1, 0)]:
		curve.add_point(p)
	var out := CurveTexture.new()
	out.curve = curve
	return out


func _emitter(amount: int, life: float, box: AABB, card: Mesh) -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.amount = amount
	out.lifetime = life
	out.visibility_aabb = box
	out.draw_pass_1 = card
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move := ParticleProcessMaterial.new()
	move.alpha_curve = _fade()
	move.scale_min = 0.5
	move.scale_max = 1.5
	out.process_material = move
	add_child(out)
	return out


func _droplets(amount: int, life: float) -> GPUParticles3D:
	var out := _emitter(amount, life, AABB(Vector3(-5, -3, -5), Vector3(10, 12, 10)), _dot_mesh(0.17, Color(0.88, 0.98, 1.0, 0.95), 1.15))
	out.one_shot = true
	out.explosiveness = 0.93
	out.emitting = false
	var move: ParticleProcessMaterial = out.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	move.emission_ring_axis = Vector3.UP
	move.emission_ring_radius = 0.45
	move.emission_ring_inner_radius = 0.2
	move.emission_ring_height = 0.05
	move.direction = Vector3.UP
	move.spread = 38.0
	move.initial_velocity_min = 2.2
	move.initial_velocity_max = 5.6
	move.radial_velocity_min = 0.6
	move.radial_velocity_max = 1.6
	move.gravity = Vector3(0, -12, 0)
	return out


func _make_bubbles() -> GPUParticles3D:
	var out := _emitter(70, 1.5, AABB(Vector3(-9, -2, -7), Vector3(18, 6, 16)), _dot_mesh(0.2, Color(0.8, 0.98, 1.0, 0.8), 1.1))
	out.emitting = false
	out.position = Vector3(-0.6, 0.05, 1.0)
	var move: ParticleProcessMaterial = out.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(6.2, 0.02, 4.8)
	move.direction = Vector3.UP
	move.spread = 12.0
	move.initial_velocity_min = 0.4
	move.initial_velocity_max = 1.4
	move.gravity = Vector3(0, 0.2, 0)
	return out


func _make_spray() -> GPUParticles3D:
	var out := _emitter(90, 2.6, AABB(Vector3(-34, -14, -4), Vector3(68, 20, 16)), _dot_mesh(1.9, Color(0.93, 0.98, 1.0, 0.20)))
	out.preprocess = 2.6
	out.position = Vector3(0, -6.6, map.brink + 3.0)
	var move: ParticleProcessMaterial = out.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(24, 0.6, 1.2)
	move.direction = Vector3(0, 1, 0.5)
	move.spread = 30.0
	move.initial_velocity_min = 0.8
	move.initial_velocity_max = 2.4
	move.gravity = Vector3(0.2, -0.2, 0)
	return out


## White breath off the lip itself, so the edge can be seen from anywhere on the court.
func _make_lip_spray() -> GPUParticles3D:
	var out := _emitter(110, 1.5, AABB(Vector3(-20, -4, -3), Vector3(40, 9, 8)), _dot_mesh(1.0, Color(0.96, 1.0, 1.0, 0.26)))
	out.preprocess = 1.5
	var move: ParticleProcessMaterial = out.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(15, 0.1, 0.35)
	move.direction = Vector3(0, 1, 0.35)
	move.spread = 24.0
	move.initial_velocity_min = 0.8
	move.initial_velocity_max = 2.0
	move.gravity = Vector3(0, -2.2, 0.8)
	return out


func _make_motes() -> GPUParticles3D:
	var out := _emitter(80, 8.0, AABB(Vector3(-16, -4, -12), Vector3(32, 14, 24)), _dot_mesh(0.05, Color(1.0, 0.92, 0.7, 0.8), 1.5))
	out.preprocess = 8.0
	out.position = Vector3(0, 3, 0)
	var move: ParticleProcessMaterial = out.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(13, 3, 9)
	move.gravity = Vector3(0.06, 0.02, 0.05)
	move.spread = 180.0
	move.initial_velocity_max = 0.2
	return out


func _puff() -> GPUParticles3D:
	var out := _emitter(34, 2.4, AABB(Vector3(-7, -9, -7), Vector3(14, 14, 14)), _dot_mesh(1.5, Color(0.96, 0.95, 0.9, 0.5)))
	out.one_shot = true
	out.explosiveness = 0.8
	out.emitting = false
	var move: ParticleProcessMaterial = out.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(1.8, 0.3, 1.8)
	move.spread = 90.0
	move.initial_velocity_min = 0.8
	move.initial_velocity_max = 3.0
	move.damping_min = 1.0
	move.damping_max = 2.0
	move.gravity = Vector3(0, -0.6, 0)
	return out


## Run every effect once where nobody can see it, so its shader is ready before the round needs it.
func warm_up() -> void:
	for burst: GPUParticles3D in _drops + _dust:
		burst.position = Vector3(0, -40, 0)
		burst.restart()


func reset() -> void:
	_spout_age = -1.0
	_spin = 0.0
	if _column:
		_column.visible = false
	for i in POOL:
		_rings[i] = Vector4(0, 0, 99, 0)


## A ring on the water and a crown of drops.
func splash(at: Vector3, power: float) -> void:
	_rings[_ring_at] = Vector4(at.x, at.z, 0.0, power)
	_ring_at = (_ring_at + 1) % POOL
	if _drops.is_empty() or power < 0.35:
		return
	var burst := _drops[_next]
	_next = (_next + 1) % _drops.size()
	burst.position = at
	burst.amount_ratio = clampf(power, 0.35, 1.0)
	burst.speed_scale = 1.0
	burst.restart()


## A paddling paw. Never takes the place of a ring that is still spreading.
func ripple(at: Vector3, power: float) -> void:
	if _rings[_ring_at].z >= 1.0:
		splash(at, power)


func spout(at: Vector3) -> void:
	_spout_age = 0.0
	_column.position = at
	for i in 3:
		var a := TAU * i / 3.0
		splash(at + Vector3(cos(a), i * 1.1, sin(a)) * 0.8, 1.4)


func crumble(at: Vector3) -> void:
	if _dust.is_empty():
		return
	var puff: GPUParticles3D = _dust.pop_front()
	_dust.append(puff)
	puff.position = at
	puff.restart()


func _process(delta: float) -> void:
	if map == null:
		return
	var level := map.level()
	var phase := map.phase()
	var water := _shared("water")
	_water.position.y = level
	# Only what is on the water right now goes to the shader: it walks these lists for every pixel.
	var rings: Array[Vector4] = []
	for i in POOL:
		_rings[i].z += delta
		if _rings[i].z < 1.0:
			rings.append(_rings[i])
	var swimmers: Array[Vector4] = []
	for fighter in Fighter.all:
		if swimmers.size() < 8 and fighter.state != Fighter.State.OUT and sea.in_water(fighter):
			var at := fighter.center()
			swimmers.append(Vector4(at.x, at.z, at.y, 0))
	water.set_shader_parameter(&"ring_count", rings.size())
	water.set_shader_parameter(&"swimmer_count", swimmers.size())
	rings.resize(POOL)
	swimmers.resize(8)
	_spin += delta * (1.0 + 5.0 * sea.whirl)
	water.set_shader_parameter(&"level", level)
	_shared("lagoon").set_shader_parameter(&"level", level)
	water.set_shader_parameter(&"rush", 1.0 if phase == TideMap.Phase.RISING or phase == TideMap.Phase.FALLING else 0.0)
	water.set_shader_parameter(&"rings", rings)
	water.set_shader_parameter(&"swimmers", swimmers)
	water.set_shader_parameter(&"whirl", Vector4(map.data.whirl[0], map.data.whirl[1], sea.whirl, _spin))
	var warn := 0.0
	if phase == TideMap.Phase.WARNING or phase == TideMap.Phase.RISING:
		warn = 1.0
	for kind: String in ["coral", "bed", "goods"]:
		var stone := _shared(kind)
		stone.set_shader_parameter(&"level", level)
		stone.set_shader_parameter(&"mark", map.high_mark())
		stone.set_shader_parameter(&"mark_glow", warn)
	if _lip_spray:
		_lip_spray.position = Vector3(0, level - 0.25, map.brink + 0.35)
		_lip_spray.emitting = level > 0.05 and _spray.amount_ratio > 0.0
	if _bubbles:
		_bubbles.emitting = phase == TideMap.Phase.WARNING
	if _spout_age >= 0.0:
		_spout_age += delta
		_column.visible = _spout_age < 1.35
		_column.set_instance_shader_parameter(&"head", sin(clampf(_spout_age / 1.35, 0.0, 1.0) * PI) * 6.2 + 0.05)
		_column.set_instance_shader_parameter(&"tail", smoothstep(0.7, 1.35, _spout_age))


## 2 high, 1 medium, 0 low. Sets the viewport's edge smoothing and mesh detail as well.
func set_quality(level: int) -> void:
	environment.ssao_enabled = level >= 2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	ShadowDetail.sun(level, [2048, 3072, 4096][level])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	_shared("lagoon").set_shader_parameter(&"glints", level >= 1)
	if _spray:
		_spray.amount_ratio = [0.0, 0.6, 1.0][level]
		_motes.amount_ratio = [0.0, 0.5, 1.0][level]
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = [4.0, 2.0, 1.0][level]
