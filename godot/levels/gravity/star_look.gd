class_name StarLook
extends Node3D
## Everything you see that is not solid: light, space, the moon, glow, dust, the pull star's body.

const HERE := "res://levels/gravity/"
const SKYLINE := HERE + "star_skyline.glb"
const SUN_WAY := Vector3(-0.62, 0.86, 0.34)
## Glow, key light and dust for normal, moon and heavy.
const GLOW := [Color(1.0, 0.70, 0.30), Color(0.20, 0.92, 1.0), Color(1.0, 0.22, 0.42)]
const KEY := [Color(1.0, 0.86, 0.66), Color(0.74, 0.90, 1.0), Color(1.0, 0.68, 0.58)]
const AMBIENT := [Color(0.56, 0.52, 0.86), Color(0.42, 0.66, 0.92), Color(0.72, 0.44, 0.76)]
const CAST := [Color.WHITE, Color(0.72, 1.12, 1.2), Color(1.3, 0.72, 0.9)]
const SOAK := [0.0, 0.85, 1.0]
const DUST_FALL := [0.12, 1.5, -5.0]
const FAR := [["far0", Vector3(-27, -17, -38), 5.2], ["far1", Vector3(-33, -25, -14), 5.0], ["far2", Vector3(34, -24, -20), 4.4], ["far1", Vector3(1, -30, -34), 3.4], ["far2", Vector3(-9, -34, 2), 2.6], ["far0", Vector3(25, -30, 6), 2.8]]
const MOON_AT := Vector3(15.5, -9.0, -43.0)
const HUNG := [[-6.6, 1.5], [-4.6, 2.4], [-2.3, 1.7], [2.2, 1.3], [4.4, 2.6], [6.4, 1.6]]
const DYES := [Color(1.0, 0.80, 0.42), Color(0.55, 0.88, 0.90), Color(1.0, 0.62, 0.62)]

var environment := Environment.new()
var sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _rim: DirectionalLight3D
var _made: ShaderMaterial
var _far: ShaderMaterial
var _moon: MeshInstance3D
var _arena: Star
var _dust: GPUParticles3D
var _dust_move: ParticleProcessMaterial
var _puffs: Array[GPUParticles3D] = []
var _puff_at := 0
var _waves: Array[MeshInstance3D] = []
var _wave_age: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _wave_at := 0
var _star: Node3D
var _halo: MeshInstance3D
var _whirl: MeshInstance3D
var _in: GPUParticles3D
var _burst: GPUParticles3D
var _rise: GPUParticles3D
var _rain: GPUParticles3D
var _sky: ShaderMaterial
var _star_light: OmniLight3D
var _dial_light: OmniLight3D
var _lamps: Array[MeshInstance3D] = []
var _lamp_paint: Array[StandardMaterial3D] = []
var _hung: Array[Node3D] = []
var _drifting: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _wash := 40.0
var _pop_age := 9.0
var _cast := Color.WHITE
var _shown := Color.WHITE


func setup(arena: Star) -> void:
	_arena = arena
	_made = _paint(1.6)
	_far = _paint(1.1)
	_far.set_shader_parameter(&"far_haze", 0.3)
	_far.set_shader_parameter(&"self_light", 0.12)
	_add_sky()
	_add_lights()
	arena.gravity.turning.connect(_on_turning)
	arena.gravity.turned.connect(_on_turned)
	arena.gravity.stomped.connect(_on_stomped)
	arena.pull.popped.connect(_on_popped)


func _paint(lamp: float) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = load(HERE + "star_made.gdshader")
	out.set_shader_parameter(&"stone_map", load("res://arena/textures/stone.png"))
	out.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	out.set_shader_parameter(&"lamp_power", lamp)
	return out


func material_for(_key: String) -> Material:
	return _made


func _add_sky() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(HERE + "star_sky.gdshader")
	material.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	_sky = material
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = AMBIENT[0]
	environment.ambient_light_energy = 0.75
	environment.ambient_light_sky_contribution = 0.2
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 6.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 1.5
	environment.ssao_light_affect = 0.1
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.3
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.14
	environment.adjustment_saturation = 1.15
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = KEY[0]
	sun.light_energy = 3.1
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 48.0
	sun.look_at_from_position(SUN_WAY, Vector3.ZERO)
	add_child(sun)
	_fill = _side_light("Fill", Color(0.62, 0.66, 1.0), 0.7, Vector3(0.6, 0.6, 1.0))
	# Teal light from behind, so every animal has an edge against the dark.
	_rim = _side_light("Rim", Color(0.40, 0.85, 1.0), 1.5, Vector3(0.55, 0.42, -1.0))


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


