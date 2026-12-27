extends SceneTree
## Photographs what cloud riders have. godot --path godot --resolution 1600x900 -s art/clouds/sheet.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots/clouds")
	root.add_child((load("res://animals/studio.gd") as GDScript).new())
	var art: GDScript = load("res://toys/toy_art.gd")
	var camera := Camera3D.new()
	camera.fov = 30.0
	root.add_child(camera)
	camera.position = Vector3(0, 1.5, 5.2)
	camera.look_at(Vector3(0, 0.55, 0))
	for spec: Array in [["fish", Vector3(-1.35, 0.95, 0.3), 1.0], ["fish", Vector3(-1.35, 0.3, 0.6), 0.35], ["peel", Vector3(-0.2, 0.0, 0.9), 0.4], ["bomb", Vector3(0.75, 0.33, 0.7), 0.25], ["bomb_fuse", Vector3(0.75, 0.33, 0.7), 0.25], ["cloud", Vector3(1.0, 1.3, -0.6), 0.0]]:
		var part: Node3D = art.call(&"part", StringName(spec[0]))
		part.position = spec[1]
		part.rotation.y = spec[2]
		root.add_child(part)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/clouds/sheet.png")
	quit()
