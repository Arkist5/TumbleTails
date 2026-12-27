extends SceneTree
## Photographs the surprises through the game's own shader, from three sides, without importing anything.
## godot --path godot --resolution 1800x900 -s art/surprises/sheet.gd -- <surprises.glb> <folder for pictures>

const TURNS := [0.0, 0.7, PI / 2.0, PI + 0.6]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var state := GLTFState.new()
	var file := GLTFDocument.new()
	file.append_from_file(args[0], state)
	var scene := file.generate_scene(state)
	var meshes := {}
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		meshes[String(part.name)] = part.mesh
	var paint := ShaderMaterial.new()
	paint.shader = load("res://toys/toy.gdshader")
	root.add_child((load("res://animals/studio.gd") as GDScript).new())
	var camera := Camera3D.new()
	camera.fov = 26.0
	root.add_child(camera)
	# picture: [names, metres between them, height of the middle, lift, how many turns, height of the camera, first turn]
	var pictures := {
		"duck": [["duck"], 3.7, 1.45, 0.0, 2, 0.8, 0],
		"duck_side": [["duck"], 3.7, 1.45, 0.0, 2, 1.8, 2],
		"pinata": [["pinata"], 1.75, 0.75, 0.6, 2, 0.35, 0],
		"pinata_side": [["pinata"], 1.75, 0.75, 0.6, 2, 0.35, 2],
		"bits": [["pinata_bit_1", "pinata_bit_2", "pinata_bit_3", "pinata_bit_4", "pinata_bit_5"], 0.75, 0.4, 0.4, 1, 0.3, 0],
		"bits_back": [["pinata_bit_1", "pinata_bit_2", "pinata_bit_3", "pinata_bit_4", "pinata_bit_5"], 0.75, 0.4, 0.4, 1, 0.6, 3],
		"balloons": [["balloons"], 1.9, 1.5, 0.0, 2, 0.2, 0],
		"candy": [["candy_1", "candy_2", "candy_3", "candy_4", "candy_5"], 0.4, 0.2, 0.2, 1, 0.12, 0],
		"far": [["duck", "pinata", "candy_1", "candy_2", "candy_3", "candy_4", "candy_5"], 2.2, 1.0, 0.75, 1, 5.0, 0],
	}
	for picture: String in pictures:
		var spec: Array = pictures[picture]
		var stand := Node3D.new()
		root.add_child(stand)
		var many: int = (spec[0] as Array).size() * int(spec[4])
		for i in many:
			var node := MeshInstance3D.new()
			node.mesh = meshes[spec[0][i % (spec[0] as Array).size()]]
			node.material_override = paint
			node.position = Vector3((i - (many - 1) * 0.5) * float(spec[1]), 0.0 if spec[0][i % (spec[0] as Array).size()] == "duck" else float(spec[3]), 0)
			node.rotation.y = TURNS[i + int(spec[6])] if int(spec[4]) > 1 else (1.75 if int(spec[6]) == 3 else 0.35)
			stand.add_child(node)
		var across := many * float(spec[1])
		var tall := float(spec[2]) * 2.15
		var far := maxf(across * 0.5, tall) / 2.0 / tan(deg_to_rad(13.0)) * 1.04
		camera.position = Vector3(0, float(spec[2]) + float(spec[5]), far)
		camera.look_at(Vector3(0, float(spec[2]), 0))
		await create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1] + "/" + picture + ".png")
		stand.free()
	scene.free()
	quit()
