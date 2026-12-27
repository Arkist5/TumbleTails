extends SceneTree
## Falling in the first seconds of a round is forgiven once: the animal drops back in and the round
## goes on, even with only two in it. A second fall, or a later one, counts.
## godot --headless --fixed-fps 60 --path godot -s tests/front_too_soon.gd

var kit: RefCounted
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "too_soon")
	await kit.open_game()
	# Two animals, nobody else: the round must not end while one is on the way back.
	await kit.fight([0, 1], [], {wins = 3, too_soon = 9.0})
	game = kit.main.game
	var one: Node = game.fighters[0]
	var two: Node = game.fighters[1]
	await kit.seconds(0.5)
	_drop(one)
	await kit.until(func() -> bool: return game.fallen.has(one), 6.0)
	kit.check(game.spared.has(one) and game.waiting.has(one), "an early fall is forgiven")
	await kit.frames(10)
	kit.check(game.phase == 3, "the round goes on while one of two is on the way back")
	await kit.until(func() -> bool: return not game.fallen.has(one), 4.0)
	kit.check(not game.fallen.has(one) and one.visible and game.arena.map.is_floor(one.global_position + Vector3.UP * 0.3), "back on the floor, at %s" % one.global_position)
	await kit.seconds(1.5)
	_drop(one)
	await kit.until(func() -> bool: return game.phase != 3, 6.0)
	kit.check(game.phase != 3 and game.wins[1] == 1, "a second fall counts, and wins it for the other")
	await kit.until(func() -> bool: return game.phase == 3, 12.0)
	kit.check(game.spared.is_empty(), "a new round forgives again")
	# Both at once: both come back.
	_drop(one)
	_drop(two)
	await kit.until(func() -> bool: return game.fallen.size() == 2, 6.0)
	await kit.until(func() -> bool: return game.fallen.is_empty(), 6.0)
	kit.check(game.phase == 3 and game.fallen.is_empty(), "both fell, both are back")
	# Later on it counts at once.
	game.spared.clear()
	game.clock = game.mode.round_time - 12.0
	_drop(two)
	await kit.until(func() -> bool: return game.phase != 3, 6.0)
	kit.check(game.wins[0] == 1, "after the opening seconds a fall is a fall")
	await kit.finish()


func _drop(who: Node) -> void:
	who.spawn(Vector3(0, -3.0, 40.0), 0.0)
