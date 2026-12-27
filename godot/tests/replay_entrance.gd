extends SceneTree
## A match opens with a sweep that ends exactly on the fight camera, with everybody on their feet and in
## good time, and any button cuts it short. -- [level=wind]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "entrance")
	await kit.open_game()
	var main: Node = kit.main
	var level := &"ruins"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			level = StringName(arg.trim_prefix("level="))
	var full := 0.0
	for hurried in [false, true]:
		var setup: RefCounted = load("res://front/match/match_setup.gd").new()
		setup.people.assign([0, 1])
		setup.bots.assign([2, 3, 4, 5, 6, 7])
		setup.arena = setup.level_named(level)
		for seat in 2:
			if main.players.seats[seat] == null:
				main.players.sit(seat, main.players.call(&"_pad", seat))
		var before: Node = main.game
		main.start_match(setup)
		await kit.until(func() -> bool: return main.game != null and main.game != before and main.game.phase == 1)
		var game: Node = main.game
		kit.check(game.entrance.is_sweeping(), "it opens with a sweep")
		var homes := {}
		for fighter: Node3D in game.entrance.spots:
			homes[fighter] = game.entrance.spots[fighter].origin
		kit.check(homes.size() == 8, "with everybody on the way")
		var frames := 0
		var last: Transform3D = main.view.global_transform
		var top := 0.0
		var was_sweeping := true
		var seam := 0.0
		while game.phase != 3 and frames < 600:
			await process_frame
			frames += 1
			var now: Transform3D = main.view.global_transform
			var moved := now.origin.distance_to(last.origin)
			if frames > 2:
				top = maxf(top, moved)
			if was_sweeping and not game.entrance.is_sweeping():
				seam = moved
			was_sweeping = game.entrance.is_sweeping()
			last = now
			if hurried and frames == 40:
				# Not the button for yes: any will do.
				await kit.pad(JOY_BUTTON_X)
				frames += 6
				last = main.view.global_transform
		var took := frames / 60.0
		print("  %s: %.2f s, fastest %.2f m a frame, %.3f m where the shots meet" % ["hurried" if hurried else "whole", took, top, seam])
		kit.check(seam < 0.2, "and ends where the fight is filmed from")
		if hurried:
			kit.check(took < full - 0.4, "a button cuts it short")
		else:
			full = took
			kit.check(took < 3.6, "in three and a half seconds")
			kit.check(top < 1.6, "without a jump")
		var astray := 0
		for fighter: Node3D in homes:
			var gap: Vector3 = fighter.global_position - homes[fighter]
			if Vector2(gap.x, gap.z).length() > 0.7 or absf(gap.y) > 1.6 or not fighter.skin.visible:
				astray += 1
		kit.check(astray == 0, "everybody stands where they should")
		main.go(&"home")
		await kit.until(func() -> bool: return main.game == null and not main.wipe.busy, 6.0)
	await kit.finish()
