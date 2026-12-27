class_name ParkLook
extends Node3D
## Everything in the park that is only there to look at: dusk, lamps, string lights, the crowd, confetti.

const SHADERS := "res://modes/ball/shaders/"
const GALLERY := "res://modes/ball/meshes/gallery.glb"
const SALUTE := 2.4
## The evening sun turns red into orange here, so this one leans the other way.
const TEAMS: Array[Color] = [Color("2584ff"), Color("dc0f3e")]
const FANS: Array[String] = ["f4a04a", "cf9df4", "57c9ae", "ef7a4a", "ffe6cf", "ffe076", "a8cfe4", "ffab98", "ffb84e", "ffb4d2", "c08050", "77dbb0"]
const LAMPS: Array[Vector3] = [Vector3(-18.6, 7.6, -17.0), Vector3(18.6, 7.6, -17.0), Vector3(-23.0, 7.6, 5.5), Vector3(23.0, 7.6, 5.5)]
const WAVE_EVERY := 15.0

static var _shared := {}
static var _sign: ArrayMesh

var environment: Environment
var sun: DirectionalLight3D
var _rim: DirectionalLight3D
var _fans: Array[MultiMeshInstance3D] = []
var _bulbs: MultiMeshInstance3D
var _confetti: Array[GPUParticles3D] = []
var _cheer: Array[float] = [0.0, 0.0]
var _cheer_left: Array[float] = [0.0, 0.0]
var _wave := -99.0
var _wave_in := 6.0
var _gasp := 0.0
var _party := 0.0
var _party_left := 0.0
var _gallery: ShaderMaterial
var _airship: MeshInstance3D
var _flight := 0.0
var _salute := SALUTE


static func shared(kind: String) -> ShaderMaterial:
	if _shared.has(kind):
		return _shared[kind]
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + kind + ".gdshader")
	if kind == "stuffing":
		material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	if kind in ["felt", "pitch", "ball", "stuffing"]:
		material.set_shader_parameter(&"fuzz_map", load("res://arena/textures/moss.png"))
	_shared[kind] = material
	return material


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func setup(art: Dictionary) -> void:
	_add_sky()
	_add_lights()
	_add_stuffing()
	_add_gallery()
	for key: String in ["table", "boards", "stands", "masts"]:
		if art.has(key):
			var part := show_mesh(art[key], shared("felt"))
			part.name = key
			add_child(part)
	if art.has("pitch"):
		var grass := shared("pitch")
		for key: String in ["line", "side", "corner", "gap", "wide"]:
			grass.set_shader_parameter(key, ParkMap.data[key])
		var round_things: Array[Vector4] = []
		for at in ParkMap.spots("bumpers"):
			round_things.append(Vector4(at.x, at.z, 0.9, 0))
		for at in ParkMap.spots("springs"):
			round_things.append(Vector4(at.x, at.z, 1.12, 0))
		grass.set_shader_parameter(&"round_things", round_things)
		var top := show_mesh(art.pitch, grass)
		top.name = "pitch"
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(top)
	_add_fans(art)
	_add_lamps(art)
	_add_strings()
	_add_sign()
	for team in 2:
		_confetti.append(_add_confetti(team))


static func show_mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = material
	return out


func _add_sky() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "dusk.gdshader")
	material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.56, 0.48, 0.95)
	environment.ambient_light_energy = 0.60
	environment.ambient_light_sky_contribution = 0.25
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 0.98
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.86, 0.50, 0.56)
	environment.fog_light_energy = 0.8
	environment.fog_density = 0.7
	environment.fog_depth_begin = 38.0
	environment.fog_depth_end = 95.0
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.8
	environment.ssao_intensity = 1.6
	environment.ssao_light_affect = 0.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.65
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 1.3
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.14
	environment.adjustment_saturation = 1.30
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.76, 0.50)
	sun.light_energy = 3.9
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.55
	sun.directional_shadow_max_distance = 52.0
	sun.look_at_from_position(Vector3(-0.62, 0.86, 0.42), Vector3.ZERO)
	add_child(sun)
	_rim = DirectionalLight3D.new()
	_rim.name = "Rim"
	_rim.light_color = Color(1.0, 0.48, 0.62)
	_rim.light_energy = 1.5
	_rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_rim.look_at_from_position(Vector3(0.75, 0.45, -0.9), Vector3.ZERO)
	add_child(_rim)


