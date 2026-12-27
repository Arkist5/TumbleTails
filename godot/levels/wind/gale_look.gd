class_name GaleLook
extends Node3D
## Everything at Galesail Peaks that you see and is not solid: light, clouds, cloth, kites, wind.

const SHADERS := "res://levels/wind/shaders/"
const OLD := "res://arena/shaders/"
const HARBOUR := "res://levels/wind/harbour.glb"
const SUN_WAY := Vector3(-0.50, 0.80, 0.34)
const SEA := -8.2
const DYES := [Color("e8453c"), Color("ffc53d"), Color("fff3dc"), Color("23a7b8"), Color("f2814a"), Color("3a62c4")]
## Pole foot, height, flag size.
const FLAGS := [[Vector3(-4.75, 1.7, -7.7), 3.4, 1.0], [Vector3(6.0, 3.3, -7.6), 3.0, 1.0], [Vector3(-12.0, 0.9, -3.1), 3.0, 0.9], [Vector3(12.1, 0.5, -2.0), 2.9, 0.9]]
const LINES := [[Vector3(-4.75, 4.9, -7.7), Vector3(-1.7, 6.6, -9.0), 0.5, 9], [Vector3(2.2, 6.9, -9.0), Vector3(6.0, 6.1, -7.6), 0.55, 11], [Vector3(6.0, 6.1, -7.6), Vector3(12.1, 3.2, -2.0), 1.0, 18], [Vector3(-4.75, 4.9, -7.7), Vector3(-12.0, 3.7, -3.1), 0.9, 19]]
const KITES := [[Vector3(-8.0, 8.6, -13.0), Vector3(-8.0, 0.9, -4.2), 1.5, 0], [Vector3(10.5, 9.4, -14.0), Vector3(11.5, 0.5, -2.6), 1.7, 3], [Vector3(-14.5, 6.0, -8.0), Vector3(-12.2, 0.9, -2.0), 1.2, 1], [Vector3(15.5, 5.6, -8.0), Vector3(12.3, 0.5, -0.8), 1.2, 4]]
const VANE := Vector3(0.75, 1.7, -8.5)

static var _materials := {}

var arena: Galesail
var environment: Environment
var sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _sea: MeshInstance3D
var _wisps: MeshInstance3D
var _ribbons: MultiMeshInstance3D
var _petals: GPUParticles3D
var _blast: GPUParticles3D
var _breezes: Array[MeshInstance3D] = []
var _grass: Array[MultiMeshInstance3D] = []
var _puffs: Array[GPUParticles3D] = []
var _puff_at := 0
var _trickle := {}
var _vane: Node3D
var _mill: Node3D
var _flags: Array[Node3D] = []
var _kites: Array = []
var _ships: Array[Node3D] = []
var _courier: Node3D
var _course := 0.07
var _swell := 0.0
var _wheels: Array = []
var _barrel: Node3D
var _bellows: Node3D
var _aim: MeshInstance3D
var _strings: MeshInstance3D
var _aim_paint: ShaderMaterial
var _flash := 0.0
var _flow := 0.0
var _gale := 0.0
var _tell := 0.0
var _turned := 0.0
var _turning := 0.0
var _way := Vector2.RIGHT


static func material_for(key: String) -> Material:
	for kind: String in ["wood", "cloth", "paint", "metal", "leaf"]:
		if key.ends_with("__" + kind) or key == kind:
			return _shared(kind)
	if key.begins_with("crate") or key == "barrel" or key.begins_with("barrel"):
		return _shared("wood")
	if key.begins_with("jug"):
		return _shared("jug")
	return _shared("stone")