func _place(mesh: Mesh, material: Material, at := Vector3.ZERO, size := 1.0, parent: Node = self) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = material
	out.position = at
	out.scale = Vector3.ONE * size
	parent.add_child(out)
	return out


func dress(art: Dictionary, arena: Star) -> void:
	_make_waves()
	_make_dust()
	_make_star(art)
	if art.is_empty():
		return
	_place(art.scenery, _made)
	for i in arena.orrery.planets.size():
		_place(art["planet%d" % i], _made, Vector3.ZERO, 1.0, arena.orrery.planets[i])
		var arm := Node3D.new()
		arena.orrery.add_child(arm)
		_place(art.arm, _made, Vector3.ZERO, 1.0, arm)
		arena.orrery.arms.append(arm)
	var far_things: Array[MeshInstance3D] = [_place(art.islands, _far)]
	for entry: Array in FAR:
		var planet := _place(art[entry[0]], _far, entry[1], entry[2])
		planet.rotation = Vector3(0.3, entry[2], 0.25)
		far_things.append(planet)
		_drifting.append(planet)
		_homes.append(entry[1])
	_moon = _place(art.moon, _paint(1.0), MOON_AT, 12.0)
	var paint: ShaderMaterial = _moon.material_override
	paint.set_shader_parameter(&"far_haze", 0.03)
	paint.set_shader_parameter(&"self_light", 0.2)
	paint.set_shader_parameter(&"haze", Color(1.0, 0.76, 0.5))
	paint.set_shader_parameter(&"rim_power", 0.16)
	_moon.set_instance_shader_parameter(&"dye", Color(0.95, 0.92, 0.95))
	_moon.rotation = Vector3(-0.42, -0.28, 0.1)
	far_things.append(_moon)
	var glow := _place(_card(1.0), _soft(Color(1.0, 0.72, 0.50), 0.22), MOON_AT + Vector3(0, 0, -6), 44.0)
	far_things.append(glow)
	for thing in far_things:
		thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hang_stars(art.hung_star)
	_add_skyline()


func _add_skyline() -> void:
	if not ResourceLoader.exists(SKYLINE):
		return
	var scene := (load(SKYLINE) as PackedScene).instantiate()
	var paint := ShaderMaterial.new()
	paint.shader = load(HERE + "star_skyline.gdshader")
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		# Only the rocking crescent can move outside its model bounds.
		if mesh.name == &"keeper":
			mesh.extra_cull_margin = 2.0
	add_child(scene)


## Felt stars on threads from the dome's rib.
func _hang_stars(mesh: Mesh) -> void:
	var thread := CylinderMesh.new()
	thread.top_radius = 0.012
	thread.bottom_radius = 0.012
	thread.height = 1.0
	thread.radial_segments = 5
	for i in HUNG.size():
		var x: float = HUNG[i][0]
		var long: float = HUNG[i][1]
		var pin := Node3D.new()
		pin.position = Vector3(x, 0.4 + sqrt(10.3 * 10.3 - x * x) * 0.86, -11.9)
		add_child(pin)
		var line := _place(thread, _made, Vector3(0, -long * 0.5, 0), 1.0, pin)
		line.scale = Vector3(1, long, 1)
		var star := _place(mesh, _made, Vector3(0, -long - 0.38, 0), 1.15, pin)
		star.set_instance_shader_parameter(&"dye", DYES[i % 3])
		_hung.append(pin)


func dress_dial(dial: StarDial, art: Dictionary) -> void:
	var tilt := Node3D.new()
	tilt.position = Vector3(0, 0.84, 0)
	tilt.rotation.x = 0.36
	dial.add_child(tilt)
	dial.face = Node3D.new()
	tilt.add_child(dial.face)
	if art.is_empty():
		return
	_place(art.dial_base, _made, Vector3.ZERO, 1.0, dial)
	_place(art.dial_rim, _made, Vector3.ZERO, 1.0, tilt)
	_place(art.dial_face, _made, Vector3.ZERO, 1.0, dial.face)
	# Eleven lamps round the rim go out one by one; the arrow has the twelfth place.
	for i in range(1, 12):
		var a := deg_to_rad(270.0 + 30.0 * i)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.2, 0.15, 0.2)
		paint.emission_enabled = true
		_lamp_paint.append(paint)
		_lamps.append(_place(art.dial_lamp, paint, Vector3(cos(a) * 1.19, 0.11, sin(a) * 1.19), 1.2, tilt))
	_dial_light = OmniLight3D.new()
	_dial_light.position = Vector3(0, 1.9, 0.3)
	_dial_light.omni_range = 5.5
	_dial_light.light_energy = 1.4
	dial.add_child(_dial_light)


