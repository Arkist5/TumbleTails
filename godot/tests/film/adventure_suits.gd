extends SceneTree
## Sixty wardrobe fits from five real menu angles, including animated victory
## poses. Run as a graphical test with --fixed-fps 60 and -- out=FOLDER.

var folder := ""
var board := Node3D.new()
var camera := Camera3D.new()
var people: Array[Node3D] = []


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			folder = word.trim_prefix("out=")
	if not folder:
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	root.add_child(board)
	board.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.05
	camera.make_current()
	var stage: GDScript = load("res://front/stage/mascot.gd")
	var kit: GDScript = load("res://adventure/trail.gd")
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("2a3c62")
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("c0d6ff")
	world.ambient_light_energy = 0.64
	world.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.adjustment_enabled = true
	world.adjustment_saturation = 1.08
	camera.environment = world
	_light(Vector3(-3, 4.2, 3.1), Color("fff3dc"), 2.5)
	_light(Vector3(3, 1.9, -3.2), Color("ffe5f2"), 1.2)
	for i in 12:
		var a: Node3D = stage.new(i)
		people.append(a)
		board.add_child(a)
	var looks: Array = kit.STOPS.duplicate()
	if "capes" in OS.get_cmdline_user_args():
		looks = [kit.STOPS[4], {id = &"hero", pieces = [&"cape"]}, kit.STOPS[2], kit.STOPS[3]]
	if "legacy" in OS.get_cmdline_user_args():
		looks = []
		for id in [&"shell", &"jetpack", &"bee", &"butterfly", &"key"]:
			looks.append({id = id, pieces = [id]})
	for chapter: Dictionary in looks:
		var costume := {}
		for piece: StringName in chapter.pieces:
			costume[Wardrobe.PIECES[piece].slot] = piece
		for a in people:
			a.skin.wear(costume)
			a.act(&"")
		for angle: Array in [["front", 9, 0.0], ["high", 31, 0.4], ["back", 17, PI - 0.49], ["side", 1, PI * 0.5], ["dance", 16, -0.28]]:
			camera.position = Vector3.ZERO
			camera.rotation_degrees = Vector3(-angle[1], 0, 0)
			camera.position = camera.basis.z * 16.0
			for i in people.size():
				var a := people[i]
				var centre := Vector3((i % 4 - 1.5) * 3.15, (1.0 - i / 4) * camera.size / 3.0, 0)
				a.position = camera.basis * centre - Vector3.UP * 1.04
				a._puppet.height = _level.bind(a)
				a._puppet.facing = angle[2]
				a.face(angle[2])
				if angle[0] == "dance":
					a.play(&"dance")
			for n in (53 if angle[0] == "dance" else (80 if angle[0] == "side" else 19)):
				await process_frame
			await RenderingServer.frame_post_draw
			var file := folder.path_join("%s_%s.jpg" % [chapter.id, angle[0]])
			root.get_texture().get_image().save_jpg(file, 0.985)
			print("saved ", file)
	board.queue_free()
	await process_frame
	quit()


func _light(where: Vector3, hue: Color, power: float) -> void:
	var light := DirectionalLight3D.new()
	board.add_child(light)
	light.light_color = hue
	light.light_energy = power
	light.look_at_from_position(where, Vector3.ZERO)


func _level(_x: float, _z: float, a: Node3D) -> float:
	return a.global_position.y
