class_name EmberLook
extends Node3D
## Everything you see in the forge that is not solid: light, lava, flames, sparks, smoke, the dragon.

const SHADERS := "res://levels/fire/shaders/"
const CLOUD := "res://arena/textures/cloud.png"
const MOON_WAY := Vector3(-0.55, 1.0, 0.42)
const BLUE := Color(0.74, 0.84, 1.0)
const ORANGE := Color(1.0, 0.46, 0.14)

static var _materials := {}

var arena: Ember
var environment: Environment
var sun: DirectionalLight3D
var _rim: DirectionalLight3D
var _lava: MeshInstance3D
var _foundry := preload("res://levels/fire/foundry.gd").new()
var _spills: Array[GPUParticles3D] = []
var _lava_lights: Array[OmniLight3D] = []
var _embers: GPUParticles3D
## Per grate: {glow, flame, bars, sparks, light, puffed}
var _grates: Array[Dictionary] = []
var _levers: Array[Dictionary] = []
var _deck: MeshInstance3D
var _shock: MeshInstance3D
var _shock_age := 1.0
var _flash: OmniLight3D
var _clang: GPUParticles3D
var _tails := {}
var _spare_tails: Array[Node3D] = []
var _plops: Array[Array] = []
var _plop_at := 0
var _dust: Array[GPUParticles3D] = []
var _dust_at := 0
var _puffs: Array[GPUParticles3D] = []
var _puff_at := 0
var _steam: GPUParticles3D
var _lids: Array[Node3D] = []
var _awake := 0.0
var _maw: OmniLight3D
var _maw_flames: Array[MeshInstance3D] = []
var _snore: Array[GPUParticles3D] = []
var _wheels: Array[Node3D] = []
var _level := 2


static func material_for(key: String) -> Material:
	if key == "pot":
		return RuinsLook.material_for("pot")
	return _shared("forge")


static func _shared(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + kind + ".gdshader")
	match kind:
		"forge":
			material.set_shader_parameter(&"stone_map", load("res://arena/textures/stone.png"))
		"lava", "flame":
			material.set_shader_parameter(&"cloud_map", load(CLOUD))
	_materials[kind] = material
	return material


func setup(in_arena: Ember) -> void:
	arena = in_arena
	_add_air()
	_add_lights()
	_add_lava()
	add_child(_foundry)


func _add_air() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.27, 0.37, 0.55)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.50, 0.55, 0.84)
	environment.ambient_light_energy = 0.95
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.10, 0.10, 0.24)
	environment.fog_light_energy = 1.0
	environment.fog_density = 0.85
	environment.fog_depth_begin = 27.0
	environment.fog_depth_end = 75.0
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
	environment.adjustment_contrast = 1.14
	environment.adjustment_saturation = 1.18
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_lights() -> void:
	# Moonlight through the crater, from the camera's left, so faces are always lit.
	sun = DirectionalLight3D.new()
	sun.name = "Moon"
	sun.light_color = BLUE
	sun.light_energy = 4.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 46.0
	sun.look_at_from_position(MOON_WAY, Vector3.ZERO)
	add_child(sun)
	# A cool edge on every head and shoulder, so they stand off the orange.
	_rim = DirectionalLight3D.new()
	_rim.name = "Rim"
	_rim.light_color = Color(0.50, 0.72, 1.0)
	_rim.light_energy = 1.5
	_rim.light_specular = 0.4
	_rim.look_at_from_position(Vector3(0.35, 0.42, -1.0), Vector3.ZERO)
	add_child(_rim)
	for spot: Vector3 in [Vector3(-3.7, 0.5, 5.2), Vector3(3.9, 0.5, 5.0), Vector3(0, 0.6, -5.0), Vector3(-10.6, 0.5, 3.6), Vector3(10.8, 0.5, 3.0)]:
		_lava_lights.append(_lamp(self, spot, 2.6, 6.0))


func _lamp(parent: Node3D, at: Vector3, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = ORANGE
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	parent.add_child(light)
	return light


func _add_lava() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(82, 84)
	_lava = MeshInstance3D.new()
	_lava.name = "Lava"
	_lava.mesh = plane
	_lava.material_override = _shared("lava")
	_lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lava.position.z = -1.0
	_lava.sorting_offset = -40.0
	_lava.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lava)


