extends SceneTree
## Tick-Tock Tail: the bomb finds a tail, a hit or a grab passes it on, nobody gives it straight back, it
## never leaves with somebody who falls, and its carrier is out when it goes off.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "tick")
	await kit.open_game()
	var main: Node = kit.main
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people.assign([0, 1])
	setup.bots.assign([3])
	setup.wins = 1
	setup.mode = &"tick"
	main.start_match(setup)
	await kit.until(func() -> bool: return main.game != null and main.game.phase == 3)
	var game: Node = main.game
	var mode: Node = game.mode
	mode.too_soon = 0.0
	game.bots.clear()
	kit.check(mode.bombs.is_empty(), "no bomb before the fight has begun")
	kit.check(await kit.until(func() -> bool: return mode.bombs.size() == 1, 5.0), "one comes")
	var bomb: Node = mode.bombs[0]
	await kit.seconds(1.4)
	kit.check(bomb.landing <= 0.0 and bomb.left < bomb.total, "and ticks once it is tied on")
	var ada: Node = bomb.carrier
	var ben: Node = game.fighters[(ada.seat + 1) % 3]
	var cat: Node = game.fighters[(ada.seat + 2) % 3]
	var aim := Vector3.FORWARD
	ben.take_hit(cat, &"punch", 3.0, ben.center(), aim)
	kit.check(bomb.carrier == ada, "other people's fights do not move it")
	ben.take_hit(ada, &"punch", 3.0, ben.center(), aim)
	kit.check(bomb.carrier == ben, "a hit passes it on")
	ada.take_hit(ben, &"punch", 3.0, ada.center(), aim)
	kit.check(bomb.carrier == ben, "but not straight back")
	bomb.left = 0.4
	await kit.seconds(0.1)
	root.get_node("Bus").grabbed.emit(ben, cat)
	kit.check(bomb.carrier == cat and bomb.left > 1.0, "a grab passes it too, with a moment to breathe: %.2f" % bomb.left)
	cat.fall_out()
	await kit.frames(3)
	kit.check(bomb.carrier != cat and bomb.left > 4.0 and game.phase == 3, "whoever falls leaves it behind")
	var last: Node = bomb.carrier
	var other: Node = ada if last == ben else ben
	bomb.left = 0.1
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 2.0), "it goes off")
	kit.check(game.fallen.has(last) and game.winner == other, "its carrier is out and the other one wins")
	await kit.seconds(1.4)
	kit.check(not last.visible or last.state == 5, "and gone with a puff")
	main.go(&"home")
	await kit.until(func() -> bool: return main.game == null and not main.wipe.busy, 6.0)
	await kit.finish()
