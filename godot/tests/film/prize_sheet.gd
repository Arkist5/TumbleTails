extends SceneTree
## Bake the 4 x 3 miniature trophies from their actual 3D models.
## Run with a GPU and -- out=.../prizes.png to update the shelf.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
	if not out.ends_with(".png"):
		quit(2)
		return
	var studio: SubViewport = load("res://front/honours/prize_stand.gd").new(true)
	root.add_child(studio)
	for frame in 16:
		await RenderingServer.frame_post_draw
	var sheet := studio.get_texture().get_image()
	var result := sheet.save_png(out)
	print("Rendered ", sheet.get_size(), " to ", out, " / ", error_string(result))
	studio.queue_free()
	await process_frame
	quit(0 if result == OK else 1)
