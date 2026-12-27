extends SceneTree
## Looks at Grumblegear alone, one picture for each face, for judging the model.
## godot --path godot --resolution 1600x900 -s art/boss/film_boss.gd -- [table]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/boss_model"))
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.13, 0.22)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.9)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 3.0
	sun.light_color = Color(1.0, 0.9, 0.75)
	sun.shadow_enabled = true
	root.add_child(sun)
	sun.look_at_from_position(Vector3(-4, 7, 7), Vector3.ZERO)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(40, 40)
	root.add_child(ground)
	root.msaa_3d = Viewport.MSAA_4X
	var rig: Node3D = load("res://modes/boss/boss_rig.gd").new()
	root.add_child(rig)
	rig.set_quality(2)
	var eye := Camera3D.new()
	eye.fov = 32
	root.add_child(eye)
	eye.look_at_from_position(Vector3(3.5, 5.5, 14), Vector3(0, 2.9, 0))
	var shot := 0
	for mood: StringName in [&"calm", &"cross", &"laugh", &"dizzy", &"back", &"slam"]:
		if mood == &"back":
			rig.yaw.goal = PI - 0.5
		elif mood == &"slam":
			rig.yaw.goal = 0.0
			rig.mood = &"furious"
			rig.hand(0, Vector3(2.4, 1.0, 5.2), Vector3.DOWN, Vector3.BACK)
			rig.glow("glove_0", 1.0)
			rig.glow("nose", 1.0)
			rig.long_neck = 1.0
		else:
			rig.mood = mood
		rig.look_at_point = Vector3(2, 1, 7)
		for tick in 110:
			rig.advance(1.0 / 120.0)
			if tick % 6 == 0:
				await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://shots/boss_model/%d_%s.jpg" % [shot, mood], 0.9)
		shot += 1
	quit()
