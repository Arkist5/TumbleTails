extends SceneTree
## Controllers go away in the middle of a fight and come back, or somebody else takes over.

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "unplug")
	await kit.open_game()
	main = kit.main
	kit.check(await kit.fight([0, 1], [2, 3]), "the fight starts")
	await _plug(1, false)
	kit.check(paused and kit.page() == "lost", "unplugging pauses the fight")
	var clock: float = main.game.clock
	await kit.seconds(0.5)
	kit.check(main.game.clock == clock, "and nothing moves")
	await _plug(1, true)
	kit.check(paused and kit.page() == "pause", "plugging back in waits on the pause menu")
	await kit.pad(JOY_BUTTON_A, 1)
	kit.check(not paused and kit.page() == "", "and carries on when they are ready")

	await _plug(1, false)
	await kit.pad(JOY_BUTTON_A, 4)
	kit.check(not paused and main.players.seats[1].index == 4, "another controller can take the seat")
	await _plug(4, false)
	await kit.key(KEY_SPACE)
	kit.check(not paused and main.players.seats[1] == main.players.halves[0], "so can the keyboard")

	main.players.sit(1, main.players.pads[1])
	await _plug(1, true)
	await _plug(0, false)
	await _plug(1, false)
	await _plug(1, true)
	await kit.pad(JOY_BUTTON_B, 1)
	kit.check(paused and kit.page() == "lost" and main.page.seat == 0, "with both gone, one coming back is not enough")
	# It does not listen to a thumb that is still hammering.
	await kit.seconds(1.2)
	await kit.pad(JOY_BUTTON_B, 1)
	kit.check(not paused and main.game.fighters[0].is_bot, "player 2 can let a bot take over")
	kit.check(main.game.bots.size() == 3, "and it has a brain")
	await kit.finish()


func _plug(id: int, there: bool) -> void:
	Input.joy_connection_changed.emit(id, there)
	await kit.frames(4)
