extends SceneTree
## Films the ruins from the match camera with stand-in fighters, and can jump through the round.
## godot --path godot --resolution 1920x1080 -s art/arena/film_ruins.gd -- out=shots/a frames=6 every=0.5 at=0 fighters=4
## cam=x,y,z look=x,y,z fov=38 swing=6 speed=1 quality=2 gpu=1 bare=1

var _args := {out = "shots/ruins", frames = "4", every = "0.4", at = "0", fighters = "4", cam = "0,12.5,20.5", look = "0,1.2,-1.2",
	fov = "38", swing = "0", wait = "1.0", quality = "2", gpu = "0", smash = "0", speed = "1", at_points = ""}
var _arena: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		_args[pair[0]] = pair[1]
	_film.call_deferred()


func _vec(key: String) -> Vector3:
	var p: PackedStringArray = _args[key].split(",")
	return Vector3(p[0].to_float(), p[1].to_float(), p[2].to_float())


func _film() -> void:
	_arena = (load("res://arena/ruins.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	if not _arena.get(&"look"):
		printerr("the ruins did not load")
		quit(1)
		return
	var camera := Camera3D.new()
	camera.fov = _args.fov.to_float()
	root.add_child(camera)
	camera.look_at_from_position(_vec("cam"), _vec("look"))
	camera.make_current()
	camera.reset_physics_interpolation()
	if _arena.look.has_method(&"set_quality"):
		_arena.look.set_quality(_args.quality.to_int())
	var spots: Array[Transform3D] = _arena.spawn_points()
	# at_points=x,y,z;x,y,z puts the stand-ins exactly where you want to check a sight line.
	var chosen: PackedStringArray = _args.at_points.split(";", false)
	for i in chosen.size():
		var p := chosen[i].split(",")
		spots[i] = Transform3D(Basis.IDENTITY, Vector3(p[0].to_float(), p[1].to_float(), p[2].to_float()))
	for i in _args.fighters.to_int():
		_add_dummy(i, spots[i])
	_arena.begin_round()
	if _args.at.to_float() > 0.0:
		_arena.map.clock = _args.at.to_float()
	Engine.time_scale = _args.speed.to_float()
	if _args.swing.to_float() != 0.0:
		_arena.bell.body.linear_velocity = Vector3(0.25, 0, 1) * _args.swing.to_float()
		_arena.bell.toll(_arena.bell.body.global_position, absf(_args.swing.to_float()) / 6.0)
	if _args.smash == "1":
		for prop: RigidBody3D in _arena.props:
			prop.linear_velocity = Vector3(0, 6, 0)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + _args.out))
	await create_timer(_args.wait.to_float()).timeout
	for frame in _args.frames.to_int():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://%s/%03d.jpg" % [_args.out, frame], 0.93)
		if frame < _args.frames.to_int() - 1:
			await create_timer(_args.every.to_float()).timeout
	if _args.gpu == "1":
		await _measure()
	quit()


func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var gpu := PackedFloat32Array()
	var cpu := PackedFloat32Array()
	for i in 240:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
	gpu.sort()
	cpu.sort()
	print("gpu ms median %.2f best %.2f p90 %.2f  cpu %.2f  draws %d tris %d vram %d MB" % [gpu[120], gpu[5], gpu[216], cpu[120],
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func _add_dummy(i: int, at: Transform3D) -> void:
	var skin := AnimalSkin.make(i)
	root.add_child(skin)
	skin.global_transform = at
	skin.reset_physics_interpolation()
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(Roster.ANIMALS[i].coat)
	coat.roughness = 0.9
	for mesh: MeshInstance3D in skin.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = coat
