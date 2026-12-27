extends SceneTree
## GPU time of Rumblestone Rise with nobody in it, and what each part of it costs.
## godot --path godot --resolution 1920x1080 -s art/earth/cost_earth.gd -- [quality=2] [quick] [rear] [ground]

var _level: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var quality := 2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("quality="):
			quality = clampi(arg.trim_prefix("quality=").to_int(), 0, 2)
	var world := Node3D.new()
	root.add_child(world)
	_level = (load("res://levels/earth/earth.tscn") as PackedScene).instantiate()
	world.add_child(_level)
	var camera := Camera3D.new()
	camera.fov = 36.0
	root.add_child(camera)
	var way := Basis(Vector3.RIGHT, deg_to_rad(-31.0))
	camera.transform = Transform3D(way, Vector3(0, 1.3, -0.8) + way.z * 24.0)
	if OS.get_cmdline_user_args().has("rear"):
		camera.look_at_from_position(Vector3(2, 4.9, -7), Vector3(0, 1, 4))
	camera.make_current()
	var look: Node = _level.look
	look.set_quality(quality)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await create_timer(1.5).timeout
	print("whole frame %.2f ms at detail %d, %d draws, %dk primitives" % [await _time(80), quality,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	if OS.get_cmdline_user_args().has("quick"):
		quit()
		return
	var sky: Sky = look.environment.sky
	var live := sky.sky_material as ShaderMaterial
	var still := live.duplicate() as ShaderMaterial
	still.shader = Shader.new()
	still.shader.code = live.shader.code.replace("TIME", "0.0")
	var parts := {
		noise = func(_on: bool) -> void: pass,
		moving_sky = func(on: bool) -> void: sky.sky_material = live if on else still,
		ssao = func(on: bool) -> void: look.environment.ssao_enabled = on and quality >= 2,
		glow = func(on: bool) -> void: look.environment.glow_enabled = on,
		sun_shadow = func(on: bool) -> void: look.sun.shadow_enabled = on,
		wisps = func(on: bool) -> void: look._wisps.visible = on and quality >= 1,
		plants = func(on: bool) -> void: for p: Node3D in look._plants: p.visible = on and quality >= 1,
		columns = func(on: bool) -> void: for c: Node3D in _level.columns: c.visible = on,
		mountain = func(on: bool) -> void: look.get_node("mountain").visible = on,
		far = func(on: bool) -> void: look.get_node("far").visible = on; look.get_node("near").visible = on,
		trees = func(on: bool) -> void: look.get_node("leaf").visible = on; look.get_node("wood").visible = on,
		pasture = func(on: bool) -> void: look.get_node("Pasture").visible = on,
		valley = func(on: bool) -> void: look.get_node("valley").visible = on,
		giant = func(on: bool) -> void: look._giant.visible = on,
		lamps = func(on: bool) -> void: for l: Node3D in look._rune_lights.values(): l.visible = on and quality >= 1,
	}
	for key: String in parts:
		if OS.get_cmdline_user_args().has("ground") and key not in ["noise", "moving_sky", "plants", "columns", "trees", "mountain"]:
			continue
		var saved := PackedFloat32Array()
		var missing := 0.0
		for lap in 3:
			parts[key].call(true)
			var with := await _time(14)
			missing = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			parts[key].call(false)
			saved.append(with - await _time(14))
			missing -= Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		parts[key].call(true)
		saved.sort()
		print("%-12s %5.2f ms, %dk primitives" % [key, saved[1], missing / 1000.0])
	quit()


func _time(frames: int) -> float:
	for i in 3:
		await process_frame
	var list := PackedFloat32Array()
	for i in frames:
		await process_frame
		list.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	list.sort()
	return list[frames / 3]