static func _shared(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var material := ShaderMaterial.new()
	var file: String = {stone = OLD + "stone", wood = OLD + "craft", jug = OLD + "craft", leaf = OLD + "foliage", tuft = OLD + "grass", sea = SHADERS + "gale_sea", wisps = SHADERS + "gale_sea", dust = OLD + "dust",
		cloth = SHADERS + "gale_cloth", paint = SHADERS + "gale_paint", metal = SHADERS + "gale_paint", ribbon = SHADERS + "gale_ribbon", breeze = SHADERS + "gale_breeze", cumulus = SHADERS + "gale_cumulus",
		harbour = SHADERS + "gale_harbour"}[kind]
	material.shader = load(file + ".gdshader")
	var give := func(values: Dictionary) -> void:
		for key: String in values:
			material.set_shader_parameter(key, values[key])
	if kind in ["stone", "wood", "jug", "paint", "metal"]:
		give.call({stone_map = load("res://arena/textures/stone.png"), moss_map = load("res://arena/textures/moss.png")})
	if kind in ["sea", "wisps", "dust", "cumulus"]:
		give.call({cloud_map = load("res://arena/textures/cloud.png")})
	match kind:
		"stone":
			give.call({cool = Color("a29d94"), warm = Color("c1ad88"), dirt = Color("625e55"), edge = Color("e5d9bf"), moss_dark = Color("44774a"), moss_light = Color("7da457"), ember = Color("ffd27a")})
		"wood":
			give.call({wood = Color("c08a56"), iron = Color("4a5568"), rope = Color("e0c08a"), bronze = Color("e2a640")})
		"jug":
			give.call({pot = true, clay = Color("e9e2d2"), glaze = Color("2f74c9"), slip = Color("ffffff")})
		"tuft":
			give.call({root = Color("448149"), tip = Color("9fb964")})
		"metal":
			give.call({shine = 1.0})
		"sea", "wisps":
			give.call({sun_way = SUN_WAY, deep = Color("3568b0"), blue = Color("589eda")})
		"harbour":
			give.call({sun_way = SUN_WAY})
		"dust":
			give.call({lit = Vector3(3.2, 3.2, 3.1), dim = Vector3(1.5, 1.9, 2.5), thick = 0.5})
		"cumulus":
			give.call({sun_way = SUN_WAY, sea = SEA})
	if kind == "wisps":
		give.call({veil = 1.0, drift = 5.0})
	_materials[kind] = material
	return material


func setup(in_arena: Galesail) -> void:
	arena = in_arena
	_add_sky()
	_add_lights()
	_sea = _add_sea("sea", 0.0)
	_wisps = _add_sea("wisps", 1.1)
	_add_ribbons()


func _add_sky() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "gale_sky.gdshader")
	material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	material.set_shader_parameter(&"sun_way", SUN_WAY)
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.72, 1.0)
	environment.ambient_light_energy = 0.42
	environment.ambient_light_sky_contribution = 0.25
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 0.93
	environment.tonemap_white = 5.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.74, 0.88, 1.0)
	environment.fog_light_energy = 0.9
	environment.fog_density = 0.6
	environment.fog_depth_begin = 32.0
	environment.fog_depth_end = 190.0
	environment.fog_depth_curve = 0.9
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 2.4
	environment.glow_enabled = true
	environment.glow_intensity = 0.4
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.7
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.2
	environment.adjustment_saturation = 1.26
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.89, 0.70)
	sun.light_energy = 3.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 50.0
	sun.look_at_from_position(SUN_WAY, Vector3.ZERO)
	add_child(sun)
	_fill = DirectionalLight3D.new()
	_fill.name = "Fill"
	_fill.light_color = Color(0.72, 0.86, 1.0)
	_fill.light_energy = 0.5
	_fill.light_specular = 0.15
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_fill.look_at_from_position(Vector3(0.7, 0.5, 0.8), Vector3.ZERO)
	add_child(_fill)


func _add_sea(kind: String, lift: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 420) if kind == "sea" else Vector2(130, 110)
	plane.subdivide_width = 130 if kind == "sea" else 60
	plane.subdivide_depth = 130 if kind == "sea" else 50
	var mesh := MeshInstance3D.new()
	mesh.name = kind.capitalize()
	mesh.mesh = plane
	mesh.material_override = _shared(kind)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = Vector3(0, SEA + lift, 0)
	mesh.sorting_offset = -40.0 if kind == "sea" else -30.0
	add_child(mesh)
	return mesh


