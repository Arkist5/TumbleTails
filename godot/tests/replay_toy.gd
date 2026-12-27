extends SceneTree
## Toys are swept away when a round is decided, but the replay still shows the one that did it.

const PLAYING := 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "replay_toy")
	await kit.open_game()
	await kit.fight([0, 1], [2], {wins = 1})
	var main: Node = kit.main
	var game: Node = main.game
	var show: Node = main._replay_show
	game.bots.clear()
	await kit.seconds(9.5)
	game.fighters[2].fall_out()
	await kit.seconds(1.5)
	var hitter: Node3D = game.fighters[0]
	var victim: Node3D = game.fighters[1]
	hitter.spawn(game.arena.spawn_points()[0].origin, 0.0)
	await kit.frames(10)
	var toy: Node3D = load("res://toys/toy.gd").make(&"mallet")
	toy.position = hitter.center()
	game.add_child(toy)
	hitter.hand.take(toy)
	await kit.seconds(1.0)
	kit.check(hitter.hand.toy == toy, "somebody has the mallet")
	var area: AABB = game.arena.focus()
	victim.spawn(Vector3(area.end.x + 1.5, area.end.y - 1.0, area.get_center().z), 0.0)
	await kit.frames(6)
	victim.take_hit(hitter, &"toy_mallet", 14.0, victim.center(), Vector3(1, 0.3, 0.1).normalized())
	kit.check(await kit.until(func() -> bool: return show.state == PLAYING, 8.0), "the replay starts")
	kit.check(not is_instance_valid(toy), "the real one is gone by then")
	await kit.frames(20)
	var near := 0
	for copy: MeshInstance3D in show._toys.get_children():
		if copy.visible and copy.mesh and copy.material_override and copy.global_position.distance_to(hitter.skin.global_position) < 2.2:
			near += 1
	kit.check(near >= 2, "a copy of all its parts is in the same paw (%d)" % near)
	await kit.until(func() -> bool: return show.state != PLAYING, 6.0)
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 8.0), "then the podium")
	await kit.frames(3)
	kit.check(not is_instance_valid(show) or show._toys.get_child_count() == 0, "and nothing is left over")
	await kit.finish()
