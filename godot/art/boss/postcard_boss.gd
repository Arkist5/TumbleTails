extends SceneTree
## The pictures for the arena picker: him with a glove in the air, four small friends in front, nothing on top.
## godot --path godot --resolution 1920x1080 -s art/boss/postcard_boss.gd -- [try]
## With try it saves a handful into shots/boss_card/, without it writes the real ones.

const SHOTS := [
	[Vector3(-3.6, 6.4, 7.6), Vector3(0.3, 2.0, -3.6), 50.0],
	[Vector3(2.6, 7.4, 8.4), Vector3(0.0, 1.7, -3.6), 48.0],
	[Vector3(-1.2, 8.4, 8.4), Vector3(0.1, 1.5, -2.6), 47.0],
]
const PICK := 2


var pose: Callable


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var trying := "try" in OS.get_cmdline_user_args()
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "boss_card")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.values.auto = false
	settings.values.quality = 2
	settings.apply_picture(root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/boss_card"))
	await kit.fight([0, 1], [3, 5], {mode = &"boss"})
	var main: Node = kit.main
	var game: Node = main.game
	var boss: Node = game.mode.boss
	main.hud.hide()
	main._markers.hide()
	main.view.set_process(false)
	main.view.set_physics_process(false)
	game.bots.clear()
	var spots := [Vector3(-1.5, 0.05, 1.9), Vector3(1.2, 0.05, 2.5), Vector3(-3.1, 0.05, 0.2), Vector3(3.4, 0.05, 0.9)]
	for i in 4:
		var way: Vector3 = boss.rig.position - spots[i]
		game.fighters[i].spawn(spots[i], atan2(way.x, way.z))
		game.fighters[i].safe = 99.0
	boss.angry_at = game.fighters[0]
	boss.look.temper = 0.35
	boss.awake = true
	# Both gloves up, his face free between them, leaning in.
	var still := GDScript.new()
	still.source_code = "extends \"res://modes/boss/boss_act.gd\"\nfunc tick(_delta: float) -> bool:\n\treturn false\n"
	still.reload()
	boss.begin(still.new())
	boss.look.reset()
	boss.look.temper = 0.35
	var rig: Node = boss.rig
	rig.position = Vector3(0.0, 0, -3.9)
	pose = func() -> void:
		rig.mood = &"furious"
		rig.yaw.goal = 0.1
		rig.lean.goal = Vector3(0.1, 0, 1) * 0.16
		rig.squash.goal = 0.06
		rig.look_at_point = Vector3(-0.8, 2.4, 6.0)
		rig.hand(0, rig.position + Vector3(-3.0, 4.7, 2.0), Vector3(0.3, -0.5, 1).normalized(), Vector3.UP, 3.0, 0.6)
		rig.hand(1, rig.position + Vector3(3.2, 2.9, 2.9), Vector3(-0.3, -0.3, 1).normalized(), Vector3.UP, 3.0, 0.6)
	var taken := 0
	for beat in 2 if trying else 1:
		for frame in 14 if beat else 80:
			pose.call()
			await process_frame
		for at in SHOTS.size() if trying else 1:
			var shot: Array = SHOTS[at if trying else PICK]
			main.view.global_position = shot[0]
			main.view.look_at(shot[1])
			main.view.fov = shot[2]
			main.view.reset_physics_interpolation()
			game.process_mode = Node.PROCESS_MODE_DISABLED
			for frame in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			game.process_mode = Node.PROCESS_MODE_INHERIT
			picture.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
			if trying:
				picture.save_jpg("res://shots/boss_card/%02d.jpg" % taken, 0.9)
			else:
				picture.save_jpg("res://front/ui/levels/full/boss.jpg", 0.9)
				# Closer in for the small one, in the shape of the other cards.
				var wide := 1720
				var card := picture.get_region(Rect2i(90, 80, wide, roundi(wide * 234.0 / 408.0)))
				card.resize(408, 234, Image.INTERPOLATE_LANCZOS)
				card.save_png("res://front/ui/levels/boss.png")
			taken += 1
	print("taken ", taken)
	quit()
