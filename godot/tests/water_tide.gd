extends SceneTree
## The temple's own rules: the tide keeps its times, water floats and carries, the whirlpool spits, the frog
## bowls and gives credit, bots are told the truth, and a new round puts everything back.
## godot --headless --fixed-fps 60 --path godot -s tests/water_tide.gd

var kit: RefCounted
var arena: Node
var fighters: Array


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "water_tide")
	await kit.open_game()
	var at: int = load("res://front/match/match_setup.gd").level_named(&"water")
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true)
	arena = kit.main.game.arena
	fighters = kit.main.game.fighters
	kit.main.game.bots.clear()
	for seat in 4:
		kit.main.players.sit(seat, null) if seat < 2 else null
	_check_truth()
	await _check_swim()
	await _check_wet()
	await _check_limp()
	await _check_whirl()
	await _check_frog()
	await _check_reset()
	await _check_cost()
	await kit.finish()


func _park(clock: float) -> void:
	arena.map.clock = clock
	for i in fighters.size():
		if fighters[i].state == 5:
			continue
		fighters[i].spawn(Vector3(-2.7 + (i % 4) * 1.8, 2.82, -5.4 - 2.0 * (i / 4)), 0.0)
		fighters[i].safe = 0.0


func _check_truth() -> void:
	var map: RefCounted = arena.map
	kit.check(map.tide_at(0.0) < 0.0 and map.tide_at(13.0) > 1.0 and map.tide_at(20.0) < 0.0, "low, high and low again")
	var rising := true
	for i in range(1, map.data.tides.size()):
		rising = rising and map.data.tides[i].level > map.data.tides[i - 1].level and map.data.tides[i].turn - map.data.tides[i].full > map.data.tides[i - 1].turn - map.data.tides[i - 1].full
		kit.check(map.data.tides[i].rise - map.data.tides[i].warn >= 1.2, "tide %d is announced %.1f s ahead" % [i + 1, map.data.tides[i].rise - map.data.tides[i].warn])
	kit.check(rising, "each tide comes higher and stays longer")
	arena.map.clock = 4.0
	kit.check(arena.is_safe(Vector3(0, 0, 3), 1.0), "the court is safe at low tide")
	arena.map.clock = 12.0
	kit.check(not arena.is_safe(Vector3(0, 0, 3), 1.0) and arena.is_safe(Vector3(-9, 1.5, 0.5), 1.0) and arena.is_safe(Vector3(0, 2.8, -6), 1.0), "at high tide only the high floors are")
	arena.map.clock = 15.0
	kit.check(not arena.is_safe(Vector3(1, 1.4, 0), 1.0), "nobody is sent into the whirlpool")
	arena.map.clock = 8.0
	kit.check(not arena.is_safe(Vector3(0, 0, 3), 2.0), "bots know the tide is coming before it is there")


func _check_swim() -> void:
	_park(10.5)
	var who: Node = fighters[0]
	who.spawn(Vector3(0.6, 1.0, 1.2), 0.0)
	await kit.seconds(1.0)
	var feet: float = who.driver.global_position.y
	kit.check(feet > 0.15 and feet < 0.75, "a swimmer floats, feet at %.2f" % feet)
	kit.check(who.motion.base == who.motion.Base.SWIM, "and it treads water")
	var from: float = who.driver.global_position.z
	await kit.seconds(1.5)
	kit.check(who.motion.inputs.peril > 0.2, "it sees the fall coming, %.2f" % who.motion.inputs.peril)
	kit.check(who.driver.global_position.z > from + 0.8, "the current carries it %.1f m to the fall" % (who.driver.global_position.z - from))
	kit.check(who.skin.visible and arena.sea.in_water(who), "and it gets wet")
	arena.map.clock = 10.5
	await kit.until(func() -> bool: return who.state == 5, 6.0)
	kit.check(who.state == 5, "over the edge is out")
	kit.check(fighters[4].motion.inputs.water == 0.0, "nobody on dry land thinks it is wet")


