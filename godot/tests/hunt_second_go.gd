extends SceneTree
## Around "Too soon!": mashing kick while waiting to come back must not hand the round to the bots, and the
## slow motion of the last blow is kept for the real last blow. And one-match stickers count one match.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_second_go.gd

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "hunt_second_go")
	await kit.open_game()
	main = kit.main
	await _mashing()
	await _last_blow()
	await _naps()
	await kit.finish()


func _home() -> void:
	main.go(&"home")
	await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy, 6.0)


func _mashing() -> void:
	await kit.fight([0], [2, 3, 4], {too_soon = 9.0, toys = false})
	var game: Node = main.game
	await kit.seconds(1.0)
	game.fighters[0].fall_out()
	await kit.frames(2)
	kit.check(game.waiting.has(game.fighters[0]), "the only person falls too soon and gets another go")
	for press in 24:
		await kit.pad(JOY_BUTTON_A)
	kit.check(game.phase == 3 and game.round_number == 1 and not game.fallen.has(game.fighters[0]), "kicking away meanwhile does not end the round: back in")
	kit.check(not game.can_skip_bots(), "and nothing to skip while they play")
	game.spared.clear()
	game.mode.too_soon = 0.0
	game.fighters[0].fall_out()
	await kit.frames(4)
	kit.check(not game.can_skip_bots(), "out for good: the bots get a moment first")
	await kit.seconds(1.3)
	kit.check(game.phase != 3 or game.can_skip_bots(), "then the rest can be skipped")
	await _home()


func _last_blow() -> void:
	await kit.fight([0, 1], [], {too_soon = 9.0, toys = false})
	var game: Node = main.game
	var spotted := [0]
	game.final_blow.spotted.connect(func(_loser: Node, _by: Node) -> void: spotted[0] += 1)
	await kit.seconds(0.6)
	await _blow_off(game)
	await kit.until(func() -> bool: return game.waiting.is_empty() and game.fallen.is_empty(), 5.0)
	kit.check(spotted[0] == 0 and game.phase == 3, "no big finish for a fall that does not count")
	await _blow_off(game)
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 5.0), "the second fall ends the round")
	kit.check(spotted[0] == 1, "with its slow motion")
	await _home()


func _blow_off(game: Node) -> void:
	var area: AABB = game.arena.focus()
	var victim: Node3D = game.fighters[1]
	# Nobody can be hit right after coming back.
	victim.safe = 0.0
	victim.spawn(Vector3(area.end.x + 3.0, area.position.y + 3.0, area.get_center().z), 0.0)
	await kit.frames(2)
	victim.take_hit(game.fighters[0], &"dropkick", 16.0, victim.center(), Vector3(1, 0.4, 0).normalized())
	await kit.until(func() -> bool: return game.fallen.has(victim), 6.0)


func _naps() -> void:
	await kit.fight([0], [2, 3], {wins = 1, toys = false})
	var bus: Node = root.get_node("Bus")
	for go in 2:
		var game: Node = main.game
		for nap in 3:
			bus.knocked_out.emit(game.fighters[1], game.fighters[0], 1.0)
		await kit.frames(2)
		if go == 0:
			game.finish_round(game.fighters[0])
			await kit.until(func() -> bool: return kit.page() == "results" and not main.wipe.busy, 12.0)
			main.go(&"rematch")
			await kit.until(func() -> bool: return main.game.phase == 3 and not main.wipe.busy, 12.0)
	kit.check(not main.book.earned.has(&"sandman"), "three knock-outs in each of two matches are not five in one")
