extends SceneTree
## Close-ups of the crown and the bomb, worn. godot --path godot --resolution 1600x900 -s art/modes/shoot_toys.gd
## Pictures land in shots/toys/.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/toys"))
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "toys")
	await kit.open_game()
	root.size = Vector2i(1600, 900)
	for way: StringName in [&"crown", &"tick"]:
		var setup: RefCounted = load("res://front/match/match_setup.gd").new()
		setup.people.assign([0, 1])
		setup.bots.assign([3, 6])
		setup.mode = way
		kit.main.start_match(setup)
		await kit.until(func() -> bool: return kit.main.game != null and kit.main.game.setup == setup and kit.main.game.phase == 3)
		var game: Node = kit.main.game
		game.bots.clear()
		await kit.seconds(3.2)
		for turn in 3:
			var who: Node = game.fighters[[0, 1, 3][turn]]
			if way == &"crown":
				game.mode.crown.pop_off(Vector3.ZERO)
				game.mode._give(who)
			else:
				game.mode.bombs[0].pass_to(who)
				game.mode.bombs[0].left = [9.0, 4.0, 1.2][turn]
			await kit.seconds(0.7)
			kit.main.view.set_process(false)
			kit.main.view.look_at_from_position(who.center() + Vector3(0.6, 1.4, 3.6), who.center() + Vector3.UP * (0.5 if way == &"crown" else 1.2))
			kit.main.view.reset_physics_interpolation()
			await kit.frames(4)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("res://shots/toys/%s_%d.jpg" % [way, turn], 0.9)
		kit.main.go(&"home")
		await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	quit()
