extends SceneTree
## Fixed comparison views of the real arenas, including what is behind the shared camera.
## godot --path godot --resolution 1920x1080 --fixed-fps 60 -s tests/film/compass.gd -- out=res://shots/compass [only=ruins,earth] [detail=0]

var _out := "res://shots/compass"
var _detail := 2
var _camera := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
		if arg.begins_with("detail="):
			_detail = clampi(arg.trim_prefix("detail=").to_int(), 0, 2)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out)) != OK:
		push_error("Cannot create " + _out)
		quit(1)
		return
	var places: Array = load("res://front/match/match_setup.gd").LEVELS.duplicate()
	for mode: Dictionary in load("res://modes/modes.gd").ready_modes():
		places.append_array(mode.arenas)
	var trail: GDScript = load("res://adventure/trail.gd")
	for stop: Dictionary in trail.STOPS:
		if only.has(stop.id) and ResourceLoader.exists(stop.scene) and ResourceLoader.exists(stop.rules):
			places.append(stop)
	root.add_child(_camera)
	_camera.near = 0.2
	_camera.far = 400.0
	for place: Dictionary in places:
		if not only.is_empty() and not only.has(String(place.id)):
			continue
		seed(12626)
		var set_piece: Node3D
		var arena: Node3D
		if place in trail.STOPS:
			# The cake, bell, guards' gates and other working parts are
			# installed by each mission at begin_match. Leave them in situ.
			var crew: Array[int] = [0, 1]
			set_piece = load("res://front/match/match.gd").new()
			root.add_child(set_piece)
			set_piece.begin(trail.setup(trail.STOPS.find(place), false, crew))
			set_piece.set_physics_process(false)
			arena = set_piece.arena
		else:
			arena = load(place.scene).instantiate()
			root.add_child(arena)
			arena.begin_round()
			set_piece = arena
		call_group(&"quality", &"set_quality", _detail)
		for tick in 12:
			await process_frame
		var bounds: AABB = arena.focus()
		var centre := bounds.get_center()
		centre.y = arena.spawn_points()[0].origin.y + 1.35
		var radius := maxf(bounds.size.x, bounds.size.z) * 0.5
		print(place.id, " ", centre, " radius ", radius)
		await _take(place.id, "overview", centre + Vector3(0.15, 1.5, 1.8) * radius, centre, 42.0)
		for side in 8:
			var way := Vector3(sin(side * PI / 4.0), 0.0, cos(side * PI / 4.0))
			var arm := way * cos(deg_to_rad(22.0)) + Vector3.UP * sin(deg_to_rad(22.0))
			await _take(place.id, "turn%d" % side, centre + arm * 9.0, centre, 50.0)
			var spot := centre + way * radius * 0.54
			await _take(place.id, "edge%d" % side, spot + Vector3.UP * 1.2, spot + way * 7.0, 50.0)
		arena.end_round()
		set_piece.queue_free()
		await process_frame
		await process_frame
	quit()


func _take(place: StringName, view: String, at: Vector3, target: Vector3, fov: float) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(at, target)
	_camera.reset_physics_interpolation()
	for count in 3:
		await RenderingServer.frame_post_draw
	var rgb := root.get_texture().get_image()
	if rgb.save_jpg(_out.path_join("%s_%s.jpg" % [place, view]), 0.94) != OK:
		push_error("Cannot write to " + _out)
		quit(1)