func dress(art: Dictionary) -> void:
	for key: String in ["scenery", "cavern", "dragon", "pipes"]:
		if art.has(key):
			var mesh := EmberBuilder.piece(art, key, null)
			if key == "cavern":
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mesh)
	for grate in arena.grates.all:
		_grates.append(_add_grate(grate, art))
	for lever in arena.levers:
		_levers.append(_add_lever(lever, art))
	_deck = _floor_light(arena.stones[&"core"], Vector3(0, 0.025, arena.hammer.middle.z - arena.stones[&"core"].position.z), 3.6)
	_shock = _floor_light(self, arena.hammer.middle + Vector3.UP * 0.06, 11.0)
	_shock.material_override = _shared("shock")
	_shock.visible = false
	_flash = _lamp(self, arena.hammer.middle + Vector3.UP * 2.0, 0.0, 9.0)
	_clang = _sparks(70, 0.9, true, 7.5, 0.10)
	_clang.position = Vector3(arena.hammer.middle.x, arena.hammer.top + 0.05, arena.hammer.middle.z)
	_steam = _smoke(18, 1.3, Color(0.24, 0.27, 0.36), 0.8)
	_steam.emitting = false
	arena.hammer.body.add_child(_steam)
	_steam.position = Vector3(0, 1.5, 0.2)
	for i in 4:
		_plops.append([_blobs(), _ring_mesh()])
		_dust.append(_smoke(26, 1.6, Color(0.13, 0.13, 0.19), 1.0, true))
		_puffs.append(_smoke(16, 0.8, Color(0.085, 0.08, 0.11), 0.7, true))
	for i in 8:
		_spare_tails.append(_add_tail())
	_add_embers()
	_add_spills()
	_wake_the_dragon(art)
	if art.has("gear"):
		for spot: Array in [[Vector3(-11.4, 2.9, -11.2), 1.5], [Vector3(-13.6, 4.9, -11.3), 1.0], [Vector3(11.8, 3.2, -11.2), 1.6]]:
			var wheel := EmberBuilder.piece(art, "gear", null)
			wheel.position = spot[0]
			wheel.scale = Vector3.ONE * float(spot[1])
			wheel.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(wheel)
			_wheels.append(wheel)


func _floor_light(parent: Node3D, at: Vector3, size: float) -> MeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * size
	var out := MeshInstance3D.new()
	out.mesh = quad
	out.material_override = _shared("grate_glow")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = at
	out.sorting_offset = 2.0
	parent.add_child(out)
	return out


func _add_grate(grate: EmberGrates.Grate, art: Dictionary) -> Dictionary:
	var stone: Node3D = arena.stones[grate.chunk]
	var holder := Node3D.new()
	holder.position = grate.at - stone.position
	stone.get_child(-1).add_child(holder)
	var spare := CylinderMesh.new()
	spare.top_radius = 0.95
	spare.bottom_radius = 0.95
	spare.height = 0.04
	var bars := EmberBuilder.piece(art, "grate", spare)
	holder.add_child(bars)
	var glow := _floor_light(holder, Vector3(0, 0.075, 0), 2.9)
	var flame := MeshInstance3D.new()
	var column := CylinderMesh.new()
	column.top_radius = 1.0
	column.bottom_radius = 1.0
	column.height = 1.0
	column.radial_segments = 28
	column.rings = 14
	column.cap_top = false
	column.cap_bottom = false
	# Its foot on the ground, so growing means rising.
	flame.mesh = _raised(column)
	flame.material_override = _shared("flame")
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.scale = Vector3(0.92, EmberGrates.TALL, 0.92)
	flame.set_instance_shader_parameter(&"seed", grate.at.x * 3.7)
	flame.visible = false
	flame.extra_cull_margin = 1.0
	holder.add_child(flame)
	var inner := flame.duplicate() as MeshInstance3D
	inner.scale = Vector3(0.52, EmberGrates.TALL * 0.72, 0.52)
	inner.set_instance_shader_parameter(&"seed", grate.at.x * 1.3 + 5.0)
	holder.add_child(inner)
	var sparks := _sparks(26, 0.9, false, 3.2, 0.07)
	holder.add_child(sparks)
	var light := _lamp(holder, Vector3(0, 1.0, 0), 0.0, 5.0)
	light.visible = false
	return {grate = grate, bars = bars, glow = glow, flame = flame, inner = inner, sparks = sparks, light = light, grow = 0.0}


