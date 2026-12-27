extends SceneTree
## Films any scene to PNGs so work can be judged by eye. Needs a real GPU window, so no --headless.
## godot --path godot --resolution 1920x1080 -s core/film.gd -- res://arena/ruins.tscn shots/ruins frames=8 every=0.25 wait=1.0

var _args := {frames = 6.0, every = 0.25, wait = 1.0}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args.slice(2):
		var pair := arg.split("=")
		_args[pair[0]] = pair[1].to_float()
	var scene: Node = (load(args[0]) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	_film(args[1])


func _film(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	await create_timer(_args.wait).timeout
	for frame in int(_args.frames):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://%s/%03d.png" % [out, frame])
		await create_timer(_args.every).timeout
	print("fps ", Performance.get_monitor(Performance.TIME_FPS), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
