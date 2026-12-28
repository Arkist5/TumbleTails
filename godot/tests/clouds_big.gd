extends SceneTree
## Three hits from a cloud earn a big throw: a duck, a fish storm or a bomb party. With and without toys.

var kit: RefCounted
var game: Node
var hits: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "clouds_big")
	await kit.open_game()
	root.get_node("Bus").connect(&"hit", func(target: Node, by: Node, move: StringName, power: float, _p: Vector3, _d: Vector3) -> void:
		hits.append({on = target, by = by, move = move, power = power}))
	seed(3)
	await _each(false)
	await _rally()
	kit.main.go(&"home")
	await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	await kit.seconds(1.0)
	await _each(true)
	await _bots()
	await kit.finish()


func _each(toys: bool) -> void:
	await kit.fight([0, 1], [3, 4, 5], {toys = toys, wins = 5})
	game = kit.main.game
	game.bots.clear()
	game.clock = 900.0
	await kit.seconds(0.4)
	# Not one of those early falls that are forgiven.
	game.spared.append(game.fighters[0])
	game.fighters[0].fall_out()
	await kit.seconds(1.6)
	var me: Node = game.clouds.riders[game.fighters[0]]
	var prey: Node = game.fighters[2]
	kit.check(me.is_up() and me.charge == 0, "P1 is up there with nothing saved")
	var before: int = me.thrown
	await kit.pad(JOY_BUTTON_Y)
	await kit.seconds(0.3)
	kit.check(me.thrown == before, "Y does nothing yet")
	# A fish that lands counts one.
	for go in 5:
		await _stand(prey)
		me.aim = prey.global_position
		await kit.pad(JOY_BUTTON_X)
		await kit.seconds(1.2)
		if me.charge:
			break
		# Now and then a bot knocks it back.
		await kit.until(func() -> bool: return me.can_throw(&"fish"), 5.0)
	kit.check(me.charge == me.hits and me.charge == 1, "a fish that hits counts: %d of %d" % [me.charge, me.hits])
	for kind: StringName in [&"duck", &"storm", &"party"]:
		await _stand(prey)
		me.charge = 2
		me.big = kind
		me.scored(prey)
		kit.check(me.charge == 3 and me.can_throw(&"big"), "%s is ready" % kind)
		me.big = kind
		hits.clear()
		prey.last_hit_by = null
		me.aim = prey.global_position
		await kit.pad(JOY_BUTTON_Y)
		await kit.seconds(0.3)
		kit.check(me.charge == 0, "and gone")
		var things := 0
		var credit := false
		for i in 45:
			await kit.seconds(0.1)
			me.aim = prey.center()
			me.aim.y = 0.0
			credit = credit or prey.last_hit_by == game.fighters[0]
			things = maxi(things, load("res://clouds/goody.gd").all.size())
			if game.phase != 3:
				break
		var on_prey := hits.filter(func(hit: Dictionary) -> bool: return hit.on == prey)
		print("  ..  %s: %d blows, %d on the prey, strongest %.1f, phase %d" % [kind, hits.size(), on_prey.size(), on_prey.map(func(hit: Dictionary) -> float: return hit.power).reduce(func(a: float, b: float) -> float: return maxf(a, b), 0.0), game.phase])
		kit.check(on_prey.size() > 0, "%s hits whoever stands there" % kind)
		if not credit:
			print("  last hit by ", prey.last_hit_by, " state ", prey.state, " ", hits.map(func(hit: Dictionary) -> String: return "%s %.1f on %d" % [hit.move, hit.power, hit.on.seat]))
		kit.check(credit, "and P1 gets the credit")
		kit.check(me.charge == 0, "but it does not pay for the next: %d" % me.charge)
		if kind == &"party":
			kit.check(things >= 4, "%d bombs" % things)
		game.surprises.clear()
		game.surprises.on = true
		game.clouds.clear()


## A fish goes up and down between two people until one of them misses.
func _rally() -> void:
	var me: Node = game.clouds.riders[game.fighters[0]]
	var two: Node = game.fighters[1]
	await _stand(two)
	await kit.until(func() -> bool: return me.can_throw(&"fish"), 5.0)
	me.aim = two.global_position
	await kit.pad(JOY_BUTTON_X)
	await kit.seconds(0.3)
	var goodies: Array = load("res://clouds/goody.gd").all
	if goodies.is_empty() or goodies[0].kind != &"fish":
		print("  ..  no fish to play with")
		return
	var fish: Node = goodies[0]
	for turn in 3:
		await kit.until(func() -> bool: return not is_instance_valid(fish) or fish.way == 0 and fish._t > 0.55, 2.0)
		if not is_instance_valid(fish):
			break
		fish.send_back(two)
		await kit.pad(JOY_BUTTON_X)
		kit.check(fish.way == 2 and me.thrown >= 1, "too early does nothing")
		await kit.until(func() -> bool: return not is_instance_valid(fish) or fish.is_in_reach(), 2.0)
		await kit.pad(JOY_BUTTON_X)
		kit.check(is_instance_valid(fish) and fish.rally == turn + 1, "hit back, %d" % (turn + 1))
	kit.check(me.splatted == 0.0, "and nothing in the face")
	await kit.until(func() -> bool: return not is_instance_valid(fish) or fish.way == 0 and fish._t > 0.55, 2.0)
	if is_instance_valid(fish):
		fish.send_back(two)
		await kit.seconds(1.0)
		kit.check(me.splatted > 0.0, "until somebody misses")


func _stand(prey: Node) -> void:
	var at: Vector3 = game.arena.focus().get_center()
	at.y = 0.0
	for go in 300:
		var spot := at + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		var hit: Dictionary = game.clouds.big._floor(spot)
		if hit and game.surprises._room_at(hit.position, 1.8) == 1.0 and game.fighters.all(func(other: Node) -> bool: return other == prey or other.global_position.distance_to(hit.position) > 2.0):
			at = hit.position
			break
	prey.spawn(at + Vector3.UP * 0.05, 0.0)
	await kit.seconds(1.0)


## Bots save up as well, and somebody who throws well gets one in a round or two.
func _bots() -> void:
	kit.main.go(&"home")
	await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	await kit.fight([0], [3, 4, 5, 9, 11, 7], {toys = true, wins = 4}, true)
	game = kit.main.game
	for seat in [2, 3, 4]:
		game.fighters[seat].fall_out()
	await kit.seconds(1.5)
	var rider: Node = game.clouds.riders[game.fighters[2]]
	rider.charge = rider.needs()
	rider.big = &"storm"
	var used: bool = await kit.until(func() -> bool: return rider.charge == 0 or game.phase != 3, 15.0)
	kit.check(used, "a bot throws its big one")
