extends SceneTree
## Films a scripted moment as one contact sheet, so motion can be judged by eye.
## godot --path godot --resolution 640x480 --fixed-fps 60 -s fighter/film_fight.gd -- <moment> [every=4] [frames=20] [from=0]

var _args := {every = 4.0, frames = 20.0, from = 0.0}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var words := OS.get_cmdline_user_args()
	for word in words.slice(1):
		var pair := word.split("=")
		_args[pair[0]] = pair[1].to_float()
	var stage: Node = load("res://fighter/film_moments.gd").new()
	stage.moment = words[0]
	root.add_child(stage)
	var shots: Array[Image] = []
	var frame := 0
	while shots.size() < int(_args.frames):
		await process_frame
		await RenderingServer.frame_post_draw
		if frame >= int(_args.from) and (frame - int(_args.from)) % int(_args.every) == 0:
			shots.append(root.get_texture().get_image())
		frame += 1
	var across := 5
	var size := shots[0].get_size()
	var sheet := Image.create(size.x * across, size.y * ceili(shots.size() / float(across)), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % across, i / across) * size)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/fight"))
	# Keeps the editor from importing the pictures.
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	sheet.save_png("res://shots/fight/%s.png" % words[0])
	quit()
