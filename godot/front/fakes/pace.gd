extends SceneTree
## How long a frame takes with eight animals fighting. No fixed fps, no vsync:
## godot --path godot --resolution 1920x1080 -s front/fakes/pace.gd -- [level=wind] [fight: skip the menu] [dressed: three pieces on everybody]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "pace")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for scene in ["fight"] if OS.get_cmdline_user_args().has("fight") else ["menu", "fight"]:
		if scene == "fight":
			var level := "ruins"
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("level="):
					level = arg.trim_prefix("level=")
			var at: int = load("res://front/match/match_setup.gd").level_named(StringName(level))
			var options := {wins = 9, arena = at}
			if OS.get_cmdline_user_args().has("dressed"):
				var wardrobe: GDScript = load("res://animals/wardrobe.gd")
				var outfits: Array[Dictionary] = []
				for seat in 8:
					var outfit := {}
					for slot: StringName in wardrobe.SLOTS:
						var choice: Array = wardrobe.of_slot(slot)
						outfit[slot] = choice[seat % choice.size()]
					outfits.append(outfit)
				load("res://front/app/settings.gd").wardrobe.worn = outfits.slice(0, 2)
				options.bot_outfits = outfits.slice(2)
			await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], options, true)
		var frames: Array[float] = []
		var gpu := 0.0
		var script := 0.0
		var physics := 0.0
		var until := Time.get_ticks_msec() + 14000
		var last := Time.get_ticks_usec()
		while Time.get_ticks_msec() < until:
			await process_frame
			var now := Time.get_ticks_usec()
			frames.append((now - last) / 1000.0)
			last = now
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			script += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var count := frames.size()
		frames.sort()
		print("%s: middle %.1f ms, slowest in a hundred %.1f ms, worst %.1f ms, gpu %.1f, process %.1f, physics %.1f, draws %d" % [scene, frames[count / 2], frames[int(count * 0.99)], frames[-1], gpu / count, script / count, physics / count, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
