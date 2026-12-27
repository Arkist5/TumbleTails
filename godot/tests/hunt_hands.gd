extends SceneTree
## A round ends while somebody holds a toy, a person, the crown or a bomb, or both fall in the same tick. The
## next round starts with empty paws, and so does a rematch.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_hands.gd

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "hunt_hands")
	await kit.open_game()
	main = kit.main
	await _toys()
	await _people()
	await _crown()
	await _bomb()
	await _together()
	await _early()
	await kit.finish()


func _home() -> void:
	main.go(&"home")
	await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy, 6.0)


func _next(round_number: int) -> bool:
	return await kit.until(func() -> bool: return main.game.phase == 3 and main.game.round_number == round_number and not main.wipe.busy, 25.0)


func _is_empty(what: String) -> void:
	var bad := []
	for fighter: Node in main.game.fighters:
		if fighter.hand.toy or fighter.hand.trap or fighter.hand.creamed > 0.0 or fighter.holding() or fighter.held_by():
			bad.append("P%d holds or is held" % (fighter.seat + 1))
		if fighter.is_limp() or not fighter.visible or not fighter.skin.visible or fighter.state != 0:
			bad.append("P%d state %d" % [fighter.seat + 1, fighter.state])
	kit.check(bad.is_empty(), "%s %s" % [what, bad])


func _toys() -> void:
	await kit.fight([0, 1], [2, 3], {wins = 3, toys = true})
	var game: Node = main.game
	var toy_script: GDScript = load("res://toys/toy.gd")
	var drops: Node = game.find_children("*", "ToyDrops", true, false)[0]
	var number := 1
	for kind: StringName in toy_script.KINDS:
		var toy: Node = drops.send(kind, game.fighters[0].global_position)
		game.fighters[0].hand.take(toy)
		# In the middle of using it.
		await kit.pad(JOY_BUTTON_X)
		await kit.frames(randi_range(0, 10))
		game.finish_round(null)
		number += 1
		if not await _next(number):
			kit.check(false, "round %d after the %s starts" % [number, kind])
			break
		_is_empty("a round after one that ended with the %s in use" % kind)
	kit.check(toy_script.all.size() <= 2, "no toys left over: %d" % toy_script.all.size())
	await _home()


func _people() -> void:
	await kit.fight([0, 1], [2, 3], {wins = 3, toys = false})
	var game: Node = main.game
	var a: Node = game.fighters[0]
	var b: Node = game.fighters[1]
	b.spawn(a.global_position + a.forward() * 0.8, a.facing + PI)
	b.hurt.thrown(null, Vector3.UP * 0.5, Vector3.ZERO, 6.0)
	kit.pad_state(JOY_BUTTON_B, true)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await kit.until(func() -> bool: return a.holding() == b, 4.0)
	if a.holding() != b:
		a.grip.part = 0
		a.grip._latch(b)
	kit.check(a.holding() == b, "one holds the other")
	await kit.seconds(0.5)
	game.finish_round(a)
	kit.check(await _next(2), "the round after it")
	kit.pad_state(JOY_BUTTON_B, false)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_is_empty("paws are empty again")
	# Out while holding, and out while held.
	b.spawn(a.global_position + a.forward() * 0.8, a.facing + PI)
	a.grip.part = 0
	a.grip._latch(b)
	await kit.frames(5)
	a.fall_out()
	await kit.frames(3)
	kit.check(b.held_by() == null, "whoever falls lets go")
	b.fall_out()
	game.finish_round(null)
	kit.check(await _next(3), "and the round after that")
	_is_empty("paws are empty")
	await _home()


func _crown() -> void:
	await kit.fight([0, 1], [2, 3], {wins = 1, mode = &"crown", toys = false})
	var game: Node = main.game
	game.mode._give(game.fighters[0])
	await kit.seconds(0.5)
	game.finish_round(game.fighters[0])
	kit.check(await kit.until(func() -> bool: return kit.page() == "results" and not main.wipe.busy, 15.0), "the crown's match ends")
	main.go(&"rematch")
	kit.check(await _next(1), "rematch")
	kit.check(game.mode.crown.wearer == null and game.mode.score(0) == 0.0, "nobody starts with the crown on")
	# The king is swapped for a bot, falls, and time runs out in the same moment.
	game.mode._give(game.fighters[1])
	game.hand_to_bot(1)
	game.clock = 0.01
	game.fighters[1].fall_out()
	kit.check(await kit.until(func() -> bool: return game.phase >= 4, 3.0), "time runs out as the king falls")
	await _home()


func _bomb() -> void:
	await kit.fight([0, 1], [], {wins = 2, mode = &"tick", toys = false})
	var game: Node = main.game
	kit.check(await kit.until(func() -> bool: return game.mode.bombs.size() == 1 and game.mode.bombs[0].landing <= 0.0, 6.0), "a bomb")
	var carrier: Node = game.mode.bombs[0].carrier
	var other: Node = game.fighters[1 - carrier.seat]
	# It goes off just as the other one falls.
	game.mode.bombs[0].left = 0.01
	other.fall_out()
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 4.0), "the bomb goes off as the other falls: the round ends")
	kit.check(await _next(2), "and the next one starts")
	kit.check(game.mode.bombs.is_empty() and game.fallen.is_empty(), "without an old bomb")
	_is_empty("everybody is back")
	await _home()


func _together() -> void:
	for mode: StringName in [&"stand", &"tick"]:
		for teams: bool in [false, true]:
			await kit.fight([0, 1], [] if not teams else [2], {wins = 2, mode = mode, teams = teams, toys = false})
			var game: Node = main.game
			for fighter: Node in game.fighters:
				fighter.fall_out()
			var over: bool = await kit.until(func() -> bool: return game.phase == 4, 4.0)
			kit.check(over and game.top_wins() == 0, "%s, teams %s: all out in the same tick is a draw" % [mode, teams])
			kit.check(await _next(2), "and there is another round")
			_is_empty("with everybody in it")
			await _home()


## Somebody is gone before the fight has begun.
func _early() -> void:
	await kit.fight([0, 1], [], {wins = 3, toys = false})
	var game: Node = main.game
	game.finish_round(game.fighters[0])
	kit.check(await kit.until(func() -> bool: return game.phase == 2 and game.round_number == 2, 25.0), "counting down")
	game.fighters[1].fall_out()
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 6.0) and game.wins[0] == 2, "whoever falls in the countdown does not leave the other one alone for the whole round")
	kit.check(await _next(3), "and the next round has them both")
	_is_empty("on their feet")
	await _home()
