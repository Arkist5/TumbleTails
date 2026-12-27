extends SceneTree
## Photographs every toy model in a row, next to an animal for size.
## godot --path godot --resolution 1920x1080 -s art/toys/sheet.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots/toys")
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("7fa38f")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("cfe0ff")
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.add_child(env)
	var art: GDScript = load("res://toys/toy_art.gd")
	var x := -5.6
	var fresh := OS.get_cmdline_user_args().has("new")
	for group: Array in [["magnet_body", "magnet_tips"], ["magnet_wave"], ["rocket", "rocket_flame"], ["skate", "skate_wheels"], ["freezer", "freezer_glow"], ["ice"], ["ice_bit_0"], ["bowl"]] if fresh else [["mallet_grip", "mallet_head"], ["glove_box", "glove_fist", "glove_coil"], ["wand"], ["umbrella_pole", "umbrella_top"], ["chicken"], ["pie_tin", "pie_cream"], ["cushion"], ["splat"], ["chute"]]:
		var holder := Node3D.new()
		holder.position = Vector3(x, 0.0, 0.0)
		holder.rotation.y = 0.6
		world.add_child(holder)
		for name: String in group:
			var part: Node3D = art.call(&"part", StringName(name))
			match name:
				"mallet_head": part.position.y = 0.74
				"glove_fist": part.position = Vector3(0, 0.27, 0.78)
				"glove_coil":
					part.position = Vector3(0, 0.27, 0.3)
					part.scale.z = 0.35
				"umbrella_top": part.position.y = 0.98
				"splat": part.scale = Vector3.ONE * 0.45
				"chute": part.position = Vector3(0, -1.0, 0)
				"rocket", "rocket_flame":
					holder.rotation.y = 1.1
					part.position = Vector3(0, 0.3, -0.62 if name == "rocket_flame" else 0.0)
				"skate", "skate_wheels":
					part.scale = Vector3.ONE * 2.0
					part.position.y = 0.05
				"bowl": part.position.y = 0.36
			holder.add_child(part)
		x += 1.35
	var film: Node3D = art.call(&"soap_film", 0.27)
	film.position = Vector3(-5.6 + 2.7, 0.83, 0)
	film.rotation.y = 0.6
	film.visible = not fresh
	world.add_child(film)
	var ball: Node3D = art.call(&"soap_ball", 0.8)
	ball.position = Vector3(-3.4, 2.4, -1)
	ball.visible = not fresh
	world.add_child(ball)
	var camera := Camera3D.new()
	camera.fov = 34
	camera.position = Vector3(-0.4, 3.0, 12.4)
	world.add_child(camera)
	camera.look_at(Vector3(-0.2, 0.7, 0))
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/toys/sheet_new.png" if fresh else "res://shots/toys/sheet.png")
	quit()
