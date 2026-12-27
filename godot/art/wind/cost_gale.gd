extends SceneTree
## The empty level from a fixed camera: what it costs on the GPU, calm and in a gust, and pictures
## of the cannon going off. Pictures land in shots/wind_cost/.
## godot --path godot --resolution 1920x1080 -s art/wind/cost_gale.gd -- [quality=2]

const OUT := "res://shots/wind_cost"
var arena: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var quality := 2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("quality="):
			quality = arg.trim_prefix("quality=").to_int()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	arena = load("res://levels/wind/wind.tscn").instantiate()
	root.add_child(arena)
	var camera := Camera3D.new()
	camera.fov = 36.0
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0, 13.5, 21.5), Vector3(0, 0.6, -1.4))
	camera.make_current()
	arena.look.set_quality(quality)
	arena.begin_round()
	arena.wind.time = 999.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await create_timer(1.0).timeout
	print("calm %.2f ms" % await _time(60))
	arena.wind.call_gust(0.0)
	arena.wind.time = 0.0
	await create_timer(1.2).timeout
	print("gust %.2f ms" % await _time(60))
	await _snap("gust")
	arena.wind.phase = 0
	arena.wind.time = 999.0
	arena.wind.strength = 0.0
	camera.look_at_from_position(Vector3(0, 6.5, 10), Vector3(0, 0.4, 0))
	arena.cannon.reset()
	await create_timer(0.7).timeout
	await _snap("ready")
	arena.cannon.set_off(null)
	for i in 4:
		await create_timer(0.11).timeout
		await _snap("blast%d" % i)
	quit()


func _snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [OUT, label], 0.9)


func _time(frames: int) -> float:
	var list := PackedFloat32Array()
	for i in frames:
		await process_frame
		list.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	list.sort()
	return list[frames / 3]
