class_name RumbleLook
extends Node3D
## Everything you see that is not solid: morning light, the valley, the sleeping giant, plants, dust.

const SHADERS := "res://levels/earth/shaders/"
const SHARED := "res://arena/shaders/"
const TEXTURES := "res://arena/textures/"
const SUN_WAY := Vector3(-0.78, 0.74, 0.10)
const GIANT_AT := Vector3(0.0, 2.5, -14.4)
const GIANT_SIZE := 0.82
const MIST_AT := -8.2

static var _materials := {}

var environment: Environment
var sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _wisps: MeshInstance3D
var _giant: Node3D
var _pasture := ShaderMaterial.new()
var _eyes: ShaderMaterial
var _open := 0.0
var _awake := 0.0
var _runes := {}
var _charge := {}
var _plants: Array[MeshInstance3D] = []
var _stone: Array[MeshInstance3D] = []
var _grass := true
var _feet: Array[Vector4] = []
var _dust: Array[GPUParticles3D] = []
var _chips: Array[GPUParticles3D] = []
var _sparks: Array[GPUParticles3D] = []
var _pebbles: Array[GPUParticles3D] = []
var _dust_at := 0
var _spark_at := 0
var _trickles: Array[GPUParticles3D] = []
var _trickling := {}
var _petals: GPUParticles3D
var _motes: GPUParticles3D
var _rune_lights := {}
## Rings running out from stomps: [where, seconds since the stomp].
var _rings: Array[Array] = []
var _fronts: Array[Vector4] = []


func _init() -> void:
	_feet.resize(8)
	_fronts.resize(4)
	_add_sky()
	_add_lights()


# ---- Materials --------------------------------------------------------------------------

func material_for(key: String) -> Material:
	match key:
		"pot":
			return shared("pot")
		"ball":
			return shared("giant")
		"leaf", "giant_hair":
			return shared("leaf")
		"wood":
			return shared("craft")
		"valley":
			return shared("valley")
		"giant", "giant_line":
			return shared("giant")
		"mountain", "near", "far":
			return shared("rock")
	return shared("column")