static func _raised(column: CylinderMesh) -> ArrayMesh:
	var arrays := column.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i].y += 0.5
	arrays[Mesh.ARRAY_VERTEX] = points
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func _add_lever(lever: EmberLever, art: Dictionary) -> Dictionary:
	var spare := BoxMesh.new()
	spare.size = Vector3(0.9, 0.6, 0.6)
	var base := EmberBuilder.piece(art, "bellows_base", spare)
	lever.add_child(base)
	var bag := EmberBuilder.piece(art, "bellows_bag", spare)
	bag.position.y = 0.28
	lever.add_child(bag)
	var stick := CylinderMesh.new()
	stick.height = 1.5
	stick.top_radius = 0.07
	stick.bottom_radius = 0.07
	var arm := EmberBuilder.piece(art, "bellows_arm", stick)
	arm.position.y = 0.55
	lever.add_child(arm)
	var ring := _floor_light(lever, Vector3(0, 0.05, 0), 2.6)
	return {lever = lever, bag = bag, arm = arm, ring = ring}


func _wake_the_dragon(art: Dictionary) -> void:
	_maw = _lamp(self, Vector3(0, 3.6, -6.6), 8.0, 13.0)
	# A soft light of its own, or the face is lost against the dark.
	var face := _lamp(self, Vector3(-3.5, 8.5, -4.5), 5.0, 11.0)
	face.light_color = Color(1.0, 0.80, 0.62)
	for x: float in [-1.05, 0.0, 1.05]:
		var flame := MeshInstance3D.new()
		flame.mesh = _raised(_small_column())
		flame.material_override = _shared("flame")
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = Vector3(x, -0.1, -7.75)
		flame.scale = Vector3(0.72, 2.6 if x == 0.0 else 1.9, 0.25)
		flame.set_instance_shader_parameter(&"seed", x * 5.0 + 2.0)
		flame.extra_cull_margin = 1.0
		add_child(flame)
		_maw_flames.append(flame)
	if not art.has("dragon_lid"):
		return
	for side: float in [-1.0, 1.0]:
		var lid := EmberBuilder.piece(art, "dragon_lid", null)
		lid.position = Vector3(side * 2.27, 5.53, -9.67)
		lid.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(lid)
		_lids.append(lid)
		var smoke := _smoke(9, 2.6, Color(0.26, 0.27, 0.38), 0.62)
		smoke.position = Vector3(side * 0.87, 4.6, -7.9)
		smoke.emitting = true
		add_child(smoke)
		_snore.append(smoke)


# ---- Particles --------------------------------------------------------------------------

static func _ramp(colours: Array) -> GradientTexture1D:
	return RuinsLook._ramp(colours)


static func _swell(points: Array) -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = 2.0
	for p: Vector2 in points:
		curve.add_point(p)
	var out := CurveTexture.new()
	out.curve = curve
	return out


func _sparks(amount: int, life: float, burst: bool, speed: float, size: float) -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.amount = amount
	out.lifetime = life
	out.one_shot = burst
	out.explosiveness = 0.95 if burst else 0.0
	out.emitting = false
	out.visibility_aabb = AABB(Vector3(-5, -2, -5), Vector3(10, 9, 10))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.75
	move.direction = Vector3.UP
	move.spread = 75.0 if burst else 16.0
	move.initial_velocity_min = speed * 0.4
	move.initial_velocity_max = speed
	move.gravity = Vector3(0, -11.0, 0) if burst else Vector3(0, 0.6, 0)
	move.damping_max = 1.0
	move.scale_min = 0.5
	move.scale_max = 1.5
	move.scale_curve = _swell([Vector2(0, 1), Vector2(0.6, 0.8), Vector2(1, 0)])
	move.color_ramp = _ramp([Color(1, 0.95, 0.7), Color(1, 0.6, 0.15), Color(0.9, 0.12, 0.03)])
	move.turbulence_enabled = not burst
	move.turbulence_noise_strength = 1.2
	out.process_material = move
	out.draw_pass_1 = RuinsLook._dot(size * 2.0, Color(1, 0.86, 0.6, 1), 1.35)
	if burst:
		add_child(out)
	return out