# ---- Effects ----------------------------------------------------------------------------

func _card(size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	return quad


func _soft(tint: Color, power: float) -> StandardMaterial3D:
	var paint := RuinsLook._dot(1.0, tint, power).material as StandardMaterial3D
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.billboard_keep_scale = true
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.vertex_color_use_as_albedo = false
	return paint


func _flat_light(kind: int, tint: Color, size: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * size
	var paint := ShaderMaterial.new()
	paint.shader = load(HERE + "star_ring.gdshader")
	paint.set_shader_parameter(&"kind", kind)
	paint.set_shader_parameter(&"tint", tint)
	var out := _place(plane, paint)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _make_waves() -> void:
	for i in 4:
		_waves.append(_flat_light(0, GLOW[2], 8.0))


func _make_dust() -> void:
	_dust = GPUParticles3D.new()
	_dust.name = "Dust"
	_dust.amount = 260
	_dust.lifetime = 5.0
	_dust.preprocess = 5.0
	_dust.visibility_aabb = AABB(Vector3(-16, -8, -14), Vector3(32, 24, 28))
	_dust_move = ParticleProcessMaterial.new()
	_dust_move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_dust_move.emission_box_extents = Vector3(12, 3.6, 11)
	_dust_move.gravity = Vector3(0, DUST_FALL[0], 0)
	_dust_move.initial_velocity_min = 0.05
	_dust_move.initial_velocity_max = 0.3
	_dust_move.spread = 180.0
	_dust_move.scale_min = 0.5
	_dust_move.scale_max = 1.6
	_dust_move.alpha_curve = _fade()
	_dust.process_material = _dust_move
	_dust.position = Vector3(0, 2.4, 0)
	_dust.draw_pass_1 = RuinsLook._dot(0.085, Color(1, 1, 1, 0.9), 1.7)
	add_child(_dust)
	for i in 4:
		_puffs.append(_shower(46, 2.6, Color(1.0, 0.82, 0.5), Vector3(1.8, 0.2, 1.8), 3.6, Vector3(0, 0.6, 0), 0.13))
	_burst = _shower(90, 1.1, Color(1.0, 0.86, 0.5), Vector3.ONE * 0.3, 11.0, Vector3(0, -3, 0), 0.2)
	_rise = _streaks(5.5, 1.5)
	_rain = _streaks(-13.0, 0.55)
	_in = _shower(70, 0.9, Color(1.0, 0.88, 0.62), Vector3.ONE, 0.0, Vector3.ZERO, 0.11)
	_in.one_shot = false
	_in.explosiveness = 0.0
	var move: ParticleProcessMaterial = _in.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	move.emission_sphere_radius = 4.6
	move.radial_accel_min = -13.0
	move.radial_accel_max = -10.0
	move.tangential_accel_min = 4.0
	move.tangential_accel_max = 6.0


func _shower(amount: int, life: float, tint: Color, box: Vector3, speed: float, pull: Vector3, size: float) -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.amount = amount
	out.lifetime = life
	out.one_shot = true
	out.explosiveness = 0.9
	out.emitting = false
	out.visibility_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = box
	move.direction = Vector3.UP
	move.spread = 180.0
	move.initial_velocity_min = speed * 0.3
	move.initial_velocity_max = speed
	move.damping_min = speed * 0.5
	move.damping_max = speed * 0.8
	move.gravity = pull
	move.scale_min = 0.4
	move.scale_max = 1.5
	move.alpha_curve = _fade()
	out.process_material = move
	out.draw_pass_1 = RuinsLook._dot(size, tint, 2.2)
	add_child(out)
	return out


func _streaks(speed: float, life: float) -> GPUParticles3D:
	var out := _shower(240, life, Color.WHITE, Vector3(10, 0.4, 9.5), absf(speed), Vector3(0, speed * 0.4, 0), 0.1)
	out.explosiveness = 0.7
	var move: ParticleProcessMaterial = out.process_material
	move.direction = Vector3(0, signf(speed), 0)
	move.spread = 2.0
	move.initial_velocity_min = absf(speed) * 0.6
	move.damping_min = 0.0
	move.damping_max = 0.0
	(out.draw_pass_1 as QuadMesh).size = Vector2(0.07, 0.9)
	(out.draw_pass_1.surface_get_material(0) as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	return out


func _fade() -> CurveTexture:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.15, 1))
	curve.add_point(Vector2(0.65, 0.8))
	curve.add_point(Vector2(1, 0))
	var out := CurveTexture.new()
	out.curve = curve
	return out


func _make_star(art: Dictionary) -> void:
	_star = Node3D.new()
	_star.name = "Star"
	add_child(_star)
	if art.has("star"):
		var paint := _paint(1.25)
		_place(art.star, paint, Vector3.ZERO, 0.95, _star).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo = _place(_card(1.0), _soft(Color(1.0, 0.72, 0.34), 0.8), Vector3(0, 0, -0.3), 4.2, _star)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star_light = OmniLight3D.new()
	_star_light.light_color = Color(1.0, 0.78, 0.42)
	_star_light.omni_range = 8.0
	_star.add_child(_star_light)
	_whirl = _flat_light(1, Color(1.0, 0.74, 0.32), StarPull.REACH * 2.0 * 0.72)


func let_go(at: Vector3) -> void:
	var puff := _puffs[_puff_at]
	_puff_at = (_puff_at + 1) % _puffs.size()
	puff.position = at
	puff.restart()


func _on_stomped(at: Vector3, power: float) -> void:
	var wave := _waves[_wave_at]
	_wave_age[_wave_at] = 0.0
	_wave_at = (_wave_at + 1) % _waves.size()
	wave.position = at + Vector3.UP * 0.06
	wave.scale = Vector3.ONE * lerpf(0.55, 1.0, power)


func _on_popped(at: Vector3) -> void:
	_pop_age = 0.0
	_burst.position = at
	_burst.restart()


func _on_turning(to: int, _seconds: float) -> void:
	_both(&"glow_next", GLOW[to])


func _on_turned(to: int) -> void:
	_both(&"glow_was", GLOW[(to + 2) % 3])
	_both(&"glow_now", GLOW[to])
	_both(&"soak_was", SOAK[(to + 2) % 3])
	_both(&"soak_now", SOAK[to])
	_wash = 0.0
	_surge(to)
	_dust_move.gravity = Vector3(0, DUST_FALL[to], 0)


## Lighter: light streams up out of the whole floor. Heavier: it rains down.
func _surge(to: int) -> void:
	var up := to != 2
	var shower := _rise if up else _rain
	(shower.draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color = GLOW[to] * Color(2.4, 2.4, 2.4, 0.9)
	shower.position = Vector3(0, 0.2 if up else 7.0, 0)
	shower.restart()


func _both(key: StringName, value: Variant) -> void:
	_made.set_shader_parameter(key, value)


func reset() -> void:
	_wash = 40.0
	_pop_age = 9.0
	_both(&"glow_now", GLOW[0])
	_both(&"glow_was", GLOW[0])
	_both(&"soak_was", 0.0)
	_both(&"soak_now", 0.0)
	_both(&"wash", _wash)
	if _dust_move:
		_dust_move.gravity = Vector3(0, DUST_FALL[0], 0)
	for i in _wave_age.size():
		_wave_age[i] = 9.0


## Run every effect once where nobody can see it, so its shader is ready before the round needs it.
func warm_up() -> void:
	for shower: GPUParticles3D in _puffs + [_burst, _rise, _rain]:
		shower.position = Vector3(0, -20, 0)
		shower.restart()


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var gravity := _arena.gravity
	_wash = minf(40.0, _wash + delta * 13.0)
	_made.set_shader_parameter(&"wash", _wash)
	_made.set_shader_parameter(&"eager", 1.0 - gravity.left / StarGravity.TELL if gravity.warned else 0.0)
	var ease_by := 1.0 - exp(-2.5 * delta)
	sun.light_color = sun.light_color.lerp(KEY[gravity.pull], ease_by)
	environment.ambient_light_color = environment.ambient_light_color.lerp(AMBIENT[gravity.pull], ease_by)
	_tint_sky(CAST[gravity.pull], ease_by)
	_run_dial(t)
	_run_star(t, delta)
	for i in _waves.size():
		_wave_age[i] += delta * 2.2
		_waves[i].visible = _wave_age[i] < 1.0
		if _waves[i].visible:
			var paint: ShaderMaterial = _waves[i].material_override
			paint.set_shader_parameter(&"share", _wave_age[i])
			paint.set_shader_parameter(&"power", 3.4)
	for i in _hung.size():
		_hung[i].rotation = Vector3(sin(t * 0.8 + i * 1.7) * 0.06, sin(t * 0.5 + i) * 0.5, sin(t * 0.7 + i * 2.3) * 0.08)
	for i in _drifting.size():
		_drifting[i].position = _homes[i] + Vector3.UP * sin(t * 0.25 + i * 1.9) * 0.6
		_drifting[i].rotate_y(delta * 0.05)
	if _moon:
		_moon.rotation.z = 0.1 + sin(t * 0.3) * 0.04


## Setting a sky uniform refreshes the reflections. Only send visible changes
## while the gravity wash passes, then leave the radiance map at rest.
func _tint_sky(toward: Color, amount: float) -> void:
	if _cast == toward:
		return
	_cast = _cast.lerp(toward, amount)
	var left := _cast - toward
	if maxf(absf(left.r), maxf(absf(left.g), absf(left.b))) < 0.012:
		_cast = toward
	var shift := _cast - _shown
	if _cast == toward or maxf(absf(shift.r), maxf(absf(shift.g), absf(shift.b))) >= 0.025:
		_shown = _cast
		_sky.set_shader_parameter(&"cast_", _shown)


func _run_dial(t: float) -> void:
	if _lamps.is_empty():
		return
	var gravity := _arena.gravity
	var tint: Color = GLOW[gravity.next()] if gravity.warned else GLOW[gravity.pull]
	var lit := ceili((1.0 - gravity.nearness()) * 11.0)
	var blink := gravity.warned and fmod(t * 5.0, 1.0) < 0.5
	for i in _lamps.size():
		_lamp_paint[i].emission = tint
		_lamp_paint[i].emission_energy_multiplier = 3.2 if (blink if gravity.warned else i < lit) else 0.1
	_dial_light.light_color = tint
	_dial_light.light_energy = 1.6 + (1.6 if blink else 0.0)


func _run_star(t: float, delta: float) -> void:
	var pull := _arena.pull
	_pop_age += delta
	var share := pull.share()
	var paint: ShaderMaterial = _whirl.material_override
	_whirl.position = pull.spot + Vector3.UP * 0.07
	_in.emitting = pull.phase == StarPull.Phase.PULLING and share < 0.85
	_in.position = pull.heart()
	match pull.phase:
		StarPull.Phase.WAITING:
			_star.visible = _pop_age < 0.22
			_whirl.visible = _pop_age < 0.4
			_star.scale = Vector3.ONE * (1.5 + _pop_age * 12.0)
			paint.set_shader_parameter(&"power", maxf(0.0, 2.0 - _pop_age * 5.0))
			return
		StarPull.Phase.COMING:
			# Falls in from high up behind, stopping with a bounce.
			var drop := 1.0 - smoothstep(0.25, 0.92, share)
			_star.position = pull.heart() + Vector3(5.0, 11.0, -7.0) * drop * drop
			_star.scale = Vector3.ONE * (0.6 + 0.5 * share)
			_star_light.light_energy = 2.0 * share
			paint.set_shader_parameter(&"share", share)
			paint.set_shader_parameter(&"power", 1.1 + share)
		StarPull.Phase.PULLING:
			var swell := smoothstep(0.72, 1.0, share)
			_star.position = pull.heart() + Vector3(0, sin(t * 3.0) * 0.12, 0)
			_star.scale = Vector3.ONE * (1.1 + 0.55 * swell + 0.06 * sin(t * (9.0 + 26.0 * swell)))
			_star_light.light_energy = 3.0 + 3.0 * swell
			paint.set_shader_parameter(&"share", 1.0)
			paint.set_shader_parameter(&"power", 1.7 + swell)
	_star.visible = true
	_whirl.visible = true
	_star.rotation = Vector3(-0.35, 0, sin(t * 2.0) * 0.25)


## 2 high, 1 medium, 0 low. Sets the viewport's edge smoothing and mesh detail as well.
func set_quality(level: int) -> void:
	environment.ssao_enabled = level >= 2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	ShadowDetail.sun(level, [2048, 3072, 4096][level])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	_dust.amount_ratio = [0.3, 0.65, 1.0][level]
	if _dial_light:
		_dial_light.visible = level >= 1
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = [4.0, 2.0, 1.0][level]