func _add_ribbons() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 73:
		for side: float in [0.0, 1.0]:
			tool.set_uv(Vector2(i / 72.0, side))
			tool.add_vertex(Vector3(i / 72.0, side, 0))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = tool.commit()
	many.instance_count = 60
	var chance := RandomNumberGenerator.new()
	chance.seed = 12
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(chance.randf(), (i + chance.randf()) / many.instance_count, chance.randf(), chance.randf()))
	_ribbons = MultiMeshInstance3D.new()
	_ribbons.name = "Ribbons"
	_ribbons.multimesh = many
	_ribbons.material_override = _shared("ribbon")
	_ribbons.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 30, 60))
	_ribbons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbons)


## A thin sheet just over an island's floor that shows the wind crossing it and the calm behind things.
func breeze_for(poly: PackedVector2Array, middle: Vector3, blocks: Array) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces: Array[PackedVector2Array] = [poly]
	for block: Dictionary in blocks:
		var next: Array[PackedVector2Array] = []
		for piece in pieces:
			for part in Geometry2D.clip_polygons(piece, RuinsMap.block_poly(block)):
				next.append(part)
		if next.size() == pieces.size():
			pieces = next
	for piece in pieces:
		for i in Geometry2D.triangulate_polygon(piece):
			tool.add_vertex(Vector3(piece[i].x - middle.x, 0.055, piece[i].y - middle.z))
	var out := MeshInstance3D.new()
	out.name = "Breeze"
	out.mesh = tool.commit()
	out.material_override = _shared("breeze")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.sorting_offset = -5.0
	_breezes.append(out)
	return out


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
	out.material_override = _shared("tuft")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grass.append(out)
	return out


func _mesh(art: Dictionary, key: String, instead: Mesh, parent: Node3D = null) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = key
	out.mesh = art.get(key, instead)
	out.material_override = material_for(key)
	if parent:
		parent.add_child(out)
	return out


func dress_vent(vent: GaleVent, art: Dictionary) -> Node3D:
	var holder := Node3D.new()
	var frame := _mesh(art, "vent__paint", null, holder)
	frame.position.y = 0.0
	var plain := CylinderMesh.new()
	plain.height = 0.06
	plain.top_radius = 0.7
	plain.bottom_radius = 0.7
	plain.radial_segments = 5
	var wheel := _mesh(art, "pinwheel__paint", plain, holder)
	wheel.position.y = 0.05
	wheel.material_override = _shared("paint")
	var tube := CylinderMesh.new()
	tube.top_radius = 0.95
	tube.bottom_radius = 0.95
	tube.height = vent.height
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 32
	tube.rings = 8
	var air := MeshInstance3D.new()
	air.mesh = tube
	air.position.y = vent.height / 2.0 + 0.1
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADERS + "gale_vent.gdshader")
	air.material_override = paint
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(air)
	_wheels.append([vent, wheel, air, paint])
	return holder


func dress_cannon(cannon: GaleCannon, art: Dictionary) -> void:
	_mesh(art, "cannon_base__paint", null, cannon)
	_barrel = Node3D.new()
	cannon.add_child(_barrel)
	var horn := CylinderMesh.new()
	horn.top_radius = 0.5
	horn.bottom_radius = 0.2
	horn.height = 1.1
	if art.is_empty():
		var stand_in := _mesh({}, "horn", horn, _barrel)
		stand_in.rotation.x = PI / 2.0
		stand_in.position = Vector3(0, 0.8, 0.5)
	_mesh(art, "cannon_horn__metal", null, _barrel)
	_mesh(art, "cannon_body__paint", null, _barrel)
	_bellows = _mesh(art, "cannon_bellows__paint", null, _barrel)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 14
	var corner := func(i: int, k: int) -> void:
		var turn := lerpf(-GaleCannon.CONE, GaleCannon.CONE, float(i) / steps)
		var far: float = lerpf(0.85, cannon.reach, float(k) / 4.0)
		tool.set_uv(Vector2(float(i) / steps, float(k) / 4.0))
		tool.add_vertex(Vector3(sin(turn) * far, 0.07, cos(turn) * far))
	for i in steps:
		for k in 4:
			for c: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i + 1, k]]:
				corner.call(c[0], c[1])
	_aim = MeshInstance3D.new()
	_aim.mesh = tool.commit()
	_aim_paint = ShaderMaterial.new()
	_aim_paint.shader = load(SHADERS + "gale_aim.gdshader")
	_aim.material_override = _aim_paint
	_aim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim.sorting_offset = -4.0
	_barrel.add_child(_aim)
	_blast = _make_blast()
	_barrel.add_child(_blast)
	cannon.fired.connect(func(_at: Vector3, _to: Vector3) -> void:
		_flash = 1.0
		_blast.restart())


