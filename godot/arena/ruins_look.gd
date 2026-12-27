class_name RuinsLook
extends Node3D
## Everything you see that is not solid: light, sky, mist, plants, cloth, lanterns, dust.

const SHADERS := "res://arena/shaders/"
const Belfry := preload("res://arena/belfry.gd")
const SUN_WAY := Vector3(-0.80, 0.74, -0.16)
const SUN_COLOUR := Color(1.0, 0.75, 0.46)
const LANTERNS := [Vector3(-5.6, 6.65, -7.35), Vector3(-2.9, 7.75, -4.95), Vector3(10.6, 6.4, -9.2), Vector3(12.2, 5.7, -7.3)]
const FLAG_LINES := [[Vector3(-7.6, 6.4, -9.9), Vector3(11.6, 8.0, -10.2), 2.3, 26], [Vector3(-7.9, 5.2, -9.6), Vector3(-13.5, 4.5, -6.9), 0.7, 8]]

static var _materials := {}

var environment: Environment
var sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _mist: MeshInstance3D
var _wisps: MeshInstance3D
var _dust: Array[GPUParticles3D] = []
var _chips: Array[GPUParticles3D] = []
var _dust_at := 0
var _trickle := {}
var _extras: Array[GeometryInstance3D] = []
var _motes: GPUParticles3D
var _leaves: GPUParticles3D
var _lights: Array[OmniLight3D] = []
var _swinging: Array[Node3D] = []
var _fighters: Array[Fighter] = []
var _look_again := 0.0
var _grass: Array[MultiMeshInstance3D] = []
var _belfry: Belfry


static func material_for(key: String) -> Material:
	if key.ends_with("__leaf"):
		return _shared("ivy")
	match key:
		"bell", "link", "bench", "gong", "scenery_metal", "tree_wood", "lantern":
			return _shared("craft")
		"pot":
			return _shared("pot")
		"far":
			return _shared("far")
	return _shared("stone")


static func _shared(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var material := ShaderMaterial.new()
	var file: String = {ivy = "foliage", tree = "foliage", pine = "foliage", pot = "craft", wisps = "mist"}.get(kind, kind)
	material.shader = load(SHADERS + file + ".gdshader")
	match kind:
		"stone", "craft", "pot", "far":
			material.set_shader_parameter(&"stone_map", load("res://arena/textures/stone.png"))
			material.set_shader_parameter(&"moss_map", load("res://arena/textures/moss.png"))
			material.set_shader_parameter(&"pot", kind == "pot")
		"dust", "shaft":
			material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
		"mist", "wisps":
			material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
			material.set_shader_parameter(&"sun_way", SUN_WAY)
		"tree":
			material.set_shader_parameter(&"puff_centre", Vector3(12.4, 6.6, -9.2))
			material.set_shader_parameter(&"puff", 0.62)
			material.set_shader_parameter(&"sway", 0.12)
			material.set_shader_parameter(&"glow_through", 0.9)
	if kind == "wisps":
		material.set_shader_parameter(&"cover", 0.0)
		material.set_shader_parameter(&"swell", 1.1)
		material.set_shader_parameter(&"drift", 2.4)
		material.set_shader_parameter(&"softness", 3.0)
	_materials[kind] = material
	return material


func setup(_map: RuinsMap) -> void:
	_add_sky()
	_add_lights()
	_mist = _add_mist("mist", 0.0)
	_wisps = _add_mist("wisps", 0.75)


func dress(art: Dictionary) -> void:
	for key: String in ["scenery", "scenery_metal", "scenery__leaf", "tree_wood", "far"]:
		_place(art, key, material_for(key))
	_place(art, "tree_leaf", _shared("tree"))
	_place(art, "far_leaf", _shared("pine"))
	if art.is_empty():
		return
	_belfry = Belfry.new()
	_belfry.build(_shared("far"), _shared("pine"))
	add_child(_belfry)
	_hang_lanterns(art["lantern"])
	_string_flags(art["flag"])
	_release_birds(art["bird"])
	_let_light_in()
	_float_motes()
	_drop_leaves(art["leafbit"])
	_make_dust(art["shard0"])


func _place(art: Dictionary, key: String, material: Material) -> void:
	if not art.has(key):
		return
	var mesh := MeshInstance3D.new()
	mesh.name = key
	mesh.mesh = art[key]
	mesh.material_override = material
	if key.begins_with("far"):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## Grass for one stone, placed where its moss is thickest. It goes down with the stone.
func grass_for(points: Array, mesh: Mesh) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = points.size()
	for i in points.size():
		var p: Array = points[i]
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, p[3]).scaled(Vector3.ONE * float(p[4])), Vector3(p[0], p[1] - 0.01, p[2])))
		many.set_instance_custom_data(i, Color(fposmod(p[3] * 7.3, 1.0), 0, 0, 0))
	var out := MultiMeshInstance3D.new()
	out.multimesh = many
	out.material_override = _shared("grass")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grass.append(out)
	return out