static func shared(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var file: String = {
		column = SHADERS + "rumble_stone", rock = SHADERS + "rumble_stone", giant = SHADERS + "rumble_stone", plants = SHADERS + "rumble_plants", valley = SHADERS + "rumble_valley", eye = SHADERS + "rumble_eye",
		pot = SHARED + "craft", craft = SHARED + "craft", leaf = SHARED + "foliage", bird = SHARED + "bird", dust = SHARED + "dust", wisps = SHARED + "mist",
	}[kind]
	var material := ShaderMaterial.new()
	material.shader = load(file + ".gdshader")
	for map: String in ["stone", "moss", "cloud"]:
		material.set_shader_parameter(StringName(map + "_map"), load(TEXTURES + map + ".png"))
	match kind:
		"column":
			material.set_shader_parameter(&"column", true)
		"giant":
			# One old boulder, not a stack of layers.
			material.set_shader_parameter(&"slate", Color("8b8580"))
			material.set_shader_parameter(&"clay", Color("9c8a78"))
			material.set_shader_parameter(&"scale", 0.55)
		"pot":
			material.set_shader_parameter(&"pot", true)
			material.set_shader_parameter(&"clay", Color("c8663a"))
			material.set_shader_parameter(&"glaze", Color("2f7f8f"))
		"leaf":
			material.set_shader_parameter(&"sway", 0.10)
			material.set_shader_parameter(&"glow_through", 0.5)
		"dust":
			material.set_shader_parameter(&"lit", Color("fff0d8"))
			material.set_shader_parameter(&"dim", Color("b89a84"))
		"wisps":
			for entry: Array in [[&"light", "ffffff"], [&"body", "e4f1f8"], [&"shade", "a9cbe0"], [&"haze", "d6ecf6"]]:
				material.set_shader_parameter(entry[0], Color(entry[1] as String))
			material.set_shader_parameter(&"sun_way", SUN_WAY)
			material.set_shader_parameter(&"cover", 0.0)
			material.set_shader_parameter(&"swell", 1.0)
			material.set_shader_parameter(&"drift", 3.0)
			material.set_shader_parameter(&"softness", 3.0)
	_materials[kind] = material
	return material


# ---- Columns ----------------------------------------------------------------------------

func column_art(index: int, chunk: Dictionary, art: Dictionary, radius: float) -> Node3D:
	var holder := Node3D.new()
	var variant := (index * 5 + int(chunk.r) + 9) % RumbleBuilder.VARIANTS
	var stone := MeshInstance3D.new()
	var mesh: Mesh = art.get("column%d" % variant)
	stone.mesh = mesh if mesh else _plain(radius)
	_stone.append(stone)
	stone.material_override = shared("column")
	stone.set_instance_shader_parameter(&"own", float(index % 19))
	holder.add_child(stone)
	# The paw always points up the screen; the others are turned so no two neighbours match.
	if chunk.rune:
		_runes[index] = stone
		stone.set_instance_shader_parameter(&"rune", 1.0)
		var glow := OmniLight3D.new()
		glow.light_color = Color("ffa53a")
		glow.light_energy = 0.8
		glow.omni_range = 2.6
		glow.position.y = 0.7
		holder.add_child(glow)
		_rune_lights[index] = glow
	else:
		stone.rotation.y = TAU / 6.0 * ((index * 7) % 6)
	if art.has("plants%d" % variant):
		var plants := MeshInstance3D.new()
		plants.mesh = art["plants%d" % variant]
		plants.material_override = shared("plants")
		plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plants.rotation = stone.rotation
		holder.add_child(plants)
		_plants.append(plants)
	return holder


static func _plain(radius: float) -> Mesh:
	var prism := CylinderMesh.new()
	prism.radial_segments = 6
	prism.top_radius = radius
	prism.bottom_radius = radius
	prism.height = 0.02
	return prism


## charge 0 has just gone off, 1 is lit.
func set_rune(index: int, charge: float) -> void:
	if _charge.get(index, -1.0) == charge:
		return
	_charge[index] = charge
	_runes[index].set_instance_shader_parameter(&"rune", charge)
	_rune_lights[index].light_energy = 0.8 if charge >= 1.0 else 0.0


# ---- The country ------------------------------------------------------------------------

func dress(art: Dictionary) -> void:
	if art.is_empty():
		return
	for key: String in ["mountain", "near", "far", "wood", "leaf", "valley"]:
		var mesh := _place(self, art[key], material_for(key), key)
		# The whole skirt is below the kill plane and under the playing field.
		if key in ["mountain", "far", "valley"]:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_giant = Node3D.new()
	_giant.name = "Giant"
	_giant.position = GIANT_AT
	_giant.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_giant)
	for key: String in ["giant", "giant_line", "giant_hair"]:
		_place(_giant, art[key], material_for(key), key)
	_eyes = shared("eye")
	_place(_giant, art["giant_eyes"], _eyes, "eyes").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_pasture()
	_add_wisps()
	_release_birds(art["bird"])
	_float_motes()
	_drop_petals(art["petal"])
	_make_dust(art["shard0"])


func _add_pasture() -> void:
	_pasture.shader = load(SHADERS + "pasture.gdshader")
	_pasture.set_shader_parameter(&"cloud_map", load(TEXTURES + "cloud.png"))
	var model := (load("res://levels/earth/meshes/pasture.glb") as PackedScene).instantiate()
	var country := Node3D.new()
	country.name = "Pasture"
	country.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(country)
	var ram: Mesh
	for item: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if item.name == &"Baa":
			ram = item.mesh
		else:
			var land := _place(country, item.mesh, _pasture, item.name)
			land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.free()
	# The central tops in build_pasture.py. Sheep turn to look toward the arena.
	for pen: Vector4 in [Vector4(-25, -3.75, 5.2, 1.73), Vector4(-16.6, -2.4, 26.2, 2.72),
			Vector4(1.9, -3.25, 30.5, 2.1), Vector4(31.0, -0.87, 7.0, 2.3)]:
		var sheep := _place(country, ram, _pasture, "Sheep")
		sheep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheep.position = Vector3(pen.x, pen.y, pen.z)
		sheep.rotation.y = atan2(-pen.x, -pen.z) + 0.23 * signf(pen.x)
		sheep.scale = Vector3.ONE * pen.w


static func _place(parent: Node3D, mesh: Mesh, material: Material, label: String) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = label
	out.mesh = mesh
	out.material_override = material
	parent.add_child(out)
	return out


