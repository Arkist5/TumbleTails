class_name CastleLook
extends Node3D
## Everything in Crumblecake Castles that is only there to look at: morning light, the chocolate river, the
## cream sea, flags, floating marshmallows, villagers who cheer. The shapes come from art/castle/*.py.

const SHADERS := "res://modes/castle/shaders/"
const VALLEY := "res://modes/castle/meshes/valley.glb"
const FANS: Array[String] = ["f4c27a", "e8a25c", "fff0dc", "c98a5a", "ffd9a0", "d9b48c", "b98a6a", "ffc4cf"]
## Whatever is in the art under these names is put where it was modelled.
const SOLID: Array[String] = ["castle0", "castle1", "banks", "rim", "bridge", "ford", "tunnel", "cover0", "cover1"]
const BEYOND: Array[String] = ["fountain", "near", "south"]
const PLOPS := 6
## Seconds until the last of the chocolate has run out of somebody's fur.
const DRIP_TIME := 11.0
const CHOCOLATE: Array = [Color("6b3a22"), Color("8a4f2e"), Color("4a2616")]
const SPRINKLES: Array = [Color("ff6b8f"), Color("ffcc3d"), Color("5ca3ff"), Color("fffff7"), Color("ff8c33"), Color("b37af2")]
## Where there is room between the houses at the back: z, and every x.
const GAPS := [
	[-18.6, [-41.0, -39.0, -29.5, -27.5, 29.0, 33.5, 35.5, 38.0, 40.0]],
	[-21.5, [6.5, 35.0, 37.0, 39.0, 41.0]],
	[-23.0, [-37.5, -26.5, -22.0, -15.0, -13.0, -11.0, -9.0, 14.5, 20.5, 22.5, 29.5]],
]

static var _shared := {}

var environment: Environment
var sun: DirectionalLight3D
var flood := CastleFlood.new()
var _river: ShaderMaterial
var _valley: ShaderMaterial
var _turn := 0.0
var _finale := 0.0
var _jellies: Array[ShaderMaterial] = []
var _jelly_age: Array[float] = [9.0, 9.0]
var _flags: Array[ShaderMaterial] = []
var _eager: Array[float] = [0.0, 0.0]
var _cheer: Array[float] = [0.0, 0.0]
var _cheer_left: Array[float] = [0.0, 0.0]
var _crowd: MultiMeshInstance3D
var _adrift: Array[Node3D] = []
var _aloft: Array[Node3D] = []
var _dust: GPUParticles3D
var _plops: Array[Vector4] = []
var _next_plop := 0
var _was_low := {}
## Who is still covered in chocolate, 1 fresh out of the river to 0.
var _dipped := {}
var _bursts := Bursts.new()


static func shared(kind: String) -> ShaderMaterial:
	if _shared.has(kind):
		return _shared[kind]
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + kind + ".gdshader")
	if kind in ["sweet", "meadow", "cream", "chocolate", "sky", "valley"]:
		material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	if kind in ["sweet", "meadow", "valley"]:
		material.set_shader_parameter(&"stone_map", load("res://arena/textures/stone.png"))
	_shared[kind] = material
	return material


static func show_mesh(mesh: Mesh, material: Material, shadow := true) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = material
	if not shadow:
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(&"quality")
	for index in PLOPS:
		_plops.append(Vector4(0, 0, 9, 0))


func setup(art: Dictionary) -> void:
	_add_sky()
	_add_lights()
	for key in SOLID + BEYOND:
		if art.has(key):
			_put(art[key], shared("sweet") if not key.begins_with("castle") else _home(int(key)), key)
	if art.has("far"):
		_put(art.far, shared("sweet"), "far", false)
	for side in 2:
		if art.has("meadow%d" % side):
			_put(art["meadow%d" % side], shared("meadow"), "meadow%d" % side, false)
		if art.has("bunting%d" % side):
			_put(art["bunting%d" % side], shared("sweet"), "bunting%d" % side, false)
	_add_cream()
	_add_valley()
	_add_river(art)
	_add_jelly(art)
	_add_flags(art)
	_add_scatter(art)
	_add_adrift(art)
	_add_aloft(art)
	_add_villagers(art)
	_add_dust()
	add_child(_bursts)