func _add_sky() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "sky.gdshader")
	material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.60, 0.58, 0.80)
	environment.ambient_light_energy = 0.62
	environment.ambient_light_sky_contribution = 0.35
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 0.94
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(1.0, 0.80, 0.54)
	environment.fog_light_energy = 0.9
	environment.fog_sun_scatter = 0.25
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = 0.75
	environment.fog_depth_begin = 29.0
	environment.fog_depth_end = 170.0
	environment.fog_depth_curve = 0.8
	environment.fog_sky_affect = 0.0
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.0022
	environment.volumetric_fog_albedo = Color(1.0, 0.86, 0.72)
	environment.volumetric_fog_anisotropy = 0.62
	environment.volumetric_fog_length = 60.0
	environment.volumetric_fog_ambient_inject = 0.15
	environment.volumetric_fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 1.6
	environment.ssao_light_affect = 0.1
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.6
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.15
	environment.adjustment_saturation = 1.17
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = SUN_COLOUR
	sun.light_energy = 6.35
	sun.light_volumetric_fog_energy = 1.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 48.0
	sun.look_at_from_position(SUN_WAY, Vector3.ZERO)
	add_child(sun)
	# Cool sky light from the camera side, so faces are never lost in the backlight.
	_fill = DirectionalLight3D.new()
	_fill.name = "Fill"
	_fill.light_color = Color(0.92, 0.89, 1.0)
	_fill.light_energy = 0.8
	_fill.light_specular = 0.2
	_fill.light_volumetric_fog_energy = 0.0
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_fill.look_at_from_position(Vector3(0.45, 0.75, 1.0), Vector3.ZERO)
	add_child(_fill)


func _add_mist(kind: String, lift: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 420) if kind == "mist" else Vector2(130, 110)
	plane.subdivide_width = 150 if kind == "mist" else 70
	plane.subdivide_depth = 150 if kind == "mist" else 60
	var mesh := MeshInstance3D.new()
	mesh.name = kind.capitalize()
	mesh.mesh = plane
	mesh.material_override = _shared(kind)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta(&"lift", lift)
	mesh.position.z = -90.0 if kind == "mist" else -18.0
	mesh.sorting_offset = -40.0 if kind == "mist" else -30.0
	mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mesh)
	return mesh


func _hang_lanterns(mesh: Mesh) -> void:
	for spot: Vector3 in LANTERNS:
		var lantern := MeshInstance3D.new()
		lantern.mesh = mesh
		lantern.scale = Vector3.ONE * 1.15
		lantern.material_override = _shared("craft")
		lantern.position = spot
		lantern.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(lantern)
		_swinging.append(lantern)
		_glow(lantern, Vector3(0, -0.4, 0), 2.2, 5.5)
	for spot: Vector3 in [Vector3(9.5, 4.15, -10.3), Vector3(4.9, 4.1, -9.9)]:
		_glow(self, spot, 2.0, 5.0)


func _glow(parent: Node3D, at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.60, 0.26)
	light.light_energy = energy
	light.omni_range = reach
	light.light_volumetric_fog_energy = 0.6
	light.position = at
	parent.add_child(light)
	_lights.append(light)


