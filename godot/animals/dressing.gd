extends SceneTree
## Photographs animals in clothes, all on one sheet. Each shot is animal:pose:turn:distance:pieces, pieces joined by +.
## A distance of "face" comes close, "back" looks from behind and above.
## godot --path godot --resolution 640x640 -s animals/dressing.gd -- shots/name.png cols=6 0:idle:25:5:wizard+cape
## all=wizard+cape,crown turn=25 far=5 pose=idle does all twelve animals in each outfit; animal=n does every piece on one animal.

var _cols := 6


func _initialize() -> void:
	_shoot()


func _shoot() -> void:
	var args := OS.get_cmdline_user_args()
	var opts := {turn = "25", far = "5", pose = "idle", mood = "calm"}
	var shots: Array[PackedStringArray] = []
	for arg in args.slice(1):
		if arg.contains("="):
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
		else:
			shots.append(arg.split(":"))
	_cols = int(opts.get("cols", "6"))
	if opts.has("all"):
		for outfit: String in opts.all.split(","):
			for animal in 12:
				shots.append(PackedStringArray([str(animal), opts.pose, opts.turn, opts.far, outfit]))
	if opts.has("animal"):
		for id: StringName in Wardrobe.PIECES:
			var back: bool = Wardrobe.PIECES[id].slot == &"back"
			shots.append(PackedStringArray([opts.animal, opts.pose, "150" if back else opts.turn, opts.far, String(id)]))
	root.add_child(Studio.new())
	var camera := Camera3D.new()
	camera.fov = 26.0
	root.add_child(camera)
	await process_frame
	var sheet: Image
	var cell := Vector2i.ZERO
	for i in shots.size():
		var shot := shots[i]
		var skin := AnimalSkin.make(int(shot[0]))
		root.add_child(skin)
		Poses.strike(skin.skeleton, Poses.ALL[shot[1]])
		skin.rotation_degrees.y = -float(shot[2])
		var outfit := {}
		for id in shot[4].split("+"):
			if Wardrobe.has(id):
				outfit[Wardrobe.PIECES[StringName(id)].slot] = id
		skin.wear(outfit)
		skin.set_mood(StringName(opts.mood))
		if shot[1] in ["sit", "fold"]:
			skin.position.y = -0.33
		if shot[3] == "face":
			camera.position = Vector3(0, 1.62, 2.9)
			camera.look_at(Vector3(0, 1.42, 0))
		elif shot[3] == "top":
			camera.position = Vector3(0, 3.6, 4.4)
			camera.look_at(Vector3(0, 1.0, 0))
		else:
			var far := float(shot[3])
			camera.position = Vector3(0, 1.12 + far * 0.10, far)
			camera.look_at(Vector3(0, 1.12, 0))
		skin._next_blink = 1e6
		await create_timer(0.22).timeout
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		if not sheet:
			cell = picture.get_size()
			sheet = Image.create(cell.x * mini(_cols, shots.size()), cell.y * ceili(float(shots.size()) / _cols), false, Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, cell), Vector2i(i % _cols * cell.x, i / _cols * cell.y))
		skin.queue_free()
	var out := "res://" + args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	sheet.save_png(out)
	quit()