func dress(art: Dictionary) -> void:
	for i in 5:
		_puffs.append(_puff(34, 2.8, true))
	for id: StringName in arena.stones:
		_trickle[id] = _puff(14, 1.3, false)
		_trickle[id].position = arena.stones[id].position + Vector3(0, -0.7, 0)
	_petals = _make_petals(art.get("petal"))
	add_child(_petals)
	if art.is_empty():
		return
	for key: String in ["scenery", "scenery__wood", "scenery__paint", "scenery__leaf", "scenery__cloth"]:
		if art.has(key):
			_mesh(art, key, null, self)
	_mill = Node3D.new()
	_mill.position = Vector3(3.3, 8.25, -10.0)
	_mill.rotation.x = -0.06
	add_child(_mill)
	_mesh(art, "blades__wood", null, _mill)
	_mesh(art, "blades__cloth", null, _mill)
	_vane = Node3D.new()
	_vane.position = VANE + Vector3(0, 5.2, 0)
	add_child(_vane)
	_mesh(art, "vane__metal", null, _vane)
	for entry: Array in FLAGS:
		var holder := Node3D.new()
		holder.position = entry[0] + Vector3(0, float(entry[1]) - 0.1, 0)
		holder.scale = Vector3.ONE * float(entry[2])
		add_child(holder)
		_mesh(art, "flag%d__cloth" % (_flags.size() % 3), null, holder)
		_flags.append(holder)
	_string_bunting(art.get("pennant"))
	for entry: Array in KITES:
		var kite := Node3D.new()
		kite.scale = Vector3.ONE * float(entry[2])
		add_child(kite)
		_mesh(art, "kite%d__cloth" % (_kites.size() % 2), null, kite)
		_kites.append([kite, entry])
	_strings = MeshInstance3D.new()
	_strings.mesh = ImmediateMesh.new()
	_strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var thread := StandardMaterial3D.new()
	thread.albedo_color = Color(1, 1, 1, 0.8)
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_strings.material_override = thread
	add_child(_strings)
	for spot: Array in [[Vector3(-26, -4.5, -30), 0.7, 1.5], [Vector3(27, -3.0, -36), -0.6, 1.7], [Vector3(-9, 1.0, -58), 0.25, 1.9]]:
		var ship := Node3D.new()
		ship.position = spot[0]
		ship.rotation.y = spot[1]
		ship.scale = Vector3.ONE * float(spot[2])
		ship.set_meta(&"home", spot[0])
		add_child(ship)
		_mesh(art, "ship__wood", null, ship)
		_mesh(art, "ship__cloth", null, ship)
		_ships.append(ship)
	_pile_clouds(art)
	_add_harbour()


func _add_harbour() -> void:
	if not ResourceLoader.exists(HARBOUR):
		return
	var scene := (load(HARBOUR) as PackedScene).instantiate()
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mesh.material_override = _shared("cumulus") if mesh.name == &"banks" else _shared("harbour")
		if mesh.name == &"courier":
			_courier = mesh
			mesh.extra_cull_margin = 1.0
	_sail(0.0)
	add_child(scene)


func _sail(delta: float) -> void:
	if _courier == null:
		return
	# Skim the southern channel below the HUD, then climb over the tall ships in the north.
	_course = fmod(_course + delta * (0.035 + 0.009 * _gale), TAU)
	_swell += delta * 0.82
	var east := sin(_course)
	var south := cos(_course)
	var rise := smoothstep(-0.9, -0.08, -south)
	var climb := smoothstep(0.2, 0.8, -south)
	var altitude := 0.65 + rise * 4.5 + climb * 14.0 + sin(_swell) * 0.49
	var lift := east * (rise * (1.0 - rise) * 0.38 + climb * (1.0 - climb) * 0.64)
	_courier.position = Vector3(east * 61.0, altitude, south * 61.0)
	_courier.rotation = Vector3(sin(_swell * 0.74) * 0.07, _course, lift + cos(_swell) * 0.046)