func _string_flags(mesh: Mesh) -> void:
	var places: Array[Transform3D] = []
	var rope := SurfaceTool.new()
	rope.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for line: Array in FLAG_LINES:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		var sag: float = line[2]
		var count: int = line[3]
		var at := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		for i in count:
			var here: Vector3 = at.call((i + 0.5) / count)
			var way: Vector3 = (at.call((i + 0.6) / count) - here).normalized()
			var face := way.cross(Vector3.UP).normalized() * -1.0
			places.append(Transform3D(Basis(-way, Vector3.UP, face).orthonormalized(), here))
		for i in 41:
			var p: Vector3 = at.call(i / 40.0)
			for side: float in [-0.012, 0.012]:
				rope.set_color(Color(1, 1, 0.3))
				rope.set_normal(Vector3(0, 0, 1))
				rope.add_vertex(p + Vector3(0, side, 0))
				if (i == 0 and side < 0.0) or (i == 40 and side > 0.0):
					rope.add_vertex(p + Vector3(0, side, 0))
	var string := MeshInstance3D.new()
	string.mesh = rope.commit()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.24, 0.16, 0.13)
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	string.material_override = plain
	add_child(string)
	var custom: Array[Color] = []
	var chance := RandomNumberGenerator.new()
	chance.seed = 4
	for i in places.size():
		custom.append(Color(chance.randf(), i % 5, chance.randf(), 0))
	_many(mesh, _shared("cloth"), places, custom, "Flags")


func _many(mesh: Mesh, material: Material, places: Array[Transform3D], custom: Array[Color], label: String) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_custom_data(i, custom[i])
	var out := MultiMeshInstance3D.new()
	out.name = label
	out.multimesh = many
	out.material_override = material
	add_child(out)
	_extras.append(out)
	return out


func _release_birds(mesh: Mesh) -> void:
	var places: Array[Transform3D] = []
	var custom: Array[Color] = []
	var chance := RandomNumberGenerator.new()
	chance.seed = 9
	for flock in 3:
		var lead := chance.randf()
		var reach := chance.randf()
		for i in 5:
			places.append(Transform3D.IDENTITY)
			custom.append(Color(lead + i * 0.011 + chance.randf() * 0.006, clampf(reach + chance.randf_range(-0.08, 0.08), 0, 1), chance.randf(), flock * 0.3))
	var birds := _many(mesh, _shared("bird"), places, custom, "Birds")
	birds.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 30, 90))
	birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Beams of sun slanting in past the arch and through the tree.
func _let_light_in() -> void:
	var beam := QuadMesh.new()
	beam.size = Vector2(1, 1)
	var down := -SUN_WAY.normalized()
	var places: Array[Transform3D] = []
	var custom: Array[Color] = []
	for spot: Array in [[Vector3(-6.0, 4.6, -7.5), 1.9], [Vector3(-3.4, 4.2, -5.6), 2.6], [Vector3(-0.6, 3.6, -5.2), 1.6], [Vector3(1.9, 3.4, -6.2), 2.4], [Vector3(-8.6, 3.6, -3.5), 2.2], [Vector3(5.4, 5.2, -8.6), 1.8], [Vector3(9.4, 5.4, -7.0), 2.3]]:
		var across := down.cross(Vector3(0, 0.35, 1)).normalized()
		places.append(Transform3D(Basis(across * float(spot[1]), -down * 13.0, across.cross(-down).normalized()), spot[0]))
		custom.append(Color(places.size() * 0.137, 0, 0, 0))
	var beams := _many(beam, _shared("shaft"), places, custom, "Shafts")
	beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _float_motes() -> void:
	_motes = GPUParticles3D.new()
	_motes.name = "Motes"
	_motes.amount = 150
	_motes.lifetime = 9.0
	_motes.preprocess = 9.0
	_motes.visibility_aabb = AABB(Vector3(-16, -4, -12), Vector3(32, 16, 24))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(13, 4, 9)
	move.gravity = Vector3(0.05, 0.03, 0.02)
	move.initial_velocity_min = 0.05
	move.initial_velocity_max = 0.2
	move.spread = 180.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.5
	move.turbulence_noise_scale = 3.0
	move.scale_min = 0.4
	move.scale_max = 1.3
	move.alpha_curve = _fade()
	_motes.process_material = move
	_motes.position = Vector3(0, 3.0, -1)
	_motes.draw_pass_1 = _dot(0.045, Color(1.0, 0.80, 0.45, 0.9), 1.8)
	add_child(_motes)