func _check_limp() -> void:
	_park(10.5)
	var who: Node = fighters[1]
	who.spawn(Vector3(0.6, 1.4, 0.4), 0.0)
	await kit.seconds(0.2)
	who.take_hit(fighters[2], &"kick", 12.0, who.center(), Vector3(0, 0, 0.1))
	await kit.seconds(1.3)
	var height: float = who.center().y
	kit.check(absf(height - arena.map.level()) < 0.6, "a sleeper floats at the top: %.2f, water %.2f" % [height, arena.map.level()])


func _check_whirl() -> void:
	_park(15.6)
	var who: Node = fighters[2]
	who.spawn(Vector3(1.6, 1.0, 0.1), 0.0)
	var top := -9.0
	for i in 150:
		await process_frame
		top = maxf(top, who.center().y)
	kit.check(top > 4.0, "the whirlpool spits it %.1f m up" % top)


func _check_frog() -> void:
	_park(3.0)
	var frog: Node = arena.frogs[0]
	var by: Node = fighters[2]
	var who: Node = fighters[3]
	who.spawn(Vector3(frog.point_at(0.22).x, 1.52, frog.point_at(0.22).z), 0.0)
	await kit.seconds(0.1)
	who.safe = 0.0
	frog.struck(by, &"punch", 6.0, frog.global_position, frog.global_basis.z)
	await kit.seconds(0.4)
	kit.check(not who.is_limp(), "the frog puffs its cheeks first")
	await kit.seconds(0.5)
	kit.check(who.is_limp() and who.last_hit_by == by, "then bowls its target over, for whoever hit it")


## Out of the water an animal is still soaked, shakes, stays damp for a good while after, and dries in the end.
func _check_wet() -> void:
	_park(0.0)
	var who: Node = fighters[1]
	arena.sea.drench(who)
	who.motion._soaked = 1.0
	await kit.seconds(0.2)
	kit.check(who.skin._wet > 0.95, "straight out of the water it is soaked, %.2f" % who.skin._wet)
	kit.check(await kit.until(func() -> bool: return who.motion.playing() == &"shake", 2.0), "it shakes itself")
	await kit.until(func() -> bool: return who.motion.playing() != &"shake", 4.0)
	kit.check(who.skin._wet > 0.7, "a shake leaves it wet, %.2f" % who.skin._wet)
	await kit.seconds(3.0)
	kit.check(who.skin._wet > 0.4, "it is still damp a while later, %.2f" % who.skin._wet)
	arena.map.clock = 0.0
	await kit.seconds(6.0)
	arena.map.clock = 0.0
	await kit.seconds(6.0)
	kit.check(who.skin._wet == 0.0, "and it dries in the end, %.2f" % who.skin._wet)


func _check_reset() -> void:
	arena.map.clock = 41.0
	await kit.seconds(1.5)
	arena.begin_round()
	var home := true
	for stone: Node in arena.stones.values():
		home = home and stone.state == 0 and stone.visible
	for prop: Node3D in arena.props + arena.rafts:
		home = home and prop.global_transform.is_equal_approx(prop._home)
	for frog: Node in arena.frogs:
		home = home and frog.age < 0.0 and frog.global_transform.is_equal_approx(frog._home)
	kit.check(home and arena.map.clock == 0.0 and arena.sea.whirl == 0.0, "a new round puts everything back")


## Eight animals swimming down the deep channels at once.
func _check_cost() -> void:
	arena.map.clock = 11.0
	for i in 8:
		fighters[i].spawn(Vector3(-13.0 if i < 4 else 13.0, 0.4, -7.0 + 1.6 * (i % 4)), 0.0)
	await kit.seconds(0.5)
	var wet := fighters.filter(func(who: Node) -> bool: return arena.sea.in_water(who)).size()
	var took := PackedFloat32Array()
	for i in 200:
		var started := Time.get_ticks_usec()
		arena._physics_process(0.0)
		took.append((Time.get_ticks_usec() - started) / 1000.0)
	took.sort()
	print("  a tick of the arena: middle %.3f ms, slow %.3f ms, with %d animals in the water" % [took[100], took[190], wet])
