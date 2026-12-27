extends SceneTree
## Fixed comparisons of Crumblecake Castles without loading a game or player profile.
## godot --path godot --resolution 1920x1080 --fixed-fps 60 -s art/castle/film_valley.gd -- out=res://shots/valley finale=0,1 [detail=0] [only=ford,spill]

## Eye, target and vertical field of view. The spill faces back toward the ford.
const VIEWS := {
	"ford": [Vector3(0, 4.8, 14.6), Vector3(0, 3.6, 52), 39.0],
	"spill": [Vector3(-7.5, 2.9, 22.2), Vector3(0, -1.6, 16.8), 48.0],
	"tea": [Vector3(-32, 5.8, 6.0), Vector3(-60, 2.9, 14), 35.0],
	"wheel": [Vector3(32, 5.8, 6.0), Vector3(60, 4.9, 17), 38.0],
	"board": [Vector3(3.6, 39, 51), Vector3(0, 2.0, 0), 43.0],
}


func _initialize() -> void:
	_film.call_deferred()


func _film() -> void:
	var args := {out = "res://shots/valley", detail = "2", finale = "0,1", only = ""}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var folder := ProjectSettings.globalize_path(args.out)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create " + folder)
		quit(1)
		return
	var only := String(args.only).split(",", false)
	var stages := String(args.finale).split_floats(",", false)
	seed(12626)
	var camera := Camera3D.new()
	camera.near = 0.20
	camera.far = 400.0
	root.add_child(camera)
	# Resolve the arena after the game's autoloads, as in tests/film/compass.
	var arena: Node = load("res://modes/castle/castle.tscn").instantiate()
	if not arena or not arena.has_method(&"begin_round"):
		push_error("Cannot load Crumblecake Castles")
		quit(1)
		return
	root.add_child(arena)
	arena.begin_round()
	call_group(&"quality", &"set_quality", clampi(int(args.detail), 0, 2))
	for tick in 12:
		await process_frame
	var saved := 0
	var ok: bool = arena.look.has_node("Valley")
	if not ok:
		push_error("Missing Valley backdrop")
	for view: String in VIEWS:
		if not only.is_empty() and not only.has(view):
			continue
		var shot: Array = VIEWS[view]
		camera.look_at_from_position(shot[0], shot[1])
		camera.fov = shot[2]
		camera.reset_physics_interpolation()
		for amount: float in stages:
			arena.look.set_finale(amount)
			for tick in 4:
				await RenderingServer.frame_post_draw
			var name := "castle_%s_%03d.jpg" % [view, roundi(amount * 100.0)]
			var result := root.get_texture().get_image().save_jpg(folder.path_join(name), 0.96)
			if result == OK:
				saved += 1
			else:
				push_error("Cannot save " + name)
				ok = false
	arena.end_round()
	arena.queue_free()
	await process_frame
	await process_frame
	print("Saved %d castle views in %s" % [saved, folder])
	quit(0 if ok and saved > 0 else 1)
