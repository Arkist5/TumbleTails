class_name ClawLook
extends Node3D
## Everything you see that is not solid: the arcade outside, glass, lights, the claw's own body, the
## light it throws and the heap of prizes under the floor.

const HERE := "res://levels/claw/"
const DYES: Array[Color] = [Color("ff6fae"), Color("3fc8f2"), Color("ffcf3f"), Color("8f7bff")]
## x, z, yaw and size of the machines down the hall.
const HALL := [
	[-27.0, -31.0, 0.12, 1.15], [-11.0, -34.0, -0.05, 1.0], [4.0, -33.0, 0.04, 1.25], [20.0, -35.0, -0.1, 1.05], [36.0, -29.0, -0.5, 1.2],
	[-40.0, -14.0, 1.2, 1.1], [-41.0, 3.0, 1.57, 1.25], [-38.0, 20.0, 1.9, 1.0], [41.0, -9.0, -1.5, 1.05], [40.0, 8.0, -1.6, 1.25], [36.0, 25.0, -2.2, 1.1],
	[-22.0, 36.0, 3.0, 1.2], [-5.0, 39.0, 3.14, 1.05], [12.0, 37.0, 3.2, 1.2], [26.0, 40.0, 3.4, 1.0],
]
const GLOWS: Array[Color] = [Color("2fd0ff"), Color("ff5fa8"), Color("ffb52e"), Color("8a5cff"), Color("35e09a")]
const NEAR_FADE := {cabinet_crown = 19.0, cabinet_lamps = 19.0, cabinet_posts = 6.0}
const LAMP := Color(1.0, 0.94, 0.72)
const FINGERS := 3
const HEAP := 420

var environment := Environment.new()
var sun: DirectionalLight3D
var made: ShaderMaterial
var _arena: ClawCabinet
var _hub: Node3D
var _fingers: Array[Node3D] = []
var _cable: MeshInstance3D
var _trolley: Node3D
var _bridge: Node3D
var _disc: MeshInstance3D
var _beam: MeshInstance3D
var _lamp: SpotLight3D
var _meter: MeshInstance3D
var _lit := 0.0
var _panes: Array[MeshInstance3D] = []
var _thump := 0.0
var _dust: Array[GPUParticles3D] = []
var _dust_at := 0


func setup(arena: ClawCabinet) -> void:
	_arena = arena
	made = _shaded("claw_made")
	made.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	_add_air()
	_add_lights()


static func _shaded(file: String) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = load(HERE + file + ".gdshader")
	return out


func plain(colour: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = colour
	out.roughness = 0.8
	return out


func _add_air() -> void:
	var sky := Sky.new()
	sky.sky_material = _shaded("claw_arcade")
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.52, 0.86)
	environment.ambient_light_energy = 0.72
	environment.ambient_light_sky_contribution = 0.1
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_white = 6.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 1.5
	environment.ssao_light_affect = 0.1
	environment.glow_enabled = true
	environment.glow_intensity = 0.62
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.25
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.12
	environment.adjustment_saturation = 1.16
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.055, 0.018, 0.12)
	environment.fog_depth_begin = 24.0
	environment.fog_depth_end = 95.0
	environment.fog_density = 0.85
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = _side_light("Tubes", Color(1.0, 0.95, 0.90), 2.5, Vector3(-0.35, 0.95, 0.42))
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 48.0
	_side_light("Pink", Color(1.0, 0.45, 0.78), 0.85, Vector3(1.0, 0.45, 0.5))
	_side_light("Cyan", Color(0.35, 0.85, 1.0), 1.35, Vector3(-0.6, 0.4, -1.0))


func _side_light(label: String, tint: Color, energy: float, from: Vector3) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.name = label
	light.light_color = tint
	light.light_energy = energy
	light.light_specular = 0.4
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	light.look_at_from_position(from, Vector3.ZERO)
	add_child(light)
	return light


func _piece(mesh: Mesh, parent: Node = self, at := Vector3.ZERO, material: Material = made) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = material
	out.position = at
	parent.add_child(out)
	return out


# ---- The place --------------------------------------------------------------------------

func dress(art: Dictionary) -> void:
	for key: String in art:
		if key.begins_with("cabinet"):
			var part := _piece(art[key])
			part.name = key
			part.set_instance_shader_parameter(&"near_fade", NEAR_FADE.get(key, 0.0))
			if key != "cabinet_skirt":
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_glass()
	_add_heap(art)
	_add_hall(art)
	_add_dust()


