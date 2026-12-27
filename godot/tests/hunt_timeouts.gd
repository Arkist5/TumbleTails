extends SceneTree
## Pausing at awkward moments: both at once, over somebody's hammering thumbs, in a replay, behind the
## curtain, right after a bomb, and by looking at another window.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_timeouts.gd

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "hunt_timeouts")
	await kit.open_game()
	main = kit.main
	kit.check(await kit.fight([0, 1], [2, 3], {wins = 2, toys = false}), "a fight")
	await _thumbs()
	await _bomb()
	await _window()
	await _replay()
	await kit.finish()


func _paused() -> bool:
	return paused and kit.page() == "pause"


func _fighting() -> bool:
	return await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy and not paused, 20.0)


func _thumbs() -> void:
	kit.pad_state(JOY_BUTTON_START, true, 0)
	kit.pad_state(JOY_BUTTON_START, true, 1)
	await kit.frames(3)
	kit.pad_state(JOY_BUTTON_START, false, 0)
	kit.pad_state(JOY_BUTTON_START, false, 1)
	await kit.frames(3)
	kit.check(_paused(), "both press Start at once: it pauses")
	await kit.pad(JOY_BUTTON_START, 0)
	kit.check(not paused, "Start again carries on")
	await kit.pad(JOY_BUTTON_START, 0)
	for press in 3:
		await kit.pad(JOY_BUTTON_A, 1)
		await kit.pad(JOY_BUTTON_B, 1)
	kit.check(_paused(), "the other one still hammering kick and headbutt does not end the time out")
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_A, 1)
	kit.check(not paused, "a moment later either of them can")


## Out in sudden death, and "Start over" before the puff.
func _bomb() -> void:
	var game: Node = main.game
	game.put_out(game.fighters[0])
	await kit.frames(6)
	await kit.pad(JOY_BUTTON_START, 1)
	main.go(&"restart")
	await kit.until(func() -> bool: return not main.wipe.busy, 6.0)
	await kit.seconds(1.4)
	kit.check(game.round_number == 1 and not game.fallen.has(game.fighters[0]) and game.fighters[0].state != 6, "starting over does not carry the old knock-out into the new match")
	await _fighting()
	kit.check(game.living().size() == 4, "all four are in")


func _window() -> void:
	main.pause_when_away = true
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await kit.frames(3)
	kit.check(_paused(), "looking at another window pauses")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await kit.pad(JOY_BUTTON_START, 0)
	kit.check(not paused, "back again")
	# And behind the curtain.
	await kit.pad(JOY_BUTTON_START, 0)
	main.go(&"restart")
	await kit.frames(5)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await kit.until(func() -> bool: return not main.wipe.busy, 6.0)
	await kit.frames(5)
	kit.check(_paused(), "a match that starts while nobody looks waits")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_START, 0)
	kit.check(await _fighting(), "until they are back")


func _replay() -> void:
	var show: Node = main._replay_show
	var game: Node = main.game
	game.mode.too_soon = 0.0
	if not await _until_replay(show):
		kit.check(false, "a replay to interrupt")
		return
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await kit.until(func() -> bool: return paused, 8.0)
	kit.check(_paused(), "away during a replay: the next round waits")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_START, 0)
	kit.check(await _fighting(), "and carries on")
	main.pause_when_away = false

	# A controller lost in the middle of a replay, then "Start over" from there.
	if not await _until_replay(show):
		kit.check(false, "another replay")
		return
	Input.joy_connection_changed.emit(1, false)
	await kit.frames(4)
	kit.check(paused and kit.page() == "lost", "a controller lost during a replay")
	Input.joy_connection_changed.emit(1, true)
	await kit.frames(4)
	main.go(&"restart")
	await kit.until(func() -> bool: return not main.wipe.busy, 6.0)
	kit.check(show.state == 0 and main.hud.visible and main.view.current, "starting over puts the replay away")
	kit.check(await _fighting() and game.round_number == 1, "and the match starts")
	kit.check(await _falls(game), "with bodies that move")


func _falls(game: Node) -> bool:
	var fighter: Node3D = game.fighters[2]
	fighter.spawn(fighter.global_position + Vector3.UP * 3.0, 0.0)
	var high: float = fighter.center().y
	await kit.seconds(0.4)
	return fighter.center().y < high - 0.5


## Somebody drop-kicks everybody off until it is worth a replay.
func _until_replay(show: Node) -> bool:
	var game: Node = main.game
	for attempt in 6:
		if not await _fighting():
			return false
		game.wins.fill(0)
		await kit.seconds(1.2)
		for victim: Node3D in game.fighters.slice(2):
			victim.fall_out()
		await kit.frames(3)
		if game.phase != 3:
			continue
		var one: Node3D = game.fighters[0]
		var two: Node3D = game.fighters[1]
		var edge: AABB = game.arena.focus()
		two.spawn(Vector3(edge.end.x + 3.0, edge.position.y + 3.0, edge.get_center().z), 0.0)
		await kit.frames(3)
		two.take_hit(one, &"dropkick", 16.0, two.center(), Vector3(1, 0.5, 0).normalized())
		show._last_shown_round = -9
		if await kit.until(func() -> bool: return show.state == 2, 8.0):
			return true
	return false
