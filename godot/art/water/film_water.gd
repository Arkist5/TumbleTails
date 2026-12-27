extends SceneTree
## Films the temple with a real fight at chosen moments of the tide, from the match camera or a fixed one.
## godot --path godot --resolution 1920x1080 -s art/water/film_water.gd -- at=11,16,18.5 cam=0,12.5,20.5 look=0,0.8,-1 burst=1 every=0.3 frog=0 cost=0

var _args := {at = "4,11,16,19.3,20.2", cam = "", look = "0,0.8,-1.5", burst = "1", every = "0.3", frog = "", cost = "0", out = "shots/water", bots = "6"}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_film.call_deferred()


func _vec(key: String) -> Vector3:
	var p: PackedStringArray = _args[key].split(",")
	return Vector3(p[0].to_float(), p[1].to_float(), p[2].to_float())


func _film() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "film_water")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	if _args.cam:
		# Keep the custom camera above the shared court, clear of Follow's two panes.
		var settings: GDScript = load("res://front/app/settings.gd")
		settings.lineup.camera = 1
	var at: int = load("res://front/match/match_setup.gd").level_named(&"water")
	var bots: Array = [2, 3, 4, 5, 6, 7].slice(0, _args.bots.to_int())
	await kit.fight([0, 1], bots, {wins = 9, arena = at}, true)
	var arena: Node = kit.main.game.arena
	var out := "res://" + String(_args.out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	if _args.cam:
		# Match markers are projected by MatchCam, not the fixed camera below.
		kit.main.hud.hide()
		var camera := Camera3D.new()
		camera.fov = 38.0
		root.add_child(camera)
		camera.look_at_from_position(_vec("cam"), _vec("look"))
		camera.make_current()
	for moment in _args.at.split(","):
		arena.map.clock = moment.to_float() - 1.2
		if _args.frog:
			await create_timer(0.35).timeout
			var frog: Node = arena.frogs[_args.frog.to_int()]
			frog.struck(kit.main.game.fighters[0], &"kick", 8.0, frog.global_position, frog.global_basis.z)
			await create_timer(0.85).timeout
		else:
			await create_timer(1.2).timeout
		var eye: Camera3D = root.get_camera_3d()
		print("%5.1f camera %s speed %s looks at %s, fps %d, people %s" % [arena.map.clock, eye.global_position.snapped(Vector3.ONE * 0.1), str(eye.get(&"_speed")), arena.focus(), Engine.get_frames_per_second(), kit.main.game.fighters.slice(0, 2).map(func(f: Node) -> Array: return [f.state, f.center().snapped(Vector3.ONE * 0.1), f.velocity().snapped(Vector3.ONE * 0.1)])])
		for i in _args.burst.to_int():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/t%05.1f_%02d.jpg" % [out, moment.to_float(), i], 0.92)
			await create_timer(_args.every.to_float()).timeout
	if _args.cost == "1":
		await _measure(arena, kit.main.game.fighters)
	await kit.finish()


## What the picture costs with the arena alone, then with parts switched off.
func _measure(arena: Node, fighters: Array) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("whole picture %.2f ms" % await _time())
	for fighter: Node in fighters:
		fighter.visible = false
		fighter.skin.visible = false
	print("arena alone %.2f ms, draws %d" % [await _time(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	for key: String in ["Water", "Lagoon", "scenery", "scenery__leaf", "bed"]:
		var part := arena.look.get_node_or_null(key) as Node3D
		if not part or not part.visible:
			continue
		part.visible = false
		print("  without %s %.2f ms" % [key, await _time()])
		part.visible = true


func _time() -> float:
	var list := PackedFloat32Array()
	for i in 50:
		await process_frame
		if i > 6:
			list.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	list.sort()
	return list[list.size() / 3]