func _pile_clouds(art: Dictionary) -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 21
	var spots := [[-34, -20, 9], [36, -24, 10], [-20, -44, 13], [22, -52, 15], [2, -70, 18], [-48, -52, 18], [54, -58, 19], [-24, 4, 5.5], [25, 6, 5.5], [-17, -17, 5], [18, -17, 4.6], [-72, -84, 27], [76, -90, 28], [8, -30, 6], [-13, 17, 4.2], [14, 18, 4.4]]
	for i in spots.size():
		var cloud := MeshInstance3D.new()
		cloud.mesh = art.get("cloud%d" % (i % 3))
		cloud.material_override = _shared("cumulus")
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.position = Vector3(spots[i][0], SEA - 0.4, spots[i][1])
		cloud.rotation.y = chance.randf_range(-0.5, 0.5) + (PI if chance.randf() > 0.5 else 0.0)
		cloud.scale = Vector3.ONE * float(spots[i][2])
		add_child(cloud)


func _string_bunting(mesh: Mesh) -> void:
	if mesh == null:
		return
	var places: Array[Transform3D] = []
	var rope := SurfaceTool.new()
	rope.begin(Mesh.PRIMITIVE_LINES)
	for line: Array in LINES:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		var count: int = line[3]
		var at := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3.DOWN * float(line[2]) * 4.0 * t * (1.0 - t)
		for i in count:
			var here: Vector3 = at.call((i + 0.5) / count)
			var along: Vector3 = (at.call((i + 0.6) / count) - here).normalized()
			places.append(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)).orthonormalized(), here))
		for i in 24:
			rope.add_vertex(at.call(i / 24.0))
			rope.add_vertex(at.call((i + 1) / 24.0))
	var string := MeshInstance3D.new()
	string.mesh = rope.commit()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.95, 0.9, 0.8)
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	string.material_override = plain
	add_child(string)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, DYES[i % 5].srgb_to_linear())
	var out := MultiMeshInstance3D.new()
	out.name = "Bunting"
	out.multimesh = many
	out.material_override = _shared("cloth")
	add_child(out)


func _make_petals(mesh: Mesh) -> GPUParticles3D:
	var petals := GPUParticles3D.new()
	petals.name = "Petals"
	petals.amount = 190
	petals.lifetime = 2.6
	petals.emitting = false
	petals.local_coords = false
	petals.visibility_aabb = AABB(Vector3(-24, -10, -14), Vector3(60, 24, 28))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(7, 3.0, 9)
	move.direction = Vector3(1, 0.08, 0)
	move.spread = 9.0
	move.initial_velocity_min = 9.0
	move.initial_velocity_max = 15.0
	move.gravity = Vector3(0, -0.6, 0)
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 3.0
	move.turbulence_noise_scale = 2.5
	move.particle_flag_rotate_y = true
	move.angle_max = 360.0
	move.angular_velocity_min = -500.0
	move.angular_velocity_max = 500.0
	move.scale_min = 0.9
	move.scale_max = 1.8
	move.color_initial_ramp = RuinsLook._ramp([Color("ff6fa0"), Color("ff9dc0"), Color("ffc93c"), Color("ff5c8e")])
	petals.process_material = move
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	if mesh == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.13, 0.09)
		mesh = quad
	petals.draw_pass_1 = mesh
	petals.material_override = paint
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return petals


