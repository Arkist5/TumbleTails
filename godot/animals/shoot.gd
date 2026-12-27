extends SceneTree
## Photographs animals for judging. Each shot is animal:pose:mood:turn:distance, and all land on one sheet.
## A pose is a name from poses.gd, or @move@seconds for a moment of a real Motion move.
## godot --path godot --resolution 1600x1000 -s animals/shoot.gd -- shots/name.png cols=4 0:idle:calm:20 0:fold:hurt:60

var _cols := 4


func _initialize() -> void:
	_shoot()


func _shoot() -> void:
	var args := OS.get_cmdline_user_args()
	var shots: Array[PackedStringArray] = []
	for arg in args.slice(1):
		if arg.begins_with("cols="):
			_cols = int(arg.trim_prefix("cols="))
		elif arg.begins_with("quality="):
			AnimalSkin.quality = int(arg.trim_prefix("quality=")) as AnimalSkin.Quality
		else:
			shots.append(arg.split(":"))
	root.add_child(Studio.new())
	var camera := Camera3D.new()
	camera.fov = 26.0
	root.add_child(camera)
	await process_frame
	var sheet: Image
	var cell := Vector2i.ZERO
	for i in shots.size():
		var shot := shots[i]
		var actor: Node3D
		var skin: AnimalSkin
		if shot[1].begins_with("@"):
			actor = _act(int(shot[0]), shot[1].substr(1), -float(shot[3]))
			skin = actor.skin
		else:
			skin = AnimalSkin.make(int(shot[0]))
			root.add_child(skin)
			Poses.strike(skin.skeleton, Poses.ALL[shot[1]])
			skin.rotation_degrees.y = -float(shot[3])
		if shot[1] in ["sit", "splay", "fold"]:
			skin.position.y = -0.33
		if shot[1] == "splay":
			skin.rotation_degrees.x = -72.0
			skin.position = Vector3(0, 0.28, 0.75)
		skin.set_mood(shot[2])
		var close := shot.size() > 4 and shot[4] == "face"
		var far := float(shot[4]) if shot.size() > 4 and not close else 5.0
		camera.position = Vector3(0, 1.40, 2.25) if close else Vector3(0, 0.95 + far * 0.10, far)
		if shot[1] == "splay":
			camera.position = Vector3(0, 3.9, 3.4)
		camera.look_at(Vector3(0, 1.28 if close else (0.3 if shot[1] == "splay" else 0.86), 0))
		skin.look_at_point(camera.position)
		await create_timer(0.45).timeout
		skin.look_at_point(camera.position)
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		if not sheet:
			cell = picture.get_size()
			sheet = Image.create(cell.x * mini(_cols, shots.size()), cell.y * ceili(float(shots.size()) / _cols), false, Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, cell), Vector2i(i % _cols * cell.x, i / _cols * cell.y))
		(actor if actor else skin as Node3D).queue_free()
	var out := "res://" + args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	sheet.save_png(out)
	quit()


## Loaded late, because Motion needs autoloads that do not exist when this script compiles.
func _act(animal: int, what: String, yaw: float) -> Node3D:
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	actor.animal = animal
	actor.facing = deg_to_rad(yaw)
	root.add_child(actor)
	var parts := what.split("@")
	for tick in 60:
		actor.tick(1.0 / 120.0)
	if parts[0] != "stand":
		actor.motion.play(StringName(parts[0]), 1)
	for tick in roundi((float(parts[1]) if parts.size() > 1 else 0.5) * 120.0):
		actor.tick(1.0 / 120.0)
	actor.show_pose()
	return actor