func _add_glass() -> void:
	var glass: Dictionary = _arena.map.data.glass
	var paint := _shaded("claw_glass")
	paint.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	var deep: float = glass.front - glass.back
	var middle: float = (glass.front + glass.back) * 0.5
	for side: float in [-1.0, 1.0]:
		var pane := QuadMesh.new()
		pane.size = Vector2(deep, glass.tall + 1.0)
		pane.orientation = PlaneMesh.FACE_X
		var one := _piece(pane, self, Vector3(side * glass.x, glass.tall * 0.5 - 0.5, middle), paint)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_panes.append(one)


## Everything anybody ever dropped, a long way down.
func _add_heap(art: Dictionary) -> void:
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_colors = true
	var ball := SphereMesh.new()
	ball.radius = 0.62
	ball.height = 1.24
	ball.radial_segments = 20
	ball.rings = 10
	flock.mesh = art.get("heap_ball", ball)
	flock.instance_count = HEAP
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	for i in HEAP:
		var at := Vector3(dice.randf_range(-10.7, 10.7), 0.0, dice.randf_range(-6.9, 7.1))
		at.y = -5.6 + 0.5 * dice.randf() + 0.5 * sin(at.x * 0.7) * cos(at.z * 0.8)
		flock.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(dice.randf() * TAU, dice.randf() * TAU, 0)).scaled(Vector3.ONE * dice.randf_range(0.8, 1.15)), at))
		flock.set_instance_color(i, DYES[i % DYES.size()].lerp(Color.WHITE, 0.25 * dice.randf()))
	var heap := MultiMeshInstance3D.new()
	heap.name = "Heap"
	heap.multimesh = flock
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.35
	paint.emission_enabled = true
	paint.emission = Color(0.10, 0.03, 0.14)
	heap.material_override = paint
	heap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(heap)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(26, 20)
	_piece(floor_mesh, self, Vector3(0, -6.0, 0.2), plain(Color("1b0f33"))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The rest of the arcade: a carpet, and two rows of other machines.
func _add_hall(art: Dictionary) -> void:
	var carpet := PlaneMesh.new()
	carpet.size = Vector2(190, 190)
	var rug := _piece(carpet, self, Vector3(0, -7.2, 0), _shaded("claw_carpet"))
	rug.name = "Carpet"
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not art.has("neighbour"):
		return
	for i in HALL.size():
		var spot: Array = HALL[i]
		var other := _piece(art.neighbour, self, Vector3(spot[0], -7.2, spot[1]))
		other.rotation.y = spot[2]
		other.scale = Vector3.ONE * float(spot[3])
		other.set_instance_shader_parameter(&"dye", GLOWS[i % GLOWS.size()])
		other.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_dust() -> void:
	for i in 2:
		var puff := GPUParticles3D.new()
		puff.amount = 46
		puff.lifetime = 1.3
		puff.one_shot = true
		puff.explosiveness = 0.9
		puff.emitting = false
		var go := ParticleProcessMaterial.new()
		go.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		go.emission_box_extents = Vector3(3.6, 0.1, 2.2)
		go.direction = Vector3.UP
		go.spread = 60.0
		go.initial_velocity_min = 1.0
		go.initial_velocity_max = 4.0
		go.gravity = Vector3(0, -3.0, 0)
		go.scale_min = 0.12
		go.scale_max = 0.34
		go.color = Color(1, 0.92, 0.98)
		puff.process_material = go
		var bit := SphereMesh.new()
		bit.radius = 0.5
		bit.height = 1.0
		bit.radial_segments = 8
		bit.rings = 4
		var fluff := StandardMaterial3D.new()
		fluff.vertex_color_use_as_albedo = true
		fluff.roughness = 1.0
		bit.material = fluff
		puff.draw_pass_1 = bit
		add_child(puff)
		_dust.append(puff)


func open_tray(at: Vector3) -> void:
	var puff := _dust[_dust_at]
	_dust_at = (_dust_at + 1) % _dust.size()
	puff.global_position = at
	puff.restart()
	puff.emitting = true


# ---- The claw ---------------------------------------------------------------------------

func dress_claw(claw: ClawMachine) -> void:
	var art := ClawBuilder.load_art()
	_bridge = _holder("Bridge")
	_trolley = _holder("Trolley")
	_hub = _holder("Hub")
	var steel := plain(Color("c8cfe0"))
	_piece(art.get("claw_bridge", _box(Vector3(0.5, 0.4, 15.0))), _bridge, Vector3.ZERO, made if art.has("claw_bridge") else steel)
	_piece(art.get("claw_trolley", _box(Vector3(1.4, 0.5, 1.2))), _trolley, Vector3.ZERO, made if art.has("claw_trolley") else steel)
	_piece(art.get("claw_hub", _box(Vector3(0.9, 0.7, 0.9))), _hub, Vector3.ZERO, made if art.has("claw_hub") else steel)
	for i in FINGERS:
		var root := Node3D.new()
		root.rotation.y = TAU * i / FINGERS
		_hub.add_child(root)
		var joint := Node3D.new()
		joint.position = Vector3(0, -0.28, 0.62)
		root.add_child(joint)
		_piece(art.get("claw_finger", _box(Vector3(0.2, 2.2, 0.2))), joint, Vector3.ZERO if art.has("claw_finger") else Vector3(0, -1.0, 0.3), made if art.has("claw_finger") else steel)
		_fingers.append(joint)
	var rope := CylinderMesh.new()
	rope.top_radius = 0.06
	rope.bottom_radius = 0.06
	rope.height = 1.0
	rope.radial_segments = 8
	_cable = _piece(rope, self, Vector3.ZERO, plain(Color("35304a")))
	_cable.name = "Cable"
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * 2.0 * (ClawMachine.REACH + 0.16)
	_disc = _piece(sheet, self, Vector3.ZERO, _shaded("claw_light"))
	_disc.name = "Spot"
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = ClawMachine.REACH
	cone.height = 1.0
	cone.radial_segments = 32
	cone.cap_top = false
	cone.cap_bottom = false
	_beam = _piece(cone, self, Vector3.ZERO, _shaded("claw_beam"))
	_beam.name = "Beam"
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_claw(claw, 0.0)


func _holder(label: String) -> Node3D:
	var out := Node3D.new()
	out.name = label
	add_child(out)
	return out


static func _box(size: Vector3) -> BoxMesh:
	var out := BoxMesh.new()
	out.size = size
	return out


func reset() -> void:
	_lit = 0.0


func show_claw(claw: ClawMachine, dt: float) -> void:
	var at := claw.pose()
	_hub.transform = at
	var rail := ClawMachine.TOP + 1.25
	_bridge.position = Vector3(claw.hub.x, rail, 0.1)
	_trolley.position = Vector3(claw.hub.x, rail, claw.hub.z)
	var top := _trolley.position + Vector3.DOWN * 0.25
	var end := at * Vector3(0, 0.5, 0)
	var way := top - end
	var stretch := Basis(Quaternion(Vector3.UP, way.normalized())) if way.length() > 0.01 else Basis.IDENTITY
	stretch.y *= way.length()
	_cable.transform = Transform3D(stretch, (top + end) * 0.5)
	for finger in _fingers:
		finger.rotation.x = -deg_to_rad(lerpf(4.0, 34.0, claw.opening))
	_lit = move_toward(_lit, 1.0 if claw.is_lit() else 0.0, dt * 6.0)
	_disc.visible = _lit > 0.01
	_beam.visible = _disc.visible
	if not _disc.visible:
		return
	var tint := Look.of(claw.driver.me) if claw.driver else LAMP
	_disc.position = claw.aim + Vector3.UP * 0.07
	var high := at.origin.y - 0.4 - claw.aim.y
	_beam.position = claw.aim + Vector3.UP * high * 0.5
	_beam.scale = Vector3(1, maxf(high, 0.1), 1)
	for part: MeshInstance3D in [_disc, _beam]:
		part.set_instance_shader_parameter(&"tint", tint)
		part.set_instance_shader_parameter(&"heat", claw.heat())
		part.set_instance_shader_parameter(&"strength", _lit)


func set_quality(level: int) -> void:
	environment.ssao_enabled = level >= 2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	ShadowDetail.sun(level, [2048, 3072, 4096][level])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = [4.0, 2.0, 1.0][level]
