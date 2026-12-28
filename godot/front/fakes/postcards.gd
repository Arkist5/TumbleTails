extends SceneTree
## Takes the big pictures for the arena picker: every arena with animals in it and nothing on top.
## godot --path godot --resolution 1920x1080 -s front/fakes/postcards.gd -- [ruins,wind]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "postcards")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.values.auto = false
	settings.values.quality = 2
	settings.apply_picture(root)
	var levels: Array = load("res://front/match/match_setup.gd").LEVELS
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://front/ui/levels/full"))
	for index in levels.size():
		if args and not args[0].split(",").has(String(levels[index].id)):
			continue
		await kit.fight([], [0, 1, 3, 4, 5, 9, 10, 11], {wins = 9, arena = index}, true)
		var main: Node = kit.main
		await kit.seconds(2.2)
		main.hud.hide()
		main._markers.hide()
		main.effects.hush(true)
		# The whole place, a touch closer than the opening shot.
		main.view.set_process(false)
		main.view.set_physics_process(false)
		var area: AABB = main.game.arena.focus()
		var middle := area.get_center() + Vector3.UP * 0.5
		main.view.global_position = middle + Vector3(-0.22, 0.62, 1.0).normalized() * maxf(area.size.x, 18.0) * 1.12
		main.view.look_at(middle)
		main.view.reset_physics_interpolation()
		for frame in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://front/ui/levels/full/%s.jpg" % levels[index].id, 0.9)
		print("card ", levels[index].id)
		main.go(&"home")
		await kit.until(func() -> bool: return main.game == null and not main.wipe.busy, 6.0)
	quit()