func _make_blast() -> GPUParticles3D:
	var blast := GPUParticles3D.new()
	blast.amount = 34
	blast.lifetime = 0.5
	blast.one_shot = true
	blast.explosiveness = 0.85
	blast.emitting = false
	blast.position = Vector3(0, 0.85, 1.0)
	blast.visibility_aabb = AABB(Vector3(-8, -4, -2), Vector3(16, 8, 14))
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3(0, 0.06, 1)
	move.spread = 26.0
	move.flatness = 0.6
	move.initial_velocity_min = 11.0
	move.initial_velocity_max = 24.0
	move.damping_min = 18.0
	move.damping_max = 30.0
	move.gravity = Vector3.ZERO
	move.scale_min = 0.6
	move.scale_max = 1.7
	move.angle_max = 360.0
	move.alpha_curve = _fade()
	blast.process_material = move
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 1.15
	card.material = _shared("dust")
	blast.draw_pass_1 = card
	return blast


func _puff(amount: int, life: float, burst: bool) -> GPUParticles3D:
	var puff := GPUParticles3D.new()
	puff.amount = amount
	puff.lifetime = life
	puff.one_shot = burst
	puff.explosiveness = 0.75 if burst else 0.0
	puff.emitting = false
	puff.visibility_aabb = AABB(Vector3(-8, -9, -8), Vector3(16, 14, 16))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(2.4, 0.3, 2.2)
	move.direction = Vector3.UP
	move.spread = 90.0
	move.initial_velocity_min = 0.6 if burst else 0.1
	move.initial_velocity_max = 2.8 if burst else 0.5
	move.gravity = Vector3(0.2, -0.6, 0.1) if burst else Vector3(0, -2.2, 0)
	move.damping_min = 0.8
	move.damping_max = 1.6
	move.scale_min = 0.6
	move.scale_max = 1.8
	move.alpha_curve = _fade()
	move.angle_max = 360.0
	puff.process_material = move
	var card := QuadMesh.new()
	card.size = Vector2.ONE * (1.9 if burst else 0.7)
	card.material = _shared("dust")
	puff.draw_pass_1 = card
	add_child(puff)
	return puff


static func _fade() -> CurveTexture:
	var curve := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.6, 0.7), Vector2(1, 0)]:
		curve.add_point(p)
	var out := CurveTexture.new()
	out.curve = curve
	return out


func warm_up() -> void:
	for puff in _puffs:
		puff.position = Vector3(0, -40, 0)
		puff.restart()
	_blast.restart()


func reset() -> void:
	for id: StringName in _trickle:
		_trickle[id].emitting = false
	_gale = 0.0
	_tell = 0.0
	if _petals:
		_petals.emitting = false


func shake(id: StringName, amount: float) -> void:
	if _trickle.has(id):
		_trickle[id].emitting = amount < 0.98


func crumble(at: Vector3, id: StringName) -> void:
	if _trickle.has(id):
		_trickle[id].emitting = false
	if _puffs.is_empty():
		return
	_puffs[_puff_at].position = at + Vector3(0, -0.8, 0)
	_puffs[_puff_at].restart()
	_puff_at = (_puff_at + 1) % _puffs.size()


func _process(delta: float) -> void:
	var wind := arena.wind
	if wind == null or _barrel == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var telling := wind.phase == GaleWind.Phase.TELL and arena.running
	_gale = lerpf(_gale, wind.strength, 1.0 - exp(-9.0 * delta))
	_tell = move_toward(_tell, 1.0 if telling else 0.0, delta * 2.5)
	# Cloth, ribbons and vane share one direction. It swings round with a bounce, like the real thing.
	var goal := atan2(wind.way.z, wind.way.x)
	_turning += (angle_difference(_turned, goal) * 60.0 - _turning * 5.2) * minf(delta, 0.03)
	_turned += _turning * delta
	_way = Vector2(cos(_turned), sin(_turned))
	_flow += delta * (2.0 + 15.0 * maxf(_gale, _tell * 0.35))
	var clean := Vector2(wind.way.x, wind.way.z)
	for kind: String in ["cloth", "ribbon", "breeze"]:
		var paint := _shared(kind)
		paint.set_shader_parameter(&"way", _way if kind == "cloth" else clean)
		paint.set_shader_parameter(&"gale", _gale + (_tell * 0.35 if kind == "cloth" else 0.0))
		paint.set_shader_parameter(&"flow", _flow)
	_ribbons.visible = _gale > 0.02
	_show_breeze(wind)
	if _petals:
		_petals.emitting = _gale > 0.35 or _tell > 0.5
		_petals.rotation.y = -atan2(clean.y, clean.x)
		_petals.position = Vector3(0, 3.0, 0) - wind.way * 12.0
	_move_things(t, delta)


