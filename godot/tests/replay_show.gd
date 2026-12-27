extends SceneTree
## The blow that wins a match is shown again: the picture shows what happened, and the live match
## behind it is not touched. Any button ends it.

const PLAYING := 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "replay")
	await kit.open_game()
	var main: Node = kit.main
	var level := &"ruins"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			level = StringName(arg.trim_prefix("level="))
	var place: int = load("res://front/match/match_setup.gd").level_named(level)
	await kit.fight([0, 1], [2, 3], {wins = 2, arena = place})
	for go in 2:
		var show: Node = main._replay_show
		var game: Node = main.game
		await kit.seconds(1.0)
		await _knock_everybody_off(kit, game)
		kit.check(await kit.until(func() -> bool: return game.phase == 4, 6.0), "the round ends")
		if go == 0:
			print("  an ordinary round scored ", show.moment.points if show.moment else -1.0)
			show._wanted = show.moment != null
		var wins: Array = game.wins.duplicate()
		kit.check(show.moment != null and show.moment.victim == game.fighters.find(game.fallen[-1]), "it knows who went")
		kit.check(await kit.until(func() -> bool: return show.state == PLAYING, 4.0), "the replay starts")
		kit.check(not main.view.current, "its own camera films it")
		var before := _bodies(game)
		var truth: Vector3 = show.tape.middle(show.moment.victim, show.moment.at)
		var close := INF
		var frames := 0
		var nearest_pose := INF
		var skin: Node3D = game.fighters[show.moment.victim].skin
		# As if the winner had been behind a wall when the curtain fell.
		main._markers._covered[game.fighters[0]] = 1.0
		var ghosts := 0
		while show.state == PLAYING and frames < 400:
			await process_frame
			frames += 1
			ghosts += int(main._markers._on.get(game.fighters[0], false))
			nearest_pose = minf(nearest_pose, (skin.skeleton.global_transform * skin.skeleton.get_bone_global_pose(skin.skeleton.find_bone("chest"))).origin.distance_to(truth))
			close = minf(close, show._camera.global_position.distance_to(show.tape.middle(show.moment.victim, show._at)))
			if go == 0 and frames == 50:
				await kit.pad(JOY_BUTTON_X)
		print("  ", frames, " frames, seen ", show.shot.clear, ", never nearer than ", snappedf(close, 0.1), " m, tape costs ", snappedf(show.tape.cost, 0.1), " us, ", show.tape.tracks.size(), " moving parts")
		kit.check(frames < 60 if go == 0 else frames > 120 and frames < 270, "a button ends it" if go == 0 else "it lasts two to four and a half seconds")
		kit.check(nearest_pose < 0.35, "the victim is where the blow landed (%.2f m)" % nearest_pose)
		kit.check(ghosts <= 1, "nobody shines through the walls (%d frames)" % ghosts)
		kit.check(_same(before, _bodies(game)), "no body moved")
		kit.check(game.wins == wins, "the score did not change")
		if go == 0:
			kit.check(await kit.until(func() -> bool: return game.phase == 3 and game.round_number == 2, 5.0), "the next round starts")
			kit.check(main.view.current and main.hud.visible and Engine.time_scale == 1.0, "the fight has its camera, words and time back")
			kit.check(PhysicsServer3D.get_process_info(PhysicsServer3D.INFO_ACTIVE_OBJECTS) >= 0 and _all_restored(game), "nobody is left parked")
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 8.0), "then the podium")
	await kit.seconds(1.5)
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return main.place == 1 and main.game.phase == 3, 9.0), "and a rematch starts")
	var spot: Vector3 = main.game.fighters[0].center()
	kit.axis(JOY_AXIS_LEFT_X, 1.0, 0)
	await kit.seconds(0.5)
	kit.axis(JOY_AXIS_LEFT_X, 0.0, 0)
	kit.check(main.game.fighters[0].center().distance_to(spot) > 0.5, "with everybody able to move")
	main.go(&"home")
	await kit.seconds(1.5)
	kit.check(Engine.time_scale == 1.0, "and time runs normally at home")
	await kit.finish()


func _knock_everybody_off(kit: RefCounted, game: Node) -> void:
	for index in [3, 2]:
		game.fighters[index].fall_out()
		await kit.seconds(1.3)
	var hitter: Node3D = game.fighters[0]
	var victim: Node3D = game.fighters[1]
	# Out past the edge, so one blow is enough.
	var area: AABB = game.arena.focus()
	victim.spawn(Vector3(area.end.x + 1.5, area.end.y - 1.0, area.get_center().z), 0.0)
	await kit.frames(6)
	victim.take_hit(hitter, &"haymaker", 14.0, victim.center(), Vector3(1, 0.3, 0.1).normalized())


func _bodies(game: Node) -> Array:
	var out := []
	for body: RigidBody3D in game.find_children("*", "RigidBody3D", true, false):
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state and body.collision_layer != 0:
			out.append([body.name, state.transform, state.linear_velocity, body.global_transform])
	return out


func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size() or a.is_empty():
		return false
	for index in a.size():
		if a[index] != b[index]:
			print("  differs: ", a[index], b[index])
			return false
	return true


func _all_restored(game: Node) -> bool:
	for body: CollisionObject3D in game.find_children("*", "CollisionObject3D", true, false):
		if body.disable_mode != CollisionObject3D.DISABLE_MODE_REMOVE or not body.can_process():
			return false
	return true