func _drop_leaves(mesh: Mesh) -> void:
	_leaves = GPUParticles3D.new()
	_leaves.name = "Leaves"
	_leaves.amount = 26
	_leaves.lifetime = 9.0
	_leaves.preprocess = 9.0
	_leaves.visibility_aabb = AABB(Vector3(-32, -14, -10), Vector3(40, 22, 26))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 2.6
	move.gravity = Vector3(-0.55, -0.5, 0.28)
	move.initial_velocity_max = 0.4
	move.initial_velocity_min = 0.1
	move.particle_flag_rotate_y = true
	move.angular_velocity_min = -160.0
	move.angular_velocity_max = 160.0
	move.angle_max = 360.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 1.6
	move.turbulence_noise_scale = 2.2
	move.color_initial_ramp = _ramp([Color(0.86, 0.22, 0.1), Color(0.95, 0.5, 0.14), Color(0.7, 0.12, 0.13)])
	_leaves.process_material = move
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.backlight_enabled = true
	paint.backlight = Color(0.5, 0.2, 0.08)
	mesh = mesh.duplicate()
	mesh.surface_set_material(0, paint)
	_leaves.draw_pass_1 = mesh
	_leaves.position = Vector3(12.0, 7.0, -8.4)
	add_child(_leaves)


func _fade() -> CurveTexture:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.2, 1))
	curve.add_point(Vector2(0.7, 0.8))
	curve.add_point(Vector2(1, 0))
	var out := CurveTexture.new()
	out.curve = curve
	return out


static func _ramp(colours: Array) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray(colours)
	var offsets := PackedFloat32Array()
	for i in colours.size():
		offsets.append(float(i) / maxf(1.0, colours.size() - 1.0))
	gradient.offsets = offsets
	var out := GradientTexture1D.new()
	out.gradient = gradient
	return out


