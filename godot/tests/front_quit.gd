extends SceneTree
## Check the shipped close path. "menu" quits from the title, otherwise the
## window is closed in a paused match with two players and active audio.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "front_quit")
	await kit.open_game()
	if OS.get_cmdline_user_args().has("menu"):
		await kit.frames(53)
		kit.main.go(&"quit")
	else:
		if not await kit.fight([0, 1], [3, 7, 10], {wins = 2}, true):
			kit.check(false, "could not reach the fight")
			await kit.finish()
			return
		await kit.frames(25)
		kit.main.pause()
		kit.main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var ref: WeakRef = weakref(kit.main)
	await kit.frames(2)
	kit.check(ref.get_ref() == null, "the stage and audio players have left before quit")
	if kit.failures:
		quit(1)
		return
	print("front_quit: passed")
	await kit.frames(240)
	printerr("the game window never closed")
	quit(1)
