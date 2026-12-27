class_name Studio
extends Node3D
## A small photo studio: soft floor, warm key, cool fill. Used by the line-up and by shoot.gd.

func _init() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("8fb4d9")
	sky.sky_horizon_color = Color("f3dcc4")
	sky.ground_horizon_color = Color("e0c2a4")
	sky.ground_bottom_color = Color("8c7466")
	var env := Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a9bdc9")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.35
	env.ssao_enabled = true
	env.ssao_radius = 0.35
	env.ssao_intensity = 1.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.05
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_light(Vector3(-42, 34, 0), Color("ffe6c4"), 1.7, true)
	_light(Vector3(-18, -140, 0), Color("a8cdf5"), 0.75, false)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("93a7b4")
	paint.roughness = 1.0
	floor_mesh.material_override = paint
	add_child(floor_mesh)


func _light(turn: Vector3, color: Color, energy: float, shadow: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = turn
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = shadow
	sun.directional_shadow_max_distance = 20.0
	add_child(sun)
