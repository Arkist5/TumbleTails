extends SceneTree
## Photographs Biscuit's face with nothing behind it. art/build_icon.sh puts it on the badge.
## godot --path godot --resolution 1024x1024 -s art/shoot_icon.gd


func _initialize() -> void:
	_shoot()


func _shoot() -> void:
	var studio := Studio.new()
	root.add_child(studio)
	for part in studio.get_children():
		if part is MeshInstance3D:
			part.hide()
		elif part is WorldEnvironment:
			part.environment.background_mode = Environment.BG_CLEAR_COLOR
	root.transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	var camera := Camera3D.new()
	camera.fov = 26.0
	root.add_child(camera)
	camera.position = Vector3(0.0, 1.42, 2.9)
	await process_frame
	camera.look_at(Vector3(0.0, 1.22, 0))
	var skin := AnimalSkin.make(0)
	root.add_child(skin)
	Poses.strike(skin.skeleton, Poses.ALL.idle)
	skin.rotation_degrees = Vector3(0, -10, 6)
	skin.position.x = 0.12
	skin.set_mood("happy")
	for i in 3:
		await create_timer(0.3).timeout
		skin.look_at_point(camera.position)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/icon_face.png")
	quit()
