extends SceneTree
## Controllers that go away where nobody expects it: while choosing animals, in the closet, on the podium,
## behind the curtain, and what becomes of a seat that a bot took over.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_leavers.gd

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "hunt_leavers")
	await kit.open_game()
	main = kit.main
	await _lineup()
	await _podium()
	await _curtain()
	await _taken_over()
	await _party()
	await kit.finish()


func _plug(id: int, there: bool) -> void:
	Input.joy_connection_changed.emit(id, there)
	await kit.frames(4)


func _settled(page: String, limit := 9.0) -> bool:
	return await kit.until(func() -> bool: return kit.page() == page and not main.wipe.busy, limit)


func _fighting() -> bool:
	return await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy, 20.0)


func _end_match(best := 0) -> void:
	main.game.wins[best] = main.game.setup.wins - 1
	main.game.finish_round(main.game.fighters[best])
	await kit.until(func() -> bool: return kit.page() == "results" or kit.page() == "party" or kit.page() == "lost", 15.0)


func _lineup() -> void:
	await kit.pad(JOY_BUTTON_A)
	await _settled("lineup")
	var lineup: Node = main.page
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_Y, 1)
	kit.check(main.players.count() == 2 and lineup.picks[1].closet.is_open(), "player 2 is in the closet")
	await _plug(1, false)
	kit.check(not lineup.picks[1].closet.is_open() and main.players.seats[1] == null, "their controller dies: the closet shuts and the place is free")
	await kit.pad(JOY_BUTTON_A)
	kit.check(lineup.everyone_ready(), "player 1 does not have to wait for them")
	await kit.pad(JOY_BUTTON_A, 3)
	kit.check(main.players.seats[1] != null and main.players.seats[1].index == 3, "and they can join again with another one")
	await _plug(0, false)
	await _plug(3, false)
	await kit.key(KEY_SPACE)
	kit.check(main.players.seats[0] == main.players.halves[0], "both gone: the keyboard can take over")
	await kit.key(KEY_ESCAPE)
	kit.check(await _settled("home"), "and get back home")
	await _plug(0, true)
	await _plug(1, true)
	await _plug(3, true)


func _podium() -> void:
	kit.check(await kit.fight([0, 1], [2, 3], {wins = 1, toys = false}), "a fight")
	await _end_match()
	await _settled("results")
	await _plug(1, false)
	kit.check(not paused and kit.page() == "results", "losing a controller on the podium stops nothing")
	main.go(&"rematch")
	kit.check(await kit.until(func() -> bool: return kit.page() == "lost" and not main.wipe.busy, 6.0) and paused and main.page.seat == 1, "but the rematch waits for it")
	await _plug(1, true)
	await kit.pad(JOY_BUTTON_A, 1)
	kit.check(await _fighting() and not paused, "and goes on when it is back")


func _curtain() -> void:
	# In the third of a second while the curtain closes over a won match.
	main.game.wins[0] = main.game.setup.wins - 1
	main.game.finish_round(main.game.fighters[0])
	await kit.until(func() -> bool: return main.wipe.busy, 15.0)
	await _plug(1, false)
	kit.check(await _settled("results") and not paused, "a controller lost behind the closing curtain does not freeze the podium")
	await _plug(1, true)
	main.go(&"rematch")
	kit.check(await _fighting() and not paused, "rematch")
	# The same while a match starts over.
	await kit.pad(JOY_BUTTON_START)
	kit.check(kit.page() == "pause", "time out")
	main.go(&"restart")
	await kit.frames(3)
	await _plug(1, false)
	await kit.until(func() -> bool: return not main.wipe.busy, 5.0)
	kit.check(paused and kit.page() == "lost", "a controller lost while starting over is still noticed")
	await _plug(1, true)
	await kit.pad(JOY_BUTTON_A, 1)
	kit.check(await _fighting(), "and it goes on")


func _taken_over() -> void:
	# Somebody hammering headbutt must not give the other's seat away by accident.
	await _plug(0, false)
	await kit.pad(JOY_BUTTON_B, 1)
	await kit.pad(JOY_BUTTON_B, 1)
	kit.check(kit.page() == "lost" and not main.game.fighters[0].is_bot, "a thumb still hammering B does not hand player 1 to a bot")
	await _plug(0, true)
	await kit.pad(JOY_BUTTON_A, 0)
	kit.check(not paused, "player 1 is back")
	main.go(&"home")
	await _settled("home")

	var setup_options := {wins = 1, toys = false, surprise = true}
	kit.check(await kit.fight([0, 1], [2, 3], setup_options), "a match in a surprise place")
	await _plug(1, false)
	await kit.seconds(1.5)
	await kit.pad(JOY_BUTTON_B, 0)
	kit.check(main.game.fighters[1].is_bot and not paused, "player 2 went to bed: a bot takes over")
	await _end_match()
	await _settled("results")
	main.go(&"rematch")
	kit.check(await _fighting(), "rematch in the next place")
	kit.check(main.game.fighters[1].is_bot and main.game.bots.size() == 3 and not main.game.fighters[0].is_bot, "the bot still plays for player 2, nobody stands there like a statue")
	main.go(&"home")
	await _settled("home")


func _party() -> void:
	main.players.sit(0, main.players.call(&"_pad", 0))
	await _plug(1, true)
	main.players.sit(1, main.players.call(&"_pad", 1))
	load("res://front/app/settings.gd").lineup.bots = 2
	main.start_party([0, 1] as Array[int])
	kit.check(await _settled("party"), "a party of two")
	main.go(&"party_next")
	kit.check(await _fighting(), "the first game")
	await _plug(1, false)
	await kit.seconds(1.5)
	await kit.pad(JOY_BUTTON_B, 0)
	kit.check(main.game.fighters[1].is_bot, "player 2 leaves in the middle of it")
	main.game.winner = main.game.fighters[0]
	main.game.finished.emit()
	await _settled("party")
	main.go(&"party_next")
	kit.check(await _fighting(), "the next game starts")
	kit.check(main.game.fighters[1].is_bot and not paused, "with a bot in player 2's place")
