extends SceneTree
## Nobody sits out: whoever is out sits on a cloud and throws things. Played with real buttons in the real game.

var kit: RefCounted
var game: Node
var hits: Array[Dictionary] = []
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FAIL  ", what)
	bad += int(not ok)


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "clouds")
	await kit.open_game()
	# One camera for everybody here. clouds_views checks each person's own view.
	load("res://front/app/settings.gd").lineup.camera = 1
	root.get_node("Bus").connect(&"hit", func(target: Node, by: Node, move: StringName, power: float, _p: Vector3, _d: Vector3) -> void:
		hits.append({on = target, by = by, move = move, power = power}))
	load("res://clouds/goody.gd").bots_bat = false
	await _alone_up_there()
	load("res://clouds/goody.gd").bots_bat = true
	await _next_round()
	await _bots_throw()
	await _modes()
	print("clouds_play: ", "FAILED %d" % bad if bad else "all good")
	quit(int(bad > 0))


func _rider(seat: int) -> Node:
	return game.clouds.riders[game.fighters[seat]]


func _goodies() -> Array:
	return load("res://clouds/goody.gd").all


func _alone_up_there() -> void:
	await kit.fight([0, 1], [3, 4, 5], {toys = false, wins = 3})
	game = kit.main.game
	check(kit.main.split == null, "Shared keeps one picture for both people")
	game.bots.clear()
	await kit.seconds(0.5)
	check(game.clouds.riders.values().all(func(rider: Node) -> bool: return not rider.visible), "nobody up there at first")
	var prey: Node = game.fighters[2]
	# Near P2, so that the camera has both in view: the ring stays inside the picture.
	var beside: Vector3 = game.fighters[1].global_position + _open_way(game.fighters[1]) * 2.6
	prey.spawn(beside + Vector3.UP * 0.1, 0.0)
	game.fighters[0].fall_out()
	await kit.seconds(0.5)
	check(not _rider(0).is_up(), "not at once")
	await kit.seconds(1.0)
	var me: Node = _rider(0)
	check(me.is_up(), "P1 has a cloud")
	check(kit.main.hud.coach._come[0] == 0.0, "no list of fighting moves beside it")
	var seen: Vector2 = root.get_camera_3d().unproject_position(me.global_position)
	check(root.get_visible_rect().grow(-20).has_point(seen), "in the picture, at %s" % seen)
	# The stick moves the ring.
	me.aim = game.arena.focus().get_center()
	var before: Vector3 = me.aim
	kit.axis(JOY_AXIS_LEFT_X, 1.0)
	await kit.seconds(0.2)
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	await kit.frames(2)
	check(me.aim.x > before.x + 1.0, "the ring went %.1f m to the right" % (me.aim.x - before.x))
	# Fish.
	hits.clear()
	me.aim = prey.global_position
	await kit.pad(JOY_BUTTON_X)
	check(me.aim.distance_to(prey.global_position) < 0.3, "the ring reaches it: %.2f" % me.aim.distance_to(prey.global_position))
	await kit.seconds(0.15)
	check(_goodies().size() == 1, "one fish under way")
	await kit.pad(JOY_BUTTON_X)
	check(me.thrown == 1, "the next one is not ready yet")
	await kit.seconds(1.0)
	check(hits.any(func(hit: Dictionary) -> bool: return hit.on == prey and hit.move == &"toy_fish"), "the fish slapped its mark")
	check(prey.last_hit_by == game.fighters[0], "and P1 gets the credit")
	check(me.hits == 1, "P1 knows it, too")
	# Peel.
	await kit.seconds(1.0)
	check(prey.state == 0, "the prey is on its feet")
	var way: Vector3 = _open_way(prey)
	me.aim = prey.global_position + way * 1.5
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await kit.frames(4)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await kit.seconds(1.4)
	check(_goodies().size() == 1 and _goodies()[0].kind == &"peel" and _goodies()[0].way == 1, "a peel lies there")
	prey.last_hit_by = null
	prey.intent.move = Vector2(way.x, way.z)
	var slipped: bool = await kit.until(func() -> bool: return prey.is_limp() or prey.state != 0, 2.5)
	prey.intent.move = Vector2.ZERO
	check(slipped and prey.last_hit_by == game.fighters[0], "stepping on it ends in the air")
	check(_goodies().is_empty() or _goodies().all(func(goody: Node) -> bool: return goody.is_queued_for_deletion()), "one peel, one slip")
	# Bomb.
	await kit.until(func() -> bool: return prey.state == 0, 6.0)
	hits.clear()
	me.aim = prey.global_position + way * 0.6
	await kit.until(func() -> bool: return me.can_throw(&"bomb"), 8.0)
	await kit.pad(JOY_BUTTON_B)
	await kit.seconds(1.4)
	check(_goodies().any(func(goody: Node) -> bool: return goody.kind == &"bomb" and not goody.is_in_group(&"no_grab")), "a bomb fizzes, and can be picked up")
	await kit.until(func() -> bool: return _goodies().is_empty(), 4.0)
	check(hits.any(func(hit: Dictionary) -> bool: return hit.on == prey and hit.power > 6.0), "and goes off: %s" % [hits.map(func(hit: Dictionary) -> String: return "%s %.1f" % [hit.move, hit.power])])
	# Back to sender.
	var two: Node = game.fighters[1]
	await kit.until(func() -> bool: return two.state == 0, 6.0)
	var sent := [0]
	game.clouds.returned.connect(func(_who: Node, _to: Node) -> void: sent[0] += 1)
	for attempt in 6:
		if sent[0]:
			break
		await kit.until(func() -> bool: return me.can_throw(&"fish") and two.state == 0, 5.0)
		me.aim = two.global_position + two.forward() * 0.35
		await kit.pad(JOY_BUTTON_X)
		# As a person would: seen coming, then swung at.
		await kit.until(func() -> bool: return _goodies().any(func(goody: Node) -> bool: return goody.way == 0 and goody.global_position.distance_to(two.center()) < 4.5 - attempt * 0.4), 1.5)
		await kit.pad(JOY_BUTTON_X, 1)
		await kit.seconds(0.9)
	check(sent[0] > 0, "P2 punched a fish out of the air")
	check(me.splatted > 0.0, "and it is on P1's face now")
	var count: int = me.thrown
	await kit.pad(JOY_BUTTON_X)
	check(me.thrown == count, "who cannot throw for a moment")
	await kit.seconds(3.3)
	check(me.splatted == 0.0, "but only for a moment")