func _put(mesh: Mesh, material: Material, called: String, shadow := true) -> MeshInstance3D:
	var out := show_mesh(mesh, material, shadow)
	out.name = called
	add_child(out)
	return out


func _home(side: int) -> ShaderMaterial:
	var walls: ShaderMaterial = shared("sweet").duplicate()
	walls.set_shader_parameter(&"glaze", [Color("bcdcff"), Color("ffc6be")][side])
	return walls


func _add_sky() -> void:
	var sky := Sky.new()
	sky.sky_material = shared("sky")
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.74, 0.76, 1.0)
	environment.ambient_light_energy = 0.44
	environment.ambient_light_sky_contribution = 0.25
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.98, 0.76, 0.80)
	environment.fog_light_energy = 1.05
	environment.fog_density = 0.6
	environment.fog_depth_begin = 38.0
	environment.fog_depth_end = 130.0
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 1.5
	environment.ssao_light_affect = 0.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 1.25
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.12
	environment.adjustment_saturation = 1.22
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.89, 0.72)
	sun.light_energy = 2.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.5
	sun.directional_shadow_max_distance = 62.0
	sun.look_at_from_position(Vector3(-0.55, 0.92, 0.48), Vector3.ZERO)
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.name = "Rim"
	rim.light_color = Color(1.0, 0.70, 0.78)
	rim.light_energy = 0.55
	rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	rim.look_at_from_position(Vector3(0.7, 0.5, -0.9), Vector3.ZERO)
	add_child(rim)


func _add_cream() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 150)
	plane.subdivide_width = 180
	plane.subdivide_depth = 120
	var sheet := _put(plane, shared("cream"), "Cream", false)
	sheet.position = Vector3(0, -4.3, -24)


## The mill, the fair and the far hills share one unlit mesh beyond the court.
func _add_valley() -> void:
	if not ResourceLoader.exists(VALLEY):
		return
	var scene := (load(VALLEY) as PackedScene).instantiate()
	_valley = shared("valley").duplicate()
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		_put(part.mesh, _valley, "Valley", false)
	scene.free()


## The mode can drive the lights, the rides and the distant falls together
## from the flood. Zero is the start of a round, one is the full finale.
func set_finale(amount: float) -> void:
	_finale = clampf(amount, 0.0, 1.0)
	sun.light_color = Color(1.0, 0.89, 0.72).lerp(Color(1.0, 0.73, 0.56), _finale)
	if _valley:
		_valley.set_shader_parameter(&"finale", _finale)