## Toy stuffing, spilled all round the table.
func _add_stuffing() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 90)
	plane.subdivide_width = 150
	plane.subdivide_depth = 90
	var sheet := show_mesh(plane, shared("stuffing"))
	sheet.name = "Stuffing"
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = Vector3(0, -2.5, -8)
	add_child(sheet)


func _add_gallery() -> void:
	if not ResourceLoader.exists(GALLERY):
		return
	var stands := (load(GALLERY) as PackedScene).instantiate()
	_gallery = ShaderMaterial.new()
	_gallery.shader = load(SHADERS + "gallery.gdshader")
	_gallery.set_shader_parameter(&"fuzz_map", load("res://arena/textures/moss.png"))
	for part: MeshInstance3D in stands.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _gallery
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 0.25
		if part.name == &"Airship":
			_airship = part
			_airship.scale = Vector3.ONE * 0.84
	add_child(stands)
	_fly(0.0)


func _fly(delta: float) -> void:
	if not _airship:
		return
	_flight += delta
	var drift := sin(_flight * 0.14)
	var nod := 0.0
	if _salute < SALUTE:
		_salute = minf(_salute + delta, SALUTE)
		_gallery.set_shader_parameter(&"goal_age", _salute)
		nod = sin(PI * _salute / SALUTE)
	_airship.position = Vector3(drift * 2.4, 4.18 + 0.16 * sin(_flight * 0.69) + 0.25 * nod, 31.6)
	_airship.rotation = Vector3(0, PI + 0.24 + 0.07 * drift, 0.026 * sin(_flight * 0.44) + 0.065 * nod)


func _add_fans(art: Dictionary) -> void:
	var seats: Array = JSON.parse_string(FileAccess.get_file_as_string("res://modes/ball/seats.json"))
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var kinds: Array[Array] = [[], [], []]
	for seat: Array in seats:
		if dice.randf() < 0.93:
			kinds[dice.randi() % 3].append(seat)
	for kind in 3:
		if not art.has("critter%d" % kind):
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = art["critter%d" % kind]
		many.instance_count = kinds[kind].size()
		for index in many.instance_count:
			var seat: Array = kinds[kind][index]
			# Settle into the cushion at rest. The crowd shader adds the hop.
			var at := Vector3(seat[0] + dice.randf_range(-0.12, 0.12), seat[1] - 0.065, seat[2])
			var size := dice.randf_range(0.82, 1.08)
			# Low detail draws only the first half. Interleave the seats so every
			# stand has supporters even when half the animals stay at home.
			var slot := index / 2 + (many.instance_count / 2 if index % 2 == 0 else 0)
			many.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, seat[3] + dice.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * size), at))
			var coat := Color(FANS[dice.randi() % FANS.size()])
			var blue := at.x < 0.0
			# Half of them came in their side's colours.
			if dice.randf() < 0.5:
				coat = coat.lerp(TEAMS[0 if blue else 1], 0.75)
			many.set_instance_color(slot, coat.srgb_to_linear())
			many.set_instance_custom_data(slot, Color(dice.randf(), dice.randf(), 0.0 if blue else 1.0, 0.0))
		var stand := MultiMeshInstance3D.new()
		stand.name = "Fans%d" % kind
		stand.multimesh = many
		stand.material_override = shared("crowd")
		stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stand.custom_aabb = AABB(Vector3(-24, -3, -18), Vector3(48, 9, 32))
		add_child(stand)
		_fans.append(stand)


func _add_lamps(art: Dictionary) -> void:
	for at in LAMPS:
		var lamp := Node3D.new()
		lamp.position = at
		add_child(lamp)
		lamp.look_at(Vector3(at.x * 0.25, 0.0, 0.0), Vector3.UP, true)
		if art.has("lamp"):
			lamp.add_child(show_mesh(art.lamp, shared("felt")))
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		var halo := show_mesh(quad, shared("glow"))
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = Vector3(0, 0, 0.6)
		halo.scale = Vector3.ONE * 3.4
		halo.extra_cull_margin = 6.0
		lamp.add_child(halo)


