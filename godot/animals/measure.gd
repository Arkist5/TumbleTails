extends SceneTree
## GPU cost of eight animals together: the same view with and without them, at a fight's usual
## camera distance and then close up. Trust a run only if "without" holds steady from line to line.
## godot --path godot --resolution 1920x1080 --disable-vsync -s animals/measure.gd

func _initialize() -> void:
	_measure()


func _measure() -> void:
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	root.add_child(Studio.new())
	var camera := Camera3D.new()
	camera.fov = 40.0
	root.add_child(camera)
	var skins: Array[AnimalSkin] = []
	for i in 8:
		var skin := AnimalSkin.make(i + 2)
		root.add_child(skin)
		Poses.strike(skin.skeleton, Poses.ALL.idle)
		skin.set_mood([&"calm", &"happy", &"dizzy", &"focused"][i % 4])
		skins.append(skin)
	await process_frame
	await process_frame
	print("window ", root.get_texture().get_size())
	for far: float in [12.0, 7.0, 4.2]:
		var gap := 1.35 if far > 8.0 else (1.15 if far > 5.0 else 0.85)
		for i in 8:
			skins[i].position = Vector3((i % 4 - 1.5) * gap, 0, (i / 4 - 0.5) * -1.6)
		camera.position = Vector3(0, far * 0.36, far)
		camera.look_at(Vector3(0, 0.8, 0))
		for level: String in ["HIGH", "MEDIUM", "LOW", "BALD"]:
			AnimalSkin.bald = level == "BALD"
			AnimalSkin.quality = AnimalSkin.Quality.get(level, AnimalSkin.Quality.HIGH)
			# The fur glides to its new depth.
			await create_timer(0.3).timeout
			while skins.any(func(s: AnimalSkin) -> bool: return absf(s._shells - s._shells_wanted) > 0.05):
				await process_frame
			var costs := {true: INF, false: INF}
			# Take turns, and keep the calmest turn of each: other programs on the GPU only ever add time.
			for turn in 5:
				for shown: bool in [true, false]:
					for skin in skins:
						skin.visible = shown
					for i in (45 if turn == 0 else 12):
						await process_frame
					var times: Array[float] = []
					for i in 40:
						await process_frame
						times.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
					times.sort()
					costs[shown] = minf(costs[shown], times[20])
			print("camera %4.1f m  fur %-6s  with %.2f ms  without %.2f ms  animals %.2f ms  shells %.1f" % [far, level,
				costs[true], costs[false], costs[true] - costs[false], skins[0]._shells])
	quit()