## A sheet from the fountain's lip to the front edge, over it and down.
func _add_river(art: Dictionary) -> void:
	var line: Array[Vector2] = []
	for step in 34:
		line.append(Vector2(lerpf(-17.6, CastleMap.DEEP - 0.3, step / 33.0), CastleArena.RIVER_DEEP))
	for step in range(1, 15):
		var t := step / 14.0
		line.append(Vector2(CastleMap.DEEP - 0.3 + 1.5 * sqrt(t), CastleArena.RIVER_DEEP - 5.4 * t * t - 0.3 * t))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	const ACROSS := 8
	for row in line.size():
		if row > 0:
			far += line[row].distance_to(line[row - 1])
		for column in ACROSS + 1:
			var u := float(column) / ACROSS
			tool.set_uv(Vector2(u, far))
			tool.add_vertex(Vector3(lerpf(-CastleMap.BANK - 0.2, CastleMap.BANK + 0.2, u), line[row].y, line[row].x))
	for row in line.size() - 1:
		for column in ACROSS:
			var a := row * (ACROSS + 1) + column
			for corner: int in [a, a + 1, a + ACROSS + 2, a, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	_river = shared("chocolate").duplicate()
	_river.set_shader_parameter(&"size", Vector2(CastleMap.BANK * 2.0, 1.0))
	_put(tool.commit(), _river, "River", false).extra_cull_margin = 1.85
	add_child(flood)
	flood.setup(_river)
	if art.has("fountain_flow"):
		var flow: ShaderMaterial = shared("chocolate").duplicate()
		flow.set_shader_parameter(&"size", Vector2(9.0, 7.0))
		flow.set_shader_parameter(&"speed", 2.2)
		flow.set_shader_parameter(&"turned", 1.0)
		_put(art.fountain_flow, flow, "Flow", false)


func _add_jelly(art: Dictionary) -> void:
	for side in 2:
		var skin: ShaderMaterial = shared("jelly").duplicate()
		_jellies.append(skin)
		var at := CastleMap.at(side, CastleMap.JELLY)
		if art.has("jelly_plate"):
			_put(art.jelly_plate, shared("sweet"), "Plate%d" % side).position = at
		if art.has("jelly"):
			_put(art.jelly, skin, "Jelly%d" % side).position = at


func _add_flags(art: Dictionary) -> void:
	for side in 2:
		_flags.append(shared("cloth").duplicate())
		if not art.has("flag%d" % side) or not art.has("flagpole"):
			continue
		for foot: Vector3 in [Vector3(29.2, CastleMap.HIGH, 1.9), Vector3(29.2, CastleMap.HIGH, -2.2), Vector3(17.35, 4.55, 8.15), Vector3(28.95, 4.55, 8.15)]:
			var pole := _put(art.flagpole, shared("sweet"), "Pole")
			pole.position = CastleMap.at(side, foot)
			var cloth := show_mesh(art["flag%d" % side], _flags[side])
			cloth.position = Vector3(0, 2.75, 0)
			# They all stream away from the river's wind.
			cloth.rotation.y = -0.35
			pole.add_child(cloth)
			if foot.z > 5.0:
				pole.scale = Vector3.ONE * 0.62


## Many of the same: what grows outside, and small things along the walls.
func _add_scatter(art: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 25
	var spots := {}
	for kind: String in ["lolly_a", "lolly_b", "lolly_c", "candy_bush", "flower", "gumdrop", "candle", "strawberry"]:
		spots[kind] = []
	var lollies: Array[String] = ["lolly_a", "lolly_b", "lolly_c"]
	# Lollipop trees between the houses at the back and beside the land, standing in the cream.
	for row: Array in GAPS:
		for x: float in row[1]:
			spots[lollies[dice.randi() % 3]].append(_stand(Vector3(x, -3.5, row[0]), dice.randf_range(1.35, 2.0), dice))
			spots.candy_bush.append(_stand(Vector3(x + dice.randf_range(-0.6, 0.6), -3.0, float(row[0]) + 0.9), dice.randf_range(1.6, 2.4), dice))
	for side in 2:
		for index in 9:
			var at := Vector3(31.4 + dice.randf_range(0.0, 4.5), -3.5, -14.0 + index * 3.4 + dice.randf_range(-1.0, 1.0))
			spots[lollies[dice.randi() % 3]].append(_stand(CastleMap.at(side, at), dice.randf_range(1.0, 1.5) if at.z < 4.0 else 0.8, dice))
		# At the foot of the castle wall and in the corners of the field.
		for index in 16:
			var z := -8.2 + index * 1.05 + dice.randf_range(-0.3, 0.3)
			if absf(z) < 2.8 or absf(z - CastleMap.JELLY.z) < 1.7:
				continue
			spots.flower.append(_stand(CastleMap.at(side, Vector3(CastleMap.WALL - dice.randf_range(0.25, 0.7), 0, z)), dice.randf_range(0.8, 1.3), dice))
		for index in 26:
			var at := Vector3(dice.randf_range(4.4, 28.8), 0, -CastleMap.DEEP + dice.randf_range(0.4, 0.9))
			if at.x > CastleMap.WALL:
				at.z = CastleMap.DEEP - dice.randf_range(0.3, 0.8)
			spots.flower.append(_stand(CastleMap.at(side, at), dice.randf_range(0.8, 1.4), dice))
		for index in 5:
			spots.gumdrop.append(_stand(CastleMap.at(side, Vector3(dice.randf_range(18.5, 28.0), 0, CastleMap.YARD + dice.randf_range(0.2, 0.5))), dice.randf_range(0.7, 1.2), dice))
		for z: float in [-3.4, 3.4, -9.6, 9.0]:
			spots.candle.append(_stand(CastleMap.at(side, Vector3(CastleMap.BANK + 0.35, 0, z)), 1.0, dice))
		for index in 5:
			spots.strawberry.append(_stand(CastleMap.at(side, Vector3(dice.randf_range(6.0, 38.0), -3.3, dice.randf_range(18.6, 22.0))), dice.randf_range(0.9, 1.7), dice))
	for kind: String in spots:
		if art.has(kind) and not spots[kind].is_empty():
			_many(art[kind], spots[kind], kind)


func _stand(at: Vector3, size: float, dice: RandomNumberGenerator) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, dice.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * size), at)