## Bulbs on sagging wires between the masts.
func _add_strings() -> void:
	var posts: Array[Vector3] = [Vector3(-23, 8.3, 5.5), Vector3(-18.6, 8.3, -17.2), Vector3(-5.4, 8.3, -17.8), Vector3(5.4, 8.3, -17.8), Vector3(18.6, 8.3, -17.2), Vector3(23, 8.3, 5.5)]
	var wire := SurfaceTool.new()
	wire.begin(Mesh.PRIMITIVE_LINE_STRIP)
	var bulbs: Array[Vector3] = []
	for index in posts.size() - 1:
		var a := posts[index]
		var b := posts[index + 1]
		var count := int(a.distance_to(b) / 0.95)
		for step in count + 1:
			var t := float(step) / count
			var at := a.lerp(b, t) + Vector3.DOWN * sin(t * PI) * (0.55 if index in [1, 2, 3] else 1.26)
			wire.add_vertex(at)
			if step > 0 and step < count:
				bulbs.append(at + Vector3.DOWN * 0.16)
	var cable := StandardMaterial3D.new()
	cable.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cable.albedo_color = Color(0.13, 0.09, 0.2)
	var line := show_mesh(wire.commit(), cable)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.3
	ball.radial_segments = 10
	ball.rings = 6
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = ball
	many.instance_count = bulbs.size()
	var tints: Array[Color] = [Color("ffd489"), Color("ffb35c"), Color("ff8f8f"), Color("9fe0ff"), Color("ffe9b8")]
	for index in bulbs.size():
		many.set_instance_transform(index, Transform3D(Basis.IDENTITY, bulbs[index]))
		many.set_instance_color(index, tints[index % tints.size()].srgb_to_linear())
		many.set_instance_custom_data(index, Color(float(index) / bulbs.size(), 0, 0, 0))
	_bulbs = MultiMeshInstance3D.new()
	_bulbs.name = "Bulbs"
	_bulbs.multimesh = many
	_bulbs.material_override = shared("bulb")
	_bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bulbs)


## The name in stuffed letters, on either side of the crest and clear of the score.
func _add_sign() -> void:
	if not _gallery:
		return
	# A single painted mesh also puts the letters through the same per-seat
	# aperture as the cloth backing when a long camera boom passes behind it.
	if not _sign:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_word(tool, "PAW BALL", -12.68, 0)
		_add_word(tool, "PARK", 12.4, 2)
		tool.index()
		_sign = tool.commit()
	var nameplate := show_mesh(_sign, _gallery)
	nameplate.name = "Nameplate"
	nameplate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nameplate)


static func _add_word(tool: SurfaceTool, word: String, middle: float, tint: int) -> void:
	const SPACE := 0.24
	var font: Font = load("res://front/fonts/lilita-one-latin-400-normal.woff2")
	var colours: Array[Color] = [Color("fff3d8"), Color("ffc93c"), Color("ff8fa6"), Color("7fd0ff")]
	var x := 0.0
	var letters: Array[TextMesh] = []
	var centres: Array[float] = []
	for index in word.length():
		if word[index] == " ":
			x += 0.6
			continue
		var text := TextMesh.new()
		text.font = font
		text.text = word[index]
		text.font_size = 128
		text.pixel_size = 0.012
		text.depth = 0.20
		text.curve_step = 1.2
		var wide := text.get_aabb().size.x
		centres.append(x + wide * 0.5)
		x += wide + SPACE
		letters.append(text)
	for index in letters.size():
		var letter := letters[index]
		var hop := 0.07 if index % 2 else -0.07
		var centre := Vector3(middle + centres[index] - (x - SPACE) * 0.5, 5.48 + hop, -14.41)
		var spin := Basis.from_euler(Vector3(-0.18, 0, hop * 0.7))
		var offset := letter.get_aabb().get_center()
		var data := letter.surface_get_arrays(0)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		tool.set_color(colours[(index + tint) % colours.size()].srgb_to_linear())
		tool.set_uv(Vector2(7, 0))
		for i in order:
			tool.set_normal(spin * normals[i])
			tool.add_vertex(centre + spin * (points[i] - offset))