static func _dot(size: float, tint: Color, power: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 64
	soft.height = 64
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	soft.gradient = gradient
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = soft
	paint.albedo_color = Color(tint.r * power, tint.g * power, tint.b * power, tint.a)
	quad.material = paint
	return quad


func _make_dust(bit: Mesh) -> void:
	for i in 5:
		_dust.append(_puff(40, 3.0, 1.0))
		_chips.append(_spill(bit))
	var stones: Dictionary = get_parent().stones
	for id: StringName in stones:
		_trickle[id] = _puff(26, 1.2, 0.0)
		_trickle[id].position = stones[id].position + Vector3(0, -0.15, 0)


func _puff(amount: int, life: float, burst: float) -> GPUParticles3D:
	var puff := GPUParticles3D.new()
	puff.amount = amount
	puff.lifetime = life
	puff.one_shot = burst > 0.5
	puff.explosiveness = 0.75 * burst
	puff.emitting = false
	puff.visibility_aabb = AABB(Vector3(-7, -9, -7), Vector3(14, 14, 14))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(2.2, 0.25, 2.0)
	move.direction = Vector3.UP
	move.spread = 80.0
	move.initial_velocity_min = 0.6 if burst > 0.5 else 0.1
	move.initial_velocity_max = 2.8 if burst > 0.5 else 0.5
	move.gravity = Vector3(0.3, -0.7, 0.1) if burst > 0.5 else Vector3(0.1, -2.4, 0)
	move.damping_min = 0.8
	move.damping_max = 1.6
	move.scale_min = 0.6
	move.scale_max = 1.8
	move.alpha_curve = _fade()
	move.angle_max = 360.0
	puff.process_material = move
	var card := QuadMesh.new()
	card.size = Vector2.ONE * (1.9 if burst > 0.5 else 0.7)
	card.material = _shared("dust")
	puff.draw_pass_1 = card
	add_child(puff)
	return puff


func _spill(bit: Mesh) -> GPUParticles3D:
	var chips := GPUParticles3D.new()
	chips.amount = 34
	chips.lifetime = 2.4
	chips.one_shot = true
	chips.explosiveness = 0.85
	chips.emitting = false
	chips.visibility_aabb = AABB(Vector3(-8, -14, -8), Vector3(16, 20, 16))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(2.4, 0.1, 2.2)
	move.direction = Vector3.UP
	move.spread = 50.0
	move.initial_velocity_min = 1.0
	move.initial_velocity_max = 5.0
	move.gravity = Vector3(0, -15, 0)
	move.angle_max = 360.0
	move.angular_velocity_min = -400.0
	move.angular_velocity_max = 400.0
	move.particle_flag_rotate_y = true
	move.scale_min = 0.12
	move.scale_max = 0.55
	chips.process_material = move
	chips.draw_pass_1 = bit
	chips.material_override = _shared("stone")
	add_child(chips)
	return chips


## Run every effect once where nobody can see it, so its shader is ready before the round needs it.
func warm_up() -> void:
	for puff: GPUParticles3D in _dust + _chips:
		puff.position = Vector3(0, -40, 0)
		puff.restart()


func reset() -> void:
	if _belfry:
		_belfry.reset()
	for id: StringName in _trickle:
		_trickle[id].emitting = false


## Dust runs out of the seams of a stone that is about to go.
func shake(id: StringName, amount: float) -> void:
	if _trickle.has(id):
		_trickle[id].emitting = amount < 0.98


func crumble(at: Vector3, id: StringName) -> void:
	if _trickle.has(id):
		_trickle[id].emitting = false
	if _dust.is_empty():
		return
	for burst: GPUParticles3D in [_dust[_dust_at], _chips[_dust_at]]:
		burst.position = at
		burst.restart()
	_dust_at = (_dust_at + 1) % _dust.size()


func set_mist(height: float) -> void:
	for sheet in [_mist, _wisps]:
		sheet.position.y = height + float(sheet.get_meta(&"lift"))


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _swinging.size():
		_swinging[i].rotation = Vector3(sin(t * 1.1 + i * 1.7) * 0.07, 0, sin(t * 0.83 + i * 2.3) * 0.1 - 0.05)
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 1.0
		_fighters.clear()
		for node in get_tree().root.find_children("*", "Fighter", true, false):
			_fighters.append(node)
	var feet: Array[Vector4] = []
	for i in 8:
		if i < _fighters.size() and is_instance_valid(_fighters[i]):
			var at := _fighters[i].center() - Vector3.UP * 0.7
			feet.append(Vector4(at.x, at.y, at.z, 1.0))
		else:
			feet.append(Vector4(0, -100, 0, 0))
	_shared("grass").set_shader_parameter(&"feet", feet)


## 2 high, 1 medium, 0 low. Sets the viewport's edge smoothing and mesh detail as well.
func set_quality(level: int) -> void:
	environment.volumetric_fog_enabled = level >= 1
	environment.ssao_enabled = level >= 2
	environment.glow_enabled = true
	_wisps.visible = level >= 1
	if has_node(^"Shafts"):
		get_node(^"Shafts").visible = level >= 1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	ShadowDetail.sun(level, [2048, 3072, 4096][level])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	for grass in _grass:
		grass.multimesh.visible_instance_count = -1 if level >= 2 else grass.multimesh.instance_count * (level + 1) / 3
	if _motes:
		_motes.amount_ratio = [0.25, 0.6, 1.0][level]
	for light in _lights:
		light.visible = level >= 1
	_shared("stone").set_shader_parameter(&"plain", level == 0)
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = [4.0, 2.0, 1.0][level]