func _show_breeze(wind: GaleWind) -> void:
	var seen := _gale > 0.02 or _tell > 0.02
	for sheet in _breezes:
		sheet.visible = seen
	if not seen:
		return
	var paint := _shared("breeze")
	paint.set_shader_parameter(&"tell", _tell)
	var spots := PackedVector4Array()
	var levels := PackedVector2Array()
	for lee in wind.lees:
		if spots.size() < 24:
			spots.append(Vector4(lee.at.x, lee.at.y, lee.half, lee.long))
			levels.append(Vector2(lee.low, lee.high))
	paint.set_shader_parameter(&"count", spots.size())
	spots.resize(24)
	levels.resize(24)
	paint.set_shader_parameter(&"lees", spots)
	paint.set_shader_parameter(&"levels", levels)


func _move_things(t: float, delta: float) -> void:
	var cannon := arena.cannon
	_barrel.rotation.y = cannon.yaw
	var squeeze := cannon.squeeze()
	_bellows.scale = Vector3(1.0 + squeeze * 0.12, 1.0 - squeeze, 1.0)
	_barrel.position.z = 0.0
	_flash = move_toward(_flash, 0.0, delta * 2.4)
	_aim_paint.set_shader_parameter(&"full", 1.0 if cannon.full >= 1.0 else 0.0)
	_aim_paint.set_shader_parameter(&"blast", _flash)
	for entry: Array in _wheels:
		var vent: GaleVent = entry[0]
		entry[1].rotation.y += delta * vent.spin * 13.0
		entry[2].visible = vent.running
		entry[3].set_shader_parameter(&"busy", vent.spin)
	if _vane == null:
		return
	_mill.rotate_object_local(Vector3.BACK, -delta * (0.35 + _gale * 2.6))
	_vane.rotation.y = -_turned
	for i in _flags.size():
		_flags[i].rotation.y = -_turned + sin(t * 1.3 + i * 2.0) * 0.12
	for ship in _ships:
		var home: Vector3 = ship.get_meta(&"home")
		ship.position = home + Vector3(sin(t * 0.05 + home.x) * 3.0, sin(t * 0.5 + home.z) * 0.4, 0)
		ship.rotation.z = sin(t * 0.6 + home.x) * 0.04
	_sail(delta)
	_fly_kites(t)


func _fly_kites(t: float) -> void:
	var thread: ImmediateMesh = _strings.mesh
	thread.clear_surfaces()
	thread.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in _kites.size():
		var kite: Node3D = _kites[i][0]
		var entry: Array = _kites[i][1]
		var lift := 0.5 + _gale
		kite.position = entry[0] + Vector3(_way.x * (1.4 + _gale * 2.2) + sin(t * 0.9 + i * 2.0) * lift, sin(t * 1.7 + i) * 0.35 * lift, _way.y * 1.2)
		kite.rotation = Vector3(-0.25, sin(t * 0.7 + i) * 0.15, -_way.x * 0.32 + sin(t * 2.3 + i * 1.7) * 0.10 * lift)
		var foot: Vector3 = entry[1]
		for k in 10:
			for n: int in [k, k + 1]:
				var share := n / 10.0
				thread.surface_add_vertex(foot.lerp(kite.position, share) + Vector3.DOWN * sin(share * PI) * 1.1)
	thread.surface_end()


## 2 high, 1 medium, 0 low.
func set_quality(level: int) -> void:
	environment.ssao_enabled = level >= 2
	_wisps.visible = level >= 1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	ShadowDetail.sun(level, [2048, 3072, 4096][level])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	for grass in _grass:
		grass.multimesh.visible_instance_count = -1 if level >= 2 else grass.multimesh.instance_count * (level + 1) / 3
	if _petals:
		_petals.amount_ratio = [0.4, 0.7, 1.0][level]
	_shared("stone").set_shader_parameter(&"plain", level == 0)
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = [4.0, 2.0, 1.0][level]
