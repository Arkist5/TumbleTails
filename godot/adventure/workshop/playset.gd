class_name Playset
extends Arena
## Common scale, shadow falloff and physics conventions. Each stop chooses
## its sky and light, and builds its own deck, collision and routing.

var solid := StaticBody3D.new()
var environment: Environment
var sun: DirectionalLight3D
var rim: DirectionalLight3D
var art := Trinkets.new()
var parent_match: Match


func _ready() -> void:
	parent_match = get_parent() as Match
	solid.name = "Floor"
	solid.collision_layer = Layers.WORLD
	solid.collision_mask = 0
	add_child(solid)
	build()


func build() -> void:
	pass


func light(zenith: Color, horizon: Color, key: Color, bounce: Color, ambient: Color,
		from := Vector3(-0.58, 0.95, 0.52), energy := 2.28, ambient_power := 0.49, bounce_power := 0.63) -> void:
	var sky := Sky.new()
	var dome := ProceduralSkyMaterial.new()
	dome.sky_top_color = zenith
	dome.sky_horizon_color = horizon
	dome.ground_horizon_color = horizon
	dome.ground_bottom_color = ambient.darkened(0.46)
	dome.sky_curve = 0.37
	dome.sun_angle_max = 2.5
	dome.sun_curve = 0.046
	sky.sky_material = dome
	environment = Environment.new()
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = ambient_power
	environment.ambient_light_sky_contribution = 0.24
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 6
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = horizon
	environment.fog_light_energy = 0.96
	environment.fog_density = 0.68
	environment.fog_depth_begin = 38.0
	environment.fog_depth_end = 121.0
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.81
	environment.ssao_intensity = 1.39
	environment.ssao_light_affect = 0.15
	environment.glow_enabled = true
	environment.glow_intensity = 0.46
	environment.glow_bloom = 0.024
	environment.glow_hdr_threshold = 1.3
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 1.20
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.name = "Key"
	sun.light_color = key
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.shadow_blur = 1.1
	sun.shadow_bias = 0.038
	sun.shadow_normal_bias = 1.1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.48
	sun.directional_shadow_max_distance = 57.0
	sun.look_at_from_position(from, Vector3.ZERO)
	add_child(sun)
	rim = DirectionalLight3D.new()
	rim.name = "Edge"
	rim.light_color = bounce
	rim.light_energy = bounce_power
	rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	rim.look_at_from_position(Vector3(-from.x, 0.34, -from.z), Vector3.ZERO)
	add_child(rim)


static func block(parent: CollisionObject3D, centre: Vector3, size: Vector3, angle := Vector3.ZERO) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = centre
	collider.rotation = angle
	parent.add_child(collider)
	return collider


static func drum(parent: CollisionObject3D, centre: Vector3, radius: float, height: float, angle := Vector3.ZERO) -> CollisionShape3D:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = centre
	collider.rotation = angle
	parent.add_child(collider)
	return collider


static func stand(at: Vector3, toward: Vector3) -> Transform3D:
	var way := toward - at
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at)


static func root(parent: Node3D, at: Vector3, label: String) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.name = label
	parent.add_child(node)
	return node


func crew_size() -> int:
	return parent_match.setup.people.size() if parent_match and parent_match.setup else 2
