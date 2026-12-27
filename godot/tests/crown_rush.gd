extends SceneTree
## Crown Rush: the crown comes down, sits on whoever takes it, flies off in a knock-out, comes back when it
## is lost, and twenty seconds of it win the round. Bots play it in mode_bots.gd.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "crown")
	await kit.open_game()
	var main: Node = kit.main
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people.assign([0, 1])
	setup.bots.assign([3, 4])
	setup.wins = 2
	setup.level = 0
	setup.mode = &"crown"
	main.start_match(setup)
	await kit.until(func() -> bool: return main.game != null and main.game.phase == 3)
	var game: Node = main.game
	var mode: Node = game.mode
	var crown: Node = mode.crown
	game.bots.clear()
	var ada: Node = game.fighters[0]
	var ben: Node = game.fighters[1]
	kit.check(crown.where == 0, "no crown before the fight has begun")
	kit.check(await kit.until(func() -> bool: return crown.where == 2, 5.0), "it comes down")
	kit.check(game.arena.is_safe(crown.global_position + Vector3.DOWN * 0.4, 0.5), "onto the floor")
	await kit.seconds(1.0)
	ada.spawn(crown.global_position + Vector3.UP * 0.2, 0.0)
	kit.check(await kit.until(func() -> bool: return crown.wearer == ada, 2.0), "whoever touches it wears it")
	await kit.seconds(1.0)
	kit.check(mode.held[0] > 0.8 and mode.held[0] < 1.4 and mode.held[1] == 0.0, "only the wearer's time counts: %.2f" % mode.held[0])
	kit.check(absf(mode.progress(0) - mode.held[0] / 20.0) < 0.01, "and shows under the portrait")
	ada.hurt.knock_out(2.0, ben)
	await kit.frames(3)
	kit.check(crown.wearer == null and crown.where == 2, "a knock-out sends it flying")
	var before: float = mode.held[0]
	await kit.seconds(0.5)
	kit.check(mode.held[0] == before, "and stops the clock")
	crown.global_position = Vector3(0, -60, 0)
	# Out of the way, or the next crown lands on this one.
	ada.spawn(game.arena.spawn_points()[2].origin, 0.0)
	kit.check(await kit.until(func() -> bool: return crown.where == 0, 1.0), "over the edge it is lost")
	kit.check(await kit.until(func() -> bool: return crown.where == 2, 6.0), "and comes down again")
	ben.fall_out()
	await kit.seconds(0.4)
	kit.check(game.phase == 3 and game.fallen.has(ben), "a fall does not end the round")
	kit.check(await kit.until(func() -> bool: return not game.fallen.has(ben) and ben.state == 0, 4.0), "and the fallen come back")
	await kit.seconds(1.4)
	ben.spawn(crown.global_position + Vector3.UP * 0.2, 0.0)
	await kit.until(func() -> bool: return crown.wearer == ben, 2.0)
	mode.held[1] = 19.0
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 3.0) and game.wins[1] == 1 and game.wins[0] == 0, "twenty seconds win the round")
	kit.check(await kit.until(func() -> bool: return game.phase == 3 and game.round_number == 2, 8.0), "the next round starts")
	kit.check(mode.held.max() == 0.0 and crown.wearer == null, "with a clean slate")
	await kit.finish()