func _smoke(amount: int, life: float, tint: Color, size: float, burst := false) -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.amount = amount
	out.lifetime = life
	out.one_shot = burst
	out.explosiveness = 0.85 if burst else 0.0
	out.emitting = false
	out.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 10, 12))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.5 * size if burst else 0.12
	move.direction = Vector3.UP
	move.spread = 85.0 if burst else 22.0
	move.initial_velocity_min = 0.5
	move.initial_velocity_max = 2.6 if burst else 1.3
	move.gravity = Vector3(0, 0.9, 0)
	move.damping_min = 0.8
	move.damping_max = 2.0
	move.scale_min = 0.6
	move.scale_max = 1.2
	move.scale_curve = _swell([Vector2(0, 0.3), Vector2(0.25, 1.1), Vector2(0.6, 0.85), Vector2(1, 0)])
	move.color = tint
	out.process_material = move
	out.draw_pass_1 = _puffball(size)
	if burst:
		add_child(out)
	return out


## Solid lit balls that swell and shrink away: cartoon soot, not a grey smear.
static func _puffball(size: float) -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = size * 0.32
	ball.height = size * 0.64
	ball.radial_segments = 12
	ball.rings = 7
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	paint.rim_enabled = true
	paint.rim = 0.6
	# A follow camera can swing right through the dragon's breath.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	paint.distance_fade_min_distance = 4.0
	paint.distance_fade_max_distance = 7.5
	ball.material = paint
	return ball


func _blobs() -> GPUParticles3D:
	var out := _sparks(26, 1.0, true, 6.4, 0.1)
	var move := out.process_material as ParticleProcessMaterial
	move.spread = 38.0
	move.emission_sphere_radius = 0.35
	move.gravity = Vector3(0, -13, 0)
	var ball := SphereMesh.new()
	ball.radius = 0.15
	ball.height = 0.30
	ball.radial_segments = 10
	ball.rings = 6
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(1.25, 0.9, 0.7)
	ball.material = paint
	out.draw_pass_1 = ball
	return out


func _ring_mesh() -> MeshInstance3D:
	var ring := _floor_light(self, Vector3.ZERO, 5.0)
	ring.material_override = _shared("shock")
	ring.visible = false
	ring.set_meta(&"age", 1.0)
	return ring