func _many(mesh: Mesh, spots: Array, called: String) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for index in spots.size():
		many.set_instance_transform(index, spots[index])
	var holder := MultiMeshInstance3D.new()
	holder.name = called
	holder.multimesh = many
	holder.material_override = shared("sweet")
	add_child(holder)


## Marshmallows and a strawberry or two on their way down the river.
func _add_adrift(art: Dictionary) -> void:
	for index in 9:
		var mesh: Mesh = art.get("strawberry" if index % 4 == 3 else "mallow")
		if mesh == null:
			return
		var one := _put(mesh, shared("sweet"), "Adrift%d" % index)
		one.scale = Vector3.ONE * (0.7 if index % 4 == 3 else [0.75, 1.0, 0.6][index % 3])
		one.set_meta(&"lane", [-2.4, 1.7, -0.6, 2.6, 0.7, -1.7, 2.1, -2.9, 0.0][index])
		one.set_meta(&"start", index * 3.9)
		_adrift.append(one)


func _add_aloft(art: Dictionary) -> void:
	var places := [["cloud_a", Vector3(-30, 11, -46), 1.3], ["cloud_b", Vector3(9, 13, -52), 1.5], ["cloud_a", Vector3(38, 10, -44), 1.1], ["cloud_b", Vector3(-58, 14, -58), 1.8], ["balloon", Vector3(-15, 5.5, -33), 1.2], ["balloon", Vector3(24, 7, -40), 1.4], ["balloon", Vector3(-44, 4, -30), 1.0]]
	for entry: Array in places:
		if art.has(entry[0]):
			var one := _put(art[entry[0]], shared("sweet"), "Aloft", false)
			one.position = entry[1]
			one.scale = Vector3.ONE * float(entry[2])
			one.set_meta(&"home", entry[1])
			_aloft.append(one)


func _add_villagers(art: Dictionary) -> void:
	const PLACES := "res://modes/castle/villagers.json"
	if not art.has("critter") or not FileAccess.file_exists(PLACES):
		return
	var seats: Array = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = art.critter
	many.instance_count = seats.size()
	for index in seats.size():
		var seat: Array = seats[index]
		var blue: bool = seat[0] < 0.0
		many.set_instance_transform(index, Transform3D(Basis(Vector3.UP, float(seat[3])).scaled(Vector3.ONE * dice.randf_range(1.2, 1.6)), Vector3(seat[0], seat[1], seat[2])))
		var coat := Color(FANS[dice.randi() % FANS.size()])
		if dice.randf() < 0.45:
			coat = coat.lerp(CastleArena.TEAMS[0 if blue else 1], 0.7)
		many.set_instance_color(index, coat.srgb_to_linear())
		many.set_instance_custom_data(index, Color(dice.randf(), dice.randf(), 0.0 if blue else 1.0, 0.0))
	_crowd = MultiMeshInstance3D.new()
	_crowd.name = "Villagers"
	_crowd.multimesh = many
	_crowd.material_override = shared("villager")
	add_child(_crowd)


