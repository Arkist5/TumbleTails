extends SceneTree
## A railing saves whoever is thrown into it, once. The next one goes through, a new round mends
## it, and nobody can knock one down by walking into it.
## godot --headless --fixed-fps 60 --path godot -s tests/bots_railings.gd [-- level=wind]

var kit: RefCounted
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var levels := ["ruins", "earth", "wind", "fire", "water", "gravity"]
	for arg in OS.get_cmdline_user_args():
		levels = [arg.trim_prefix("level=")]
	kit = load("res://tests/front_kit.gd").new(self, "railings_" + "_".join(levels))
	await kit.open_game()
	for level: String in levels:
		await _level(level)
	await kit.finish()


func _clear(arena: Node, one: RefCounted) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	var look := PhysicsShapeQueryParameters3D.new()
	look.shape = ball
	look.collision_mask = 0xffff
	var middle: Vector2 = (one.from + one.to) / 2.0
	for back: float in [0.7, 1.2, 1.8]:
		var at: Vector2 = middle - one.out * back
		look.transform.origin = Vector3(at.x, one.low + 0.75, at.y)
		if not arena.get_world_3d().direct_space_state.intersect_shape(look, 1).is_empty():
			return false
	# Nor a kerb: in Ember some rims have one, and it stops whoever slides.
	var from := Vector3(middle.x - one.out.x * 1.5, one.low + 0.2, middle.y - one.out.y * 1.5)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3(one.out.x, 0, one.out.y) * 5.0)
	ray.exclude = [one.body.get_rid()]
	return arena.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _level(level: String) -> void:
	await kit.fight([], [0, 1], {wins = 9, arena = load("res://front/match/match_setup.gd").level_named(StringName(level))})
	game = kit.main.game
	game.bots.clear()
	var arena: Node = game.arena
	var rails: Node = arena.railings
	kit.check(rails.spans.size() >= 5, "%s has railings: %d" % [level, rails.spans.size()])
	var astray := 0
	for one: RefCounted in rails.spans:
		var middle: Vector2 = (one.from + one.to) / 2.0
		var spot := Vector3(middle.x, one.low + 0.1, middle.y)
		var inside := spot - Vector3(one.out.x, 0, one.out.y) * 0.2
		var outside := spot + Vector3(one.out.x, 0, one.out.y) * 1.0
		astray += 0 if arena.map.is_floor(inside) and not arena.map.is_floor(outside) else 1
	kit.check(astray == 0, "every one stands on the rim, nothing beyond it (%d astray)" % astray)
	var who: Node = game.fighters[0]
	game.fighters[1].spawn(arena.spawn_points()[1].origin, 0.0)
	# The middle one, or the next with nothing standing in front of it.
	var one: RefCounted = null
	for step in rails.spans.size():
		one = rails.spans[(rails.spans.size() / 2 + step) % rails.spans.size()]
		if _clear(arena, one):
			break
	var bench := Vector3((one.from.x + one.to.x) / 2.0 - one.out.x * 1.5, one.low + 0.1, (one.from.y + one.to.y) / 2.0 - one.out.y * 1.5)
	var way := Vector3(one.out.x, 0, one.out.y)
	# Walk into it for a second and a half.
	who.spawn(bench, atan2(way.x, way.z))
	for tick in 90:
		who.intent.move = Vector2(way.x, way.z)
		await process_frame
	who.intent.move = Vector2.ZERO
	kit.check(one.left == 2 and arena.map.is_floor(who.global_position + Vector3.UP * 0.2), "%s: it stops somebody walking" % level)
	who.spawn(bench, atan2(way.x, way.z))
	await kit.frames(6)
	who.hurt.thrown(null, way * 7.0 + Vector3.UP * 1.2, Vector3.ZERO, 2.0)
	await kit.frames(40)
	kit.check(one.left == 1 and who.center().y > one.low - 0.6 and not game.fallen.has(who), "%s: it saves the first one (left %d)" % [level, one.left])
	who.spawn(bench, atan2(way.x, way.z))
	await kit.frames(20)
	who.hurt.thrown(null, way * 7.0 + Vector3.UP * 1.2, Vector3.ZERO, 2.0)
	await kit.frames(50)
	var out: float = (who.center() - bench).dot(way)
	kit.check(one.left == 0 and out > 1.2, "%s: the second one goes through (left %d, %.1f m)" % [level, one.left, out])
	arena.reset()
	await kit.frames(3)
	kit.check(rails.spans.all(func(a: RefCounted) -> bool: return a.left == 2 and not a.shape.disabled and a.art.visible), "%s: a new round mends them all" % level)
	kit.main.leave_match() if kit.main.has_method("leave_match") else kit.main.call(&"_end_match")
	await kit.frames(10)