func _add_confetti(team: int) -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.name = "Confetti%d" % team
	out.amount = 420
	out.lifetime = 3.6
	out.one_shot = true
	out.explosiveness = 0.86
	out.emitting = false
	out.visibility_aabb = AABB(Vector3(-16, -8, -16), Vector3(32, 24, 32))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var card := QuadMesh.new()
	card.size = Vector2(0.27, 0.17)
	var paper := StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo = true
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.roughness = 0.8
	paper.emission_enabled = true
	paper.emission = TEAMS[team]
	paper.emission_energy_multiplier = 0.18
	card.material = paper
	out.draw_pass_1 = card
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(0.5, 0.4, 3.0)
	move.spread = 42.0
	move.initial_velocity_min = 6.0
	move.initial_velocity_max = 19.0
	move.gravity = Vector3(0, -6.5, 0)
	move.damping_min = 1.6
	move.damping_max = 3.2
	move.angle_min = -180.0
	move.angle_max = 180.0
	move.particle_flag_rotate_y = true
	move.angular_velocity_min = -420.0
	move.angular_velocity_max = 420.0
	move.scale_min = 0.7
	move.scale_max = 1.5
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 1.6
	move.turbulence_noise_scale = 3.0
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 0.9])
	ramp.colors = PackedColorArray([TEAMS[team], TEAMS[team].lerp(Color.WHITE, 0.5), Color("fff3d8"), Color("ffc93c")])
	var strip := GradientTexture1D.new()
	strip.gradient = ramp
	move.color_initial_ramp = strip
	out.process_material = move
	add_child(out)
	return out


# ---- What happens -----------------------------------------------------------------------

## A side's end goes wild. The other one gasps.
func cheer(team: int, seconds := 3.0, amount := 1.0) -> void:
	_cheer[team] = maxf(_cheer[team], amount)
	_cheer_left[team] = seconds
	if amount > 0.8:
		_party_left = seconds


func gasp() -> void:
	_gasp = 1.0


func wave() -> void:
	_wave = -26.0


## From the goal the ball went into, in the colours of whoever scored.
func burst(at: Vector3, team: int) -> void:
	# A winning goal gets a second burst at the whistle. Let the first sweep finish.
	if _gallery and _salute >= SALUTE:
		_salute = 0.0
		_gallery.set_shader_parameter(&"goal_colour", TEAMS[team].lerp(Color.WHITE, 0.15))
	var paper := _confetti[team]
	paper.position = at + Vector3.UP * 2.4
	(paper.process_material as ParticleProcessMaterial).direction = Vector3(-signf(at.x) * 0.85, 1.0, 0)
	paper.restart()


func _process(delta: float) -> void:
	_fly(delta)
	for team in 2:
		_cheer_left[team] -= delta
		if _cheer_left[team] <= 0.0:
			_cheer[team] = move_toward(_cheer[team], 0.0, delta * 0.8)
	_party_left -= delta
	_party = move_toward(_party, 1.0 if _party_left > 0.0 else 0.0, delta * 3.0)
	_gasp = move_toward(_gasp, 0.0, delta * 0.9)
	_wave_in -= delta
	if _wave_in <= 0.0:
		_wave_in = WAVE_EVERY
		wave()
	if _wave < 40.0:
		_wave += delta * 11.0
	var fans := shared("crowd")
	fans.set_shader_parameter(&"cheer_blue", _cheer[0])
	fans.set_shader_parameter(&"cheer_red", _cheer[1])
	fans.set_shader_parameter(&"wave_x", _wave)
	fans.set_shader_parameter(&"gasp", _gasp)
	shared("bulb").set_shader_parameter(&"party", _party)


func set_quality(level: int) -> void:
	environment.ssao_enabled = level > 0
	environment.glow_enabled = level > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level > 0 else DirectionalLight3D.SHADOW_ORTHOGONAL
	for stand in _fans:
		stand.multimesh.visible_instance_count = -1 if level > 0 else stand.multimesh.instance_count / 2