## Icing sugar and sprinkles on the morning air.
func _add_dust() -> void:
	_dust = GPUParticles3D.new()
	_dust.name = "Dust"
	_dust.amount = 260
	_dust.lifetime = 14.0
	_dust.preprocess = 14.0
	_dust.visibility_aabb = AABB(Vector3(-34, -6, -26), Vector3(68, 24, 48))
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(32, 1.0, 20)
	way.direction = Vector3(1, -0.4, 0.2)
	way.spread = 30.0
	way.initial_velocity_min = 0.3
	way.initial_velocity_max = 0.8
	way.gravity = Vector3(0.02, -0.09, 0)
	way.angle_min = 0.0
	way.angle_max = 360.0
	way.angular_velocity_min = -60.0
	way.angular_velocity_max = 60.0
	way.scale_min = 0.6
	way.scale_max = 1.4
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("fff6e8"), Color("ff9dbb"), Color("ffe27a"), Color("9fe0ff"), Color("fff6e8")])
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 1.0])
	var tints := GradientTexture1D.new()
	tints.gradient = ramp
	way.color_initial_ramp = tints
	_dust.process_material = way
	_dust.position = Vector3(0, 9, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.11)
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.vertex_color_use_as_albedo = true
	skin.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# None right in front of anybody's eyes.
	skin.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	skin.distance_fade_min_distance = 5.0
	skin.distance_fade_max_distance = 9.0
	quad.material = skin
	_dust.draw_pass_1 = quad
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)


# ---- What happens -----------------------------------------------------------------------

func wobble(side: int) -> void:
	_jelly_age[side] = 0.0


## One side has something to be happy about.
func cheer(side: int, seconds := 2.5) -> void:
	_cheer[side] = 1.0
	_cheer_left[side] = seconds
	_eager[side] = 1.0
	# Sprinkles from the towers on both sides of the gate.
	for tower: Array in CastleMap.TOWERS.slice(0, 4):
		var top := CastleMap.at(side, tower[0])
		top.y = float(tower[2]) + 0.4
		_bursts.spray(Bursts.Kind.CONFETTI, SPRINKLES + [CastleArena.TEAMS[side]], 26, top, Vector3.UP, 7.5, 2.0, 2.4, {size = 0.17, gravity = 6.0, drag = 1.1, spin = 9.0})


## Their king is on the way: that side starts to jump, without the sprinkles.
func hope(side: int) -> void:
	_cheer[side] = maxf(_cheer[side], 0.6)
	_cheer_left[side] = maxf(_cheer_left[side], 2.0)
	_eager[side] = maxf(_eager[side], 0.6)


func skid(feet: Vector3, velocity: Vector3) -> void:
	var trail := -velocity.normalized() * 0.45 + Vector3.UP
	_bursts.spray(Bursts.Kind.PUFF, CHOCOLATE, 3, feet + Vector3.UP * 0.13, trail, 1.8, 1.0, 0.26, {size = 0.054, gravity = 12.0})


