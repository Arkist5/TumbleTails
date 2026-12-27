extends SceneTree
## Frame times with everybody there, no vsync, and what each part of the picture costs the graphics card.
## Look at gpu, not at the wall clock, when others use the machine.
## godot --path godot --resolution 1920x1080 -s art/boss/pace_boss.gd -- [each=1] [phase=3]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var each := "each=1" in OS.get_cmdline_user_args()
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "boss_pace")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await kit.fight([0, 1], [3, 4, 5, 9], {mode = &"boss"}, true)
	var game: Node = kit.main.game
	var boss: Node = game.mode.boss
	boss.phase = 3
	game.mode.hearts = 99
	if not each:
		await _measure("as it is", 14.0)
	else:
		var look: Node = game.arena.look
		var air: Environment = look.environment
		var fluff := func(level: int) -> void: boss.rig.set_quality(level)
		var parts := {
			"four shells": [fluff.bind(1), fluff.bind(2)],
			"no fluff": [fluff.bind(-3), fluff.bind(2)],
			"no ssao": [func() -> void: air.ssao_enabled = false, func() -> void: air.ssao_enabled = true],
			"no glow": [func() -> void: air.glow_enabled = false, func() -> void: air.glow_enabled = true],
			"no lamp shadow": [func() -> void: look._lamp.shadow_enabled = false, func() -> void: look._lamp.shadow_enabled = true],
			"no attic": [func() -> void: _far(look, false), func() -> void: _far(look, true)],
			"no boss": [func() -> void: boss.rig.visible = false, func() -> void: boss.rig.visible = true],
			"no animals": [func() -> void: _animals(game, false), func() -> void: _animals(game, true)],
			"as it is": [func() -> void: pass, func() -> void: pass],
		}
		# Round and round, each for a moment, so what else runs on this machine hits them all alike.
		var seen := {}
		for turn in 7:
			for what: String in parts:
				parts[what][0].call()
				for i in 4:
					await process_frame
				for i in 24:
					root.scaling_3d_scale = 0.8333
					await process_frame
					seen.get_or_add(what, []).append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
				parts[what][1].call()
		for what: String in seen:
			seen[what].sort()
			print("%-16s gpu quiet %.2f ms, middle %.2f ms at 900 lines" % [what, seen[what][seen[what].size() / 5], seen[what][seen[what].size() / 2]])
	print("gpu: the window is ", root.get_texture().get_size())
	quit()


func _far(look: Node, on: bool) -> void:
	for child in look.get_children():
		if child is VisualInstance3D and child.layers == 2:
			child.visible = on


func _animals(game: Node, on: bool) -> void:
	for fighter: Node3D in game.fighters:
		fighter.visible = on


func _measure(what: String, seconds: float) -> void:
	for i in 10:
		await process_frame
	var frames: Array[float] = []
	var gpu: Array[float] = []
	var script := 0.0
	var physics := 0.0
	var until := Time.get_ticks_msec() + int(seconds * 1000)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < until:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		script += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	frames.sort()
	gpu.sort()
	var count := frames.size()
	print("%-16s middle %5.1f ms, slowest in a hundred %5.1f, gpu middle %5.1f, process %4.1f, physics %4.1f, draws %d, 3D %d lines" % [what, frames[count / 2], frames[int(count * 0.99)], gpu[count / 2], script / count, physics / count, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), roundi(root.size.y * root.scaling_3d_scale)])