func _add_sky() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "rumble_sky.gdshader")
	material.set_shader_parameter(&"cloud_map", load(TEXTURES + "cloud.png"))
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	# Only the lower clouds move. The sky light can stay baked for both views.
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.76, 0.96)
	environment.ambient_light_energy = 0.62
	environment.ambient_light_sky_contribution = 0.3
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.74, 0.88, 0.97)
	environment.fog_light_energy = 0.95
	environment.fog_sun_scatter = 0.1
	environment.fog_density = 0.36
	environment.fog_depth_begin = 32.0
	environment.fog_depth_end = 260.0
	environment.fog_depth_curve = 0.8
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 1.8
	environment.ssao_light_affect = 0.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.5
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.16
	environment.adjustment_saturation = 1.18
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 5.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 48.0
	sun.look_at_from_position(SUN_WAY, Vector3.ZERO)
	add_child(sun)
	_fill = DirectionalLight3D.new()
	_fill.name = "Fill"
	_fill.light_color = Color(0.80, 0.90, 1.0)
	_fill.light_energy = 0.7
	_fill.light_specular = 0.2
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_fill.look_at_from_position(Vector3(0.55, 0.7, 1.0), Vector3.ZERO)
	add_child(_fill)


func _add_wisps() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(84, 66)
	plane.subdivide_width = 60
	plane.subdivide_depth = 50
	_wisps = _place(self, plane, shared("wisps"), "Wisps")
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wisps.position = Vector3(0, MIST_AT, -6)
	_wisps.sorting_offset = -30.0


func _release_birds(mesh: Mesh) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = 15
	var chance := RandomNumberGenerator.new()
	chance.seed = 19
	for i in 15:
		var flock := i / 5
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(flock * 0.31 + (i % 5) * 0.012, 0.2 + flock * 0.3 + chance.randf_range(-0.06, 0.06), chance.randf() * 0.5, flock * 0.3))
	var birds := MultiMeshInstance3D.new()
	birds.name = "Birds"
	birds.multimesh = many
	birds.material_override = shared("bird")
	birds.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 30, 90))
	birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(birds)


# ---- Things in the air ------------------------------------------------------------------

func _float_motes() -> void:
	_motes = _emitter(90, 9.0, Vector3(13, 4, 10), AABB(Vector3(-18, -8, -14), Vector3(36, 18, 28)))
	_motes.preprocess = 9.0
	_motes.position = Vector3(0, 3.0, -1)
	var move: ParticleProcessMaterial = _motes.process_material
	move.gravity = Vector3(0.05, 0.03, 0.02)
	move.initial_velocity_max = 0.2
	move.spread = 180.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.5
	move.turbulence_noise_scale = 3.0
	move.alpha_curve = _fade()
	_motes.draw_pass_1 = RuinsLook._dot(0.045, Color(1.0, 0.95, 0.75, 0.8), 1.5)
	_motes.emitting = true


func _drop_petals(mesh: Mesh) -> void:
	_petals = _emitter(46, 10.0, Vector3(3.5, 1.5, 2.5), AABB(Vector3(-6, -16, -8), Vector3(40, 24, 30)))
	_petals.preprocess = 10.0
	_petals.position = Vector3(-13.0, 5.6, -11.5)
	var move: ParticleProcessMaterial = _petals.process_material
	move.gravity = Vector3(0.62, -0.36, 0.34)
	move.initial_velocity_min = 0.1
	move.initial_velocity_max = 0.6
	move.particle_flag_rotate_y = true
	move.angular_velocity_min = -170.0
	move.angular_velocity_max = 170.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 1.4
	move.turbulence_noise_scale = 2.2
	move.color_initial_ramp = RuinsLook._ramp([Color("ffd9dc"), Color("fff3ee"), Color("f7a9b8")])
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.backlight_enabled = true
	paint.backlight = Color(0.5, 0.35, 0.36)
	_petals.material_override = paint
	_petals.draw_pass_1 = mesh
	_petals.emitting = true


static func _fade() -> CurveTexture:
	var curve := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.2, 1), Vector2(0.7, 0.8), Vector2(1, 0)]:
		curve.add_point(p)
	var out := CurveTexture.new()
	out.curve = curve
	return out


func _emitter(amount: int, life: float, box: Vector3, area: AABB) -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.amount = amount
	out.lifetime = life
	out.emitting = false
	out.visibility_aabb = area
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = box
	move.direction = Vector3.UP
	move.angle_max = 360.0
	out.process_material = move
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out