## Somewhere with floor to walk to.
func _open_way(who: Node) -> Vector3:
	for index in 16:
		var way := Vector3.BACK.rotated(Vector3.UP, index * TAU / 16.0)
		if [0.5, 1.0, 1.5, 2.0, 3.0].all(func(far: float) -> bool: return game.arena.is_safe(who.global_position + way * far, 3.0)) and game.fighters.all(func(other: Node) -> bool: return other == who or other.global_position.distance_to(who.global_position + way * 1.5) > 1.6):
			return way
	return Vector3.BACK


func _next_round() -> void:
	var me: Node = _rider(0)
	me.aim = game.arena.focus().get_center()
	await kit.until(func() -> bool: return me.can_throw(&"peel"), 6.0)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await kit.frames(4)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await kit.seconds(1.3)
	for seat in [2, 3, 4]:
		game.fighters[seat].fall_out()
	await kit.until(func() -> bool: return game.phase > 3, 3.0)
	await kit.seconds(1.0)
	check(not _rider(0).visible, "the cloud leaves when the round is decided")
	check(_goodies().is_empty(), "and nothing it threw stays")
	await kit.until(func() -> bool: return game.phase == 3, 20.0)
	await kit.seconds(1.5)
	check(game.round_number == 2 and not _rider(0).is_up() and not game.fallen.has(game.fighters[0]), "P1 is back in the next round")
	for seat in [0, 1]:
		game.fighters[seat].fall_out()
	await kit.seconds(1.9)
	var camera := root.get_camera_3d()
	var left := _rider(0)
	var right := _rider(1)
	check(game.clouds.people_up() == 2 and left.eye() == camera and right.eye() == camera, "both riders share the same camera")
	check((camera.cull_mask & left._ring.layers) != 0 and (camera.cull_mask & right._ring.layers) != 0, "both aim rings show in Shared")
	check(camera.unproject_position(left.global_position).x < camera.unproject_position(right.global_position).x, "P1 sits to the left of P2")


## With both people out, bots up there and down here, and nobody helping.
func _bots_throw() -> void:
	kit.main.start_match(null) if false else null
	kit.main.go(&"home")
	await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	await kit.fight([0], [3, 4, 5, 9, 11, 7], {toys = true, wins = 2}, true)
	game = kit.main.game
	hits.clear()
	for seat in [2, 3, 4]:
		game.fighters[seat].fall_out()
	await kit.seconds(1.5)
	var now: int = game.round_number
	check(game.clouds.bots_up() == 3 or game.phase != 3, "three bots on clouds")
	var slots: Array = [2, 3, 4].map(func(seat: int) -> int: return _rider(seat).slot)
	check(slots.max() == 2 and slots.min() == 0 and slots[0] != slots[1], "each in its own place: %s" % [slots])
	var most := 0
	for tick in 60 * 25:
		await process_frame
		if game.phase != 3 or game.round_number != now:
			break
		most = maxi(most, _goodies().size())
	var thrown: int = game.clouds.riders.values().map(func(rider: Node) -> int: return rider.thrown).reduce(func(a: int, b: int) -> int: return a + b)
	check(thrown > 3 and most <= 22, "they threw %d things, at most %d about at once" % [thrown, most])
	print("  ..  slaps ", hits.filter(func(hit: Dictionary) -> bool: return hit.move == &"toy_fish").size(), " of ", hits.size(), " blows")


func _modes() -> void:
	for mode: StringName in [&"crown", &"tick"]:
		kit.main.go(&"home")
		await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
		await kit.fight([0, 1], [3, 4], {mode = mode})
		game = kit.main.game
		check((game.clouds == null) == game.mode.returns, "%s: %s" % [mode, "they come back, so no clouds" if game.mode.returns else "clouds"])
	check(_goodies().is_empty(), "nothing left over from other games")
