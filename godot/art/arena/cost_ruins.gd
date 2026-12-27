extends SceneTree
## What each part of the look costs, by switching it off and on again within one run.
## godot --path godot --resolution 1920x1080 -s art/arena/cost_ruins.gd -- quality=2 cam=0,12.5,20.5

var _arena: Node
var _quality := 2
var _cam := Vector3(0, 12.5, 20.5)


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("quality="):
			_quality = arg.trim_prefix("quality=").to_int()
		elif arg.begins_with("cam="):
			var at := arg.trim_prefix("cam=").split_floats(",")
			_cam = Vector3(at[0], at[1], at[2])
	_run.call_deferred()


func _run() -> void:
	_arena = (load("res://arena/ruins.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	if not _arena.get(&"look"):
		printerr("the ruins did not load")
		quit(1)
		return
	var camera := Camera3D.new()
	camera.fov = 38.0
	root.add_child(camera)
	camera.look_at_from_position(_cam, Vector3(0, 1.2, -1.2))
	camera.make_current()
	var look: Node = _arena.look
	look.set_quality(_quality)
	_arena.begin_round()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await create_timer(1.5).timeout
	var env: Environment = look.environment
	var parts := {
		nothing = func(_on: bool) -> void: pass,
		volumetric = func(on: bool) -> void: env.volumetric_fog_enabled = on and _quality >= 1,
		ssao = func(on: bool) -> void: env.ssao_enabled = on and _quality >= 2,
		glow = func(on: bool) -> void: env.glow_enabled = on,
		sun_shadow = func(on: bool) -> void: look.sun.shadow_enabled = on,
		fill = func(on: bool) -> void: look.get_node("Fill").visible = on,
		mist = func(on: bool) -> void: look.get_node("Mist").visible = on,
		wisps = func(on: bool) -> void: look.get_node("Wisps").visible = on and _quality >= 1,
		grass = func(on: bool) -> void: for g: Node3D in look._grass: g.visible = on,
		far = func(on: bool) -> void: look.get_node("far").visible = on; look.get_node("far_leaf").visible = on,
		belfry = func(on: bool) -> void: look._belfry.visible = on,
		tree = func(on: bool) -> void: look.get_node("tree_leaf").visible = on,
		lamps = func(on: bool) -> void: for l: Light3D in look._lights: l.visible = on and _quality >= 1,
		stones = func(on: bool) -> void: for id: StringName in _arena.stones: _arena.stones[id].visible = on,
		msaa = func(on: bool) -> void: root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][_quality] if on else Viewport.MSAA_DISABLED,
	}
	print("whole frame %.2f ms" % await _time(60))
	if OS.get_cmdline_user_args().has("quick"):
		quit()
		return
	for key: String in parts:
		if OS.get_cmdline_user_args().has("skyline") and key not in ["nothing", "far", "belfry"]:
			continue
		var saved := PackedFloat32Array()
		for lap in 3:
			parts[key].call(true)
			var with := await _time(14)
			parts[key].call(false)
			saved.append(with - await _time(14))
		parts[key].call(true)
		saved.sort()
		print("%-12s %5.2f ms" % [key, saved[1]])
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