func _make_dust(bit: Mesh) -> void:
	var area := AABB(Vector3(-7, -12, -7), Vector3(14, 20, 14))
	for i in 10:
		var puff := _emitter(22, 1.7, Vector3(1.5, 0.1, 1.4), area)
		puff.one_shot = true
		puff.explosiveness = 0.85
		var move: ParticleProcessMaterial = puff.process_material
		move.spread = 85.0
		move.initial_velocity_min = 0.6
		move.initial_velocity_max = 2.6
		move.gravity = Vector3(0.3, -0.5, 0.1)
		move.damping_min = 0.8
		move.damping_max = 1.8
		move.scale_min = 0.5
		move.scale_max = 1.4
		move.alpha_curve = _fade()
		var card := QuadMesh.new()
		card.size = Vector2.ONE * 1.3
		card.material = shared("dust")
		puff.draw_pass_1 = card
		_dust.append(puff)
		_chips.append(_spill(bit, 22, shared("rock"), 0.10, 0.36, 7.0))
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffb040")
	gold.emission_enabled = true
	gold.emission = Color("ff9a24")
	gold.emission_energy_multiplier = 3.0
	for i in 18:
		_sparks.append(_spill(bit, 12, gold, 0.05, 0.16, 8.5))
	for i in 18:
		_pebbles.append(_spill(bit, 12, shared("giant"), 0.10, 0.34, 8.0))
	for i in 5:
		var fall := _emitter(20, 1.2, Vector3(1.4, 0.1, 1.3), area)
		var move: ParticleProcessMaterial = fall.process_material
		move.spread = 80.0
		move.initial_velocity_max = 0.5
		move.gravity = Vector3(0.1, -2.4, 0)
		move.alpha_curve = _fade()
		var card := QuadMesh.new()
		card.size = Vector2.ONE * 0.7
		card.material = shared("dust")
		fall.draw_pass_1 = card
		_trickles.append(fall)


func _spill(bit: Mesh, amount: int, material: Material, small: float, large: float, speed: float) -> GPUParticles3D:
	var out := _emitter(amount, 1.7, Vector3(1.4, 0.1, 1.3), AABB(Vector3(-8, -16, -8), Vector3(16, 24, 16)))
	out.one_shot = true
	out.explosiveness = 0.92
	var move: ParticleProcessMaterial = out.process_material
	move.spread = 38.0
	move.initial_velocity_min = speed * 0.3
	move.initial_velocity_max = speed
	move.gravity = Vector3(0, -16, 0)
	move.angular_velocity_min = -400.0
	move.angular_velocity_max = 400.0
	move.particle_flag_rotate_y = true
	move.scale_min = small
	move.scale_max = large
	out.draw_pass_1 = bit
	out.material_override = material
	return out


## Run every effect once where nobody can see it, so its shader is ready before the round needs it.
func warm_up() -> void:
	for puff: GPUParticles3D in _dust + _chips + _sparks + _pebbles:
		puff.position = Vector3(0, -40, 0)
		puff.restart()


func reset() -> void:
	_awake = 0.0
	_open = 0.0
	_rings.clear()
	if _giant:
		# Materials are shared across rounds. Remove lingering flashes after a rematch.
		_eyes.set_shader_parameter(&"open", 0.0)
		_pasture.set_shader_parameter(&"awake", 0.0)
		_fronts.fill(Vector4.ZERO)
		shared("column").set_shader_parameter(&"rings", _fronts)
	_trickling.clear()
	for fall in _trickles:
		fall.emitting = false
	for index: int in _runes:
		set_rune(index, 0.0)


func stomp(at: Vector3) -> void:
	_spend(at, true)
	_rings.append([at, 0.0])


## A wave has just thrown this column up.
func burst(at: Vector3, power: float) -> void:
	_spend(at, power > 0.8)


func _spend(at: Vector3, with_dust: bool) -> void:
	if _sparks.is_empty():
		return
	_sparks[_spark_at].position = at
	_sparks[_spark_at].restart()
	_pebbles[_spark_at].position = at
	_pebbles[_spark_at].restart()
	_spark_at = (_spark_at + 1) % _sparks.size()
	if with_dust:
		_dust[_dust_at].position = at
		_dust[_dust_at].restart()
		_dust_at = (_dust_at + 1) % _dust.size()


## The giant opens its eyes for this long.
func stir(seconds: float, _map: RumbleMap, _pattern: int) -> void:
	_awake = seconds


## Dust runs down the sides of a column that is about to go.
func trickle(column: RumbleColumn) -> void:
	if _trickling.has(column.index) or _trickles.is_empty():
		return
	var fall := _trickles[_trickling.size() % _trickles.size()]
	_trickling[column.index] = fall
	fall.position = column.position + Vector3.DOWN * 0.15
	fall.emitting = true