func _add_tail() -> Node3D:
	var holder := Node3D.new()
	holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	holder.visible = false
	add_child(holder)
	var smoke := _smoke(22, 0.95, Color(0.075, 0.07, 0.10), 0.55)
	smoke.name = "Smoke"
	holder.add_child(smoke)
	var sparks := _sparks(14, 0.5, false, 1.8, 0.06)
	(sparks.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.12
	sparks.name = "Sparks"
	holder.add_child(sparks)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = _raised(_small_column())
	flame.material_override = _shared("flame")
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.scale = Vector3(0.30, 0.95, 0.30)
	flame.extra_cull_margin = 1.0
	holder.add_child(flame)
	_lamp(holder, Vector3(0, 0.3, 0), 2.4, 3.0)
	return holder


static func _small_column() -> CylinderMesh:
	var column := CylinderMesh.new()
	column.top_radius = 1.0
	column.bottom_radius = 1.0
	column.height = 1.0
	column.radial_segments = 14
	column.rings = 8
	column.cap_top = false
	column.cap_bottom = false
	return column


func _add_spills() -> void:
	# Parent the splashes to the moving surface so the falls still meet
	# the lava during the sudden-death rise.
	for x: float in [-19.86, 19.42]:
		var drops := _blobs()
		drops.reparent(_lava, false)
		drops.position = Vector3(x, 0.0, 12.14 - _lava.position.z)
		drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.one_shot = false
		drops.explosiveness = 0.0
		drops.preprocess = 1.0
		var move := drops.process_material as ParticleProcessMaterial
		move.emission_sphere_radius = 0.82
		move.spread = 57
		move.initial_velocity_max = 5.2
		drops.emitting = true
		_spills.append(drops)


func _add_embers() -> void:
	_embers = GPUParticles3D.new()
	_embers.name = "Embers"
	_embers.amount = 130
	_embers.lifetime = 6.0
	_embers.preprocess = 6.0
	_embers.visibility_aabb = AABB(Vector3(-16, -4, -14), Vector3(32, 16, 28))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(14, 0.3, 10)
	move.direction = Vector3.UP
	move.spread = 25.0
	move.initial_velocity_min = 0.4
	move.initial_velocity_max = 1.4
	move.gravity = Vector3(0, 0.12, 0)
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.9
	move.turbulence_noise_scale = 3.0
	move.scale_min = 0.4
	move.scale_max = 1.3
	move.color_ramp = _ramp([Color(1, 0.8, 0.35, 0), Color(1, 0.55, 0.16, 1), Color(1, 0.2, 0.05, 0)])
	_embers.process_material = move
	_embers.draw_pass_1 = RuinsLook._dot(0.075, Color(1, 1, 1, 1), 2.0)
	_embers.position = Vector3(0, -1.0, -1)
	add_child(_embers)


# ---- What happens -----------------------------------------------------------------------

## Run every effect once out of sight, so its shader is ready before the round needs it.
func warm_up() -> void:
	for burst: GPUParticles3D in _dust + _puffs:
		burst.position = Vector3(0, -40, 0)
		burst.restart()
	for pair in _plops:
		pair[0].position = Vector3(0, -40, 0)
		pair[0].restart()


func reset() -> void:
	for tail: Node3D in _tails.values():
		_stow(tail)
	_tails.clear()
	_awake = 0.0


func set_lava(height: float) -> void:
	if is_equal_approx(_lava.position.y, height):
		return
	_lava.position.y = height
	_foundry.paint.set_shader_parameter(&"lava", height)
	_shared("forge").set_shader_parameter(&"lava", height)
	for light in _lava_lights:
		light.position.y = height + 0.8


func light_tail(fighter: Fighter) -> void:
	if _tails.has(fighter) or _spare_tails.is_empty():
		return
	var tail: Node3D = _spare_tails.pop_back()
	_tails[fighter] = tail
	tail.visible = true
	(tail.get_node(^"Smoke") as GPUParticles3D).emitting = true
	(tail.get_node(^"Sparks") as GPUParticles3D).emitting = true
	puff(fighter.center() + Vector3.DOWN * 0.3, 0.8)


func put_out(fighter: Fighter) -> void:
	if not _tails.has(fighter):
		return
	_stow(_tails[fighter])
	_tails.erase(fighter)


func _stow(tail: Node3D) -> void:
	tail.visible = false
	(tail.get_node(^"Smoke") as GPUParticles3D).emitting = false
	(tail.get_node(^"Sparks") as GPUParticles3D).emitting = false
	if not _spare_tails.has(tail):
		_spare_tails.append(tail)


func puff(at: Vector3, size: float) -> void:
	if _puffs.is_empty():
		return
	var burst := _puffs[_puff_at]
	_puff_at = (_puff_at + 1) % _puffs.size()
	burst.position = at
	burst.scale = Vector3.ONE * size
	burst.restart()


func plop(at: Vector3, size: float) -> void:
	if _plops.is_empty():
		return
	var pair := _plops[_plop_at]
	_plop_at = (_plop_at + 1) % _plops.size()
	pair[0].position = Vector3(at.x, arena.lava + 0.1, at.z)
	pair[0].scale = Vector3.ONE * size
	pair[0].restart()
	pair[1].position = Vector3(at.x, arena.lava + 0.05, at.z)
	pair[1].scale = Vector3.ONE * size
	pair[1].set_meta(&"age", 0.0)
	pair[1].visible = true


func crumble(at: Vector3) -> void:
	if _dust.is_empty():
		return
	for i in 2:
		var burst := _dust[_dust_at]
		_dust_at = (_dust_at + 1) % _dust.size()
		burst.position = at + Vector3(i * 1.6 - 0.8, 0.1, 0)
		burst.scale = Vector3.ONE * 1.5
		burst.restart()


func clang(_at: Vector3) -> void:
	_shock_age = 0.0
	_shock.visible = true
	_flash.light_energy = 7.0
	_clang.restart()
	_awake = 1.0


func _process(delta: float) -> void:
	if arena == null or arena.hammer == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	for entry in _grates:
		_show_grate(entry, delta)
	for entry in _levers:
		_show_lever(entry, t)
	_show_hammer(delta)
	for pair in _plops:
		var ring: MeshInstance3D = pair[1]
		if ring.visible:
			var age: float = ring.get_meta(&"age") + delta * 1.5
			ring.set_meta(&"age", age)
			ring.set_instance_shader_parameter(&"age", minf(age, 1.0))
			ring.visible = age < 1.0
	for fighter: Variant in _tails:
		if is_instance_valid(fighter):
			_follow_tail(fighter, _tails[fighter])
	for i in _wheels.size():
		_wheels[i].rotation.z = t * (0.35 if i % 2 else -0.24)
	_maw.light_energy = 8.0 + sin(t * 7.0) * 0.35 + sin(t * 11.3) * 0.25
	# Dozing. Every blow of the hammer makes it peek, and late in the round it cannot sleep at all.
	var late := smoothstep(35.0, 70.0, arena.map.clock)
	_awake = maxf(_awake - delta * 0.45, late * (0.55 + 0.12 * sin(t * 0.9)))
	var peek := clampf(0.10 + 0.05 * sin(t * 0.8) + smoothstep(0.0, 0.7, _awake), 0.0, 1.0)
	for lid in _lids:
		lid.rotation.x = -peek * 1.15


func _show_grate(entry: Dictionary, delta: float) -> void:
	var grate: EmberGrates.Grate = entry.grate
	var roaring := grate.state == EmberGrates.State.ROAR
	var warmth := grate.warmth()
	# It dims slowly after a roar instead of switching off.
	var shown: float = entry.get("shown", 0.0)
	shown = warmth if warmth > shown else move_toward(shown, warmth, delta * 1.4)
	if shown > 0.0 or entry.get("shown", 1.0) > 0.0:
		entry.bars.set_instance_shader_parameter(&"heat", 0.10 + shown * 1.5)
		entry.glow.set_instance_shader_parameter(&"heat", shown)
		entry.glow.set_instance_shader_parameter(&"ring", warmth if grate.state == EmberGrates.State.TELL else 0.0)
		entry.glow.visible = shown > 0.01
	entry.shown = shown
	var grow: float = entry.grow
	grow = move_toward(grow, 1.0 if roaring and grate.time < EmberGrates.ROAR - 0.2 else 0.0, delta * (7.0 if roaring else 4.5))
	entry.grow = grow
	for flame: MeshInstance3D in [entry.flame, entry.inner]:
		flame.visible = grow > 0.01
		if flame.visible:
			flame.set_instance_shader_parameter(&"grow", grow)
	var light: OmniLight3D = entry.light
	light.visible = _level > 0 and shown > 0.05
	light.light_energy = shown * 0.9 + grow * 3.6
	entry.sparks.emitting = grate.state != EmberGrates.State.REST


func _show_lever(entry: Dictionary, t: float) -> void:
	var lever: EmberLever = entry.lever
	var press := smoothstep(0.0, 0.35, lever.squeeze)
	entry.bag.scale.y = 1.0 - 0.62 * press + 0.03 * sin(t * 1.8)
	entry.arm.rotation.z = lerpf(-0.42, 0.62, press) + (0.03 * sin(t * 2.2) if lever.is_ready() else 0.0)
	entry.ring.set_instance_shader_parameter(&"heat", 0.42 + 0.10 * sin(t * 3.0) if lever.is_ready() else 0.0)


func _show_hammer(delta: float) -> void:
	var hammer := arena.hammer
	_deck.set_instance_shader_parameter(&"heat", hammer.warmth())
	_deck.set_instance_shader_parameter(&"ring", hammer.warmth())
	_deck.visible = hammer.warmth() > 0.01
	_steam.emitting = hammer.due < EmberHammer.TELL or hammer.since < 1.6
	_flash.light_energy = maxf(0.0, _flash.light_energy - delta * 22.0)
	_flash.visible = _flash.light_energy > 0.01
	if _shock.visible:
		_shock_age += delta * 1.9
		_shock.set_instance_shader_parameter(&"age", minf(_shock_age, 1.0))
		_shock.visible = _shock_age < 1.0


func _follow_tail(fighter: Fighter, tail: Node3D) -> void:
	var hips := fighter.body.bodies[Ragdoll.HIPS].global_transform
	var chest := fighter.body.bodies[Ragdoll.CHEST].global_transform
	var spine := (chest.origin - hips.origin).normalized()
	var back := -fighter.forward() if not fighter.is_limp() else -fighter.body.chest_forward()
	tail.global_position = hips.origin + back * 0.34 - spine * 0.02


## 2 high, 1 medium, 0 low. Sets the viewport's edge smoothing as well.
func set_quality(level: int) -> void:
	_level = level
	environment.ssao_enabled = level >= 2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	ShadowDetail.sun(level, [2048, 3072, 4096][level])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.0, 1, 25, 45)
	if _embers:
		_embers.amount_ratio = [0.25, 0.6, 1.0][level]
	for drops in _spills:
		drops.emitting = level >= 1
	for light in _lava_lights:
		light.visible = level >= 1
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = [4.0, 2.0, 1.0][level]