## Something fell into the chocolate.
func plop(at: Vector3, size := 1.0) -> void:
	_plops[_next_plop] = Vector4(at.x, at.z, 0.0, size)
	_next_plop = (_next_plop + 1) % PLOPS
	var top := Vector3(at.x, flood.level(at.z) + 0.1, at.z)
	_bursts.spray(Bursts.Kind.PUFF, CHOCOLATE, int(16 * size), top, Vector3.UP, 5.0 * size, 2.0, 0.8, {size = 0.17, gravity = 15.0, drag = 0.5, growth = 0.7})
	_bursts.one(Bursts.Kind.RING, CHOCOLATE[1], top, Vector3.ZERO, 0.5, {size = 0.5, growth = 3.0})


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if _valley:
		_turn = fposmod(_turn + delta * (0.014 + 0.013 * _finale), 1.0)
		_valley.set_shader_parameter(&"phase", _turn)
	for side in 2:
		_jelly_age[side] = minf(9.0, _jelly_age[side] + delta)
		_jellies[side].set_shader_parameter(&"since", _jelly_age[side])
		_cheer_left[side] -= delta
		if _cheer_left[side] <= 0.0:
			_cheer[side] = move_toward(_cheer[side], 0.0, delta * 0.7)
			_eager[side] = move_toward(_eager[side], 0.0, delta * 0.7)
		_flags[side].set_shader_parameter(&"eager", _eager[side])
	if _crowd:
		shared("villager").set_shader_parameter(&"cheer_blue", _cheer[0])
		shared("villager").set_shader_parameter(&"cheer_red", _cheer[1])
	for fighter: Fighter in Fighter.all:
		var low := absf(fighter.center().x) < CastleMap.BANK and fighter.center().y < flood.level(fighter.center().z) + 0.32
		if low and not _was_low.get(fighter, false):
			plop(fighter.center(), 1.6)
			_dipped[fighter] = 1.0
			Bus.dared.emit(fighter, &"castle_choc")
		_was_low[fighter] = low
	for fighter: Variant in _dipped.keys():
		if not is_instance_valid(fighter):
			_dipped.erase(fighter)
		elif fighter.state != Fighter.State.OUT:
			_dipped[fighter] = maxf(0.0, _dipped[fighter] - delta / DRIP_TIME)
			fighter.skin.set_dipped(_dipped[fighter])
			if randf() < delta * 9.0 * float(_dipped[fighter]):
				_bursts.spray(Bursts.Kind.PUFF, CHOCOLATE, 1, fighter.center() + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), Vector3.DOWN, 0.6, 0.0, 0.4, {size = 0.07, gravity = 12.0})
			if _dipped[fighter] <= 0.0:
				_dipped.erase(fighter)
	for index in PLOPS:
		_plops[index].z = minf(9.0, _plops[index].z + delta)
	_river.set_shader_parameter(&"plops", _plops)
	for one in _adrift:
		var far := fposmod(float(one.get_meta(&"start")) + now * 0.62, 35.0)
		var lane: float = one.get_meta(&"lane")
		var beat := now * 1.3 + lane * 2.0
		var z := -17.4 + far
		var surface := flood.level(z)
		if absf(z) < 2.6 or absf(z + 12.1) < 1.9:
			surface = minf(surface, -0.62)
		one.position = Vector3(lane + 0.3 * sin(far * 0.5 + lane), surface - 0.16 + 0.05 * sin(beat) - maxf(0.0, far - 33.6) * 3.0, z)
		one.rotation = Vector3(0.12 * sin(beat * 0.8), far * 0.35 + lane, 0.14 * cos(beat))
	for index in _aloft.size():
		var home: Vector3 = _aloft[index].get_meta(&"home")
		_aloft[index].position = home + Vector3(sin(now * 0.06 + index * 2.0) * 3.0, sin(now * 0.32 + index) * 0.5, 0)
		_aloft[index].rotation.y = sin(now * 0.1 + index) * 0.15


func _exit_tree() -> void:
	for fighter: Variant in _dipped:
		if is_instance_valid(fighter) and fighter.skin:
			fighter.skin.set_dipped(0.0)


func set_quality(level: int) -> void:
	environment.ssao_enabled = level > 0
	environment.glow_enabled = level > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level > 0 else DirectionalLight3D.SHADOW_ORTHOGONAL
	_dust.visible = level > 0
	if _valley:
		_valley.set_shader_parameter(&"relief", level > 0)