func crumble(column: RumbleColumn) -> void:
	if _trickling.has(column.index):
		_trickling[column.index].emitting = false
	if _dust.is_empty():
		return
	for puff: GPUParticles3D in [_dust[_dust_at], _chips[_dust_at]]:
		puff.position = column.position
		puff.restart()
	_dust_at = (_dust_at + 1) % _dust.size()


func _process(delta: float) -> void:
	if _giant == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	_awake = maxf(0.0, _awake - delta)
	if _awake > 0.0 or _open > 0.0:
		_open = lerpf(_open, 1.0 if _awake > 0.0 else 0.0, 1.0 - exp(-(7.0 if _awake > 0.0 else 3.0) * delta))
		if _open < 0.001 and _awake == 0.0:
			_open = 0.0
		_eyes.set_shader_parameter(&"open", _open if fposmod(t, 2.3) > 0.12 else _open * 0.2)
		_eyes.set_shader_parameter(&"look", Vector2(sin(t * 1.7) * 0.8, -0.35))
		_pasture.set_shader_parameter(&"awake", _open)
	var shake := clampf(_awake, 0.0, 1.0)
	_giant.position = GIANT_AT + Vector3(sin(t * 43.0) * 0.05 * shake, sin(t * 51.0) * 0.04 * shake + _open * 0.45, 0.0)
	# Slow breath while it sleeps.
	_giant.scale = Vector3(1.0, 1.0 + 0.012 * sin(t * 1.1) * (1.0 - _open), 1.0 + 0.01 * sin(t * 1.1)) * GIANT_SIZE
	if _grass:
		_bend_grass()
	if not _rings.is_empty():
		_run_rings(delta)


## A quick flash when the rune is struck, then a bright front that reaches each ring of columns as it goes up.
func _run_rings(delta: float) -> void:
	_fronts.fill(Vector4.ZERO)
	var count := 0
	for i in range(_rings.size() - 1, -1, -1):
		var ring := _rings[i]
		ring[1] += delta
		var age: float = ring[1]
		if age >= RumbleWaves.FUSE + 0.8:
			_rings.remove_at(i)
			continue
		if count >= 4:
			continue
		var at: Vector3 = ring[0]
		var front := age - RumbleWaves.FUSE + RumbleColumn.RISE
		var reach := 3.2 + front * 3.2 / RumbleWaves.SPREAD
		var power := 1.0 - smoothstep(0.35, 0.75, front)
		if reach < 0.3:
			reach = 1.3 + 0.25 * sin(age * 16.0)
			power = 0.45 * smoothstep(0.0, 0.2, age)
		_fronts[count] = Vector4(at.x, at.z, reach, maxf(power, 0.001))
		count += 1
	shared("column").set_shader_parameter(&"rings", _fronts)


func _bend_grass() -> void:
	var count := 0
	_feet.fill(Vector4.ZERO)
	for fighter: Fighter in (get_parent() as RumbleRise).fighters():
		var at := fighter.center() - Vector3.UP * 0.7
		_feet[count] = Vector4(at.x, at.y, at.z, 1.0)
		count += 1
		if count == _feet.size():
			break
	shared("plants").set_shader_parameter(&"feet", _feet)


## 2 high, 1 medium, 0 low. Sets the viewport's edge smoothing and mesh detail as well.
func set_quality(level: int) -> void:
	environment.ssao_enabled = level >= 2
	_grass = level >= 1
	if _wisps:
		_wisps.visible = level >= 1
		for part: String in ["wood", "leaf", "near"]:
			var mesh: MeshInstance3D = get_node(part)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for part: String in ["mountain", "far", "valley", "wood", "leaf", "near"]:
			var mesh: MeshInstance3D = get_node(part)
			mesh.lod_bias = [0.12, 0.35, 1.0][level]
		shared("rock").set_shader_parameter(&"plain", level < 2)
		shared("column").set_shader_parameter(&"plain", level == 0)
		_motes.amount_ratio = [0.25, 0.6, 1.0][level]
		_petals.amount_ratio = [0.3, 0.7, 1.0][level]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	ShadowDetail.sun(level, [2048, 3072, 4096][level])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	for plants in _plants:
		plants.visible = _grass
	for stone in _stone:
		stone.lod_bias = [0.15, 0.5, 1.0][level]
	for light: OmniLight3D in _rune_lights.values():
		light.visible = level >= 1
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = [4.0, 2.0, 1.0][level]
