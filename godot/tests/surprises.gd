extends SceneTree
## Surprises from the sky: fish rain, the giant duck, the piñata. Played in the real game.

var kit: RefCounted
var game: Node
var hits: Array[Dictionary] = []
var dared: Array[StringName] = []
var bus: Node
var along := Vector3.RIGHT


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "surprises")
	await kit.open_game()
	bus = root.get_node("Bus")
	bus.connect(&"hit", func(target: Node, by: Node, move: StringName, power: float, _p: Vector3, _d: Vector3) -> void:
		hits.append({on = target, by = by, move = move, power = power}))
	bus.connect(&"dared", func(who: Node, sticker: StringName) -> void: dared.append(sticker))
	seed(5)
	await kit.fight([0, 1], [3, 4, 5], {wins = 5, arena = 0})
	game = kit.main.game
	game.bots.clear()
	game.clock = 900.0
	game.mode.round_time = 900.0
	await _duck()
	await _pinata()
	await _fish()
	await _by_itself()
	await _modes()
	await _afloat()
	await kit.finish()


func _sky() -> Node:
	return game.surprises


## Everybody but these out of the way, and a flat place in the middle.
func _stage(who: Array) -> Vector3:
	var middle := Vector3.INF
	for go in 400:
		# Clear of the bell, with somewhere to slide to.
		var turn := randf() * TAU
		var spot: Vector3 = _sky().drops.land_at(Vector3(sin(turn), 0, cos(turn)) * randf_range(3.0, 9.0), game.arena.focus())
		if spot == Vector3.INF or _sky()._room_at(spot, 1.6) < 1.0:
			continue
		for i in 8:
			var out := Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0))
			if _sky()._room_at(spot + out * 2.9, 0.7) == 1.0 and _sky()._room_at(spot - out * 2.4, 0.4) == 1.0:
				middle = spot
				along = out
		if middle != Vector3.INF:
			break
	kit.check(middle != Vector3.INF, "a place to try it")
	if not middle.is_finite():
		return Vector3.ZERO
	# Whoever fell in the last act is in this one again.
	game.fallen.clear()
	game.waiting.clear()
	for fighter: Node in game.fighters:
		var spot := Vector3.INF
		for go in 30:
			var found: Vector3 = game.surprises.drops.find_spot(middle, 9.0)
			if not found.is_finite():
				continue
			spot = found
			if Vector2(spot.x - middle.x, spot.z - middle.z).length() > 4.5:
				break
		if not spot.is_finite():
			kit.check(false, "a safe spot for the extras")
			spot = middle
		fighter.spawn((middle if who.has(fighter) else spot) + Vector3.UP * 0.05, 0.0)
	hits.clear()
	dared.clear()
	return middle


func _duck() -> void:
	var me: Node = game.fighters[0]
	var at := _stage([me])
	_sky().send(&"duck", at)
	var duck: Node = _sky().duck()
	kit.check(duck != null and duck.is_up(), "a duck is on its way")
	await kit.seconds(1.0)
	kit.check(hits.is_empty() and duck.is_up(), "with time to walk away")
	await kit.seconds(1.7)
	kit.check(not duck.is_up(), "it is down")
	kit.check(hits.any(func(hit: Dictionary) -> bool: return hit.on == me and hit.power > 8.0), "and whoever stood there is flat")
	await kit.seconds(2.5)
	kit.check(absf(duck.global_position.y - at.y) < 0.4, "it sits on the floor, %.2f off" % (duck.global_position.y - at.y))
	# Onto its back.
	me.spawn(duck.global_position + Vector3.UP * 2.6 - duck.global_basis.z * 0.3, 0.0)
	var top := 0.0
	for i in 40:
		await kit.seconds(0.1)
		if not is_instance_valid(duck):
			kit.check(false, "the duck went away at bounce %d" % i)
			return
		if OS.get_cmdline_user_args().has("say") and i % 4 == 0:
			print(i, " me ", me.global_position - at, " duck ", duck.global_position - at, " v ", duck.linear_velocity, " t ", duck._t)
		top = maxf(top, me.global_position.y - at.y)
		# Straight up and down: the test keeps it over the duck.
		if me.global_position.y - at.y > 2.4:
			me.driver.global_position.x = duck.global_position.x - duck.global_basis.z.x * 0.3
			me.driver.global_position.z = duck.global_position.z - duck.global_basis.z.z * 0.3
	kit.check(top > 3.2, "it throws whoever lands on it %.1f m up" % top)
	kit.check(dared.has(&"sky_duck"), "three bounces in a row are worth a sticker")
	# A shove, over somebody.
	var other: Node = game.fighters[1]
	me.spawn(duck.global_position - along * 2.4 + Vector3.UP * 0.1, atan2(along.x, along.z))
	other.spawn(duck.global_position + along * 2.9 + Vector3.UP * 0.1, 0.0)
	await kit.seconds(0.3)
	hits.clear()
	duck.struck(me, &"kick", 9.0, duck.global_position - along + Vector3.UP * 0.6, along)
	await kit.seconds(1.2)
	kit.check(hits.any(func(hit: Dictionary) -> bool: return hit.on == other and hit.by == me), "a good shove sends it over people")
	kit.check(dared.has(&"sky_bowl"), "and that is worth one, too")
	duck._t = 14.9
	await kit.seconds(0.5)
	kit.check(_sky().duck() == null, "and then it loses its air")


func _pinata() -> void:
	var me: Node = game.fighters[0]
	var at := _stage([me])
	me.spawn(at - along * 1.15 + Vector3.UP * 0.05, atan2(along.x, along.z))
	_sky().send(&"pinata", at)
	var prize: Node = _sky().pinata()
	await kit.until(func() -> bool: return prize.is_ready_to_hit(), 8.0)
	kit.check(prize.is_ready_to_hit(), "a piñata hangs there")
	var toys: int = load("res://toys/toy.gd").all.size()
	var swings := 0
	while is_instance_valid(prize) and swings < 60:
		me.stamina = 100.0
		if me.global_position.distance_to(at - along * 1.15) > 0.5 and me.is_grounded():
			me.spawn(at - along * 1.15 + Vector3.UP * 0.05, atan2(along.x, along.z))
		await kit.pad(JOY_BUTTON_X)
		await kit.seconds(0.3)
		swings += 1
		if swings % 12 == 0 and is_instance_valid(prize):
			print("  after %d: phase %d, on %s, left %.0f, gap %s, me %d at %s" % [swings, game.phase, _sky().on, prize.left, prize.global_position - me.global_position, me.state, me.global_position - at])
	kit.check(not is_instance_valid(prize), "it bursts after %d punches" % swings)
	kit.check(swings >= 5 and swings <= 32, "not at once and not never")
	kit.check(dared.has(&"sky_pinata"), "the last blow is worth a sticker")
	var sweets := _sky().get_children().filter(func(child: Node) -> bool: return child.has_method(&"is_down"))
	kit.check(sweets.size() >= 10, "%d sweets" % sweets.size())
	kit.check(load("res://toys/toy.gd").all.size() >= toys + 1, "and toys")
	await kit.seconds(1.2)
	var sweet: Node = null
	for child: Node in _sky().get_children():
		if child.has_method(&"is_down") and child.is_down():
			sweet = child
	kit.check(sweet != null, "sweets lie about")
	if sweet:
		me.spawn(sweet.global_position, 0.0)
		me.stamina = 30.0
		await kit.seconds(0.3)
		kit.check(me.stamina > 42.0, "eating one helps: %.0f" % me.stamina)
	_sky().clear()
	_sky().on = true


func _fish() -> void:
	var at := _stage([])
	_sky().send(&"fish", at)
	await kit.seconds(3.5)
	var shoal := _sky().get_children().filter(func(child: Node) -> bool: return child.has_method(&"is_noticed"))
	kit.check(shoal.size() >= 3, "%d fish in the air or flopping" % shoal.size())
	await kit.seconds(6.5)
	kit.check(hits.any(func(hit: Dictionary) -> bool: return hit.move == &"toy_fish"), "%d slaps" % hits.size())
	await kit.seconds(1.5)
	kit.check(not _sky().is_busy(), "and it is over")
	# One hit out of the air.
	var me: Node = game.fighters[0]
	at = _stage([me])
	var other: Node = game.fighters[1]
	other.spawn(at + along * 3.0 + Vector3.UP * 0.05, 0.0)
	me.spawn(at + Vector3.UP * 0.05, atan2(along.x, along.z))
	# It flies at whoever is best in line, so the extras must not count.
	for extra: Node in game.fighters.slice(2):
		extra.safe = 6.0
	await kit.seconds(0.3)
	_sky().add_child(load("res://surprises/sky_fish.gd").new(_sky(), me.global_position, Vector3.UP))
	hits.clear()
	var fish: Node = _sky().get_child(-1)
	await kit.until(func() -> bool: return fish.global_position.y - at.y < 3.4, 3.0)
	await kit.pad(JOY_BUTTON_X)
	print("  phase %d me %d busy %s" % [game.phase, me.state, me.strikes.move])
	await kit.seconds(0.8)
	kit.check(dared.has(&"sky_bat"), "a swing sends one back")
	kit.check(hits.any(func(hit: Dictionary) -> bool: return hit.on == other and hit.by == me), "into somebody's face")


## Nobody asks for it, and it comes.
func _by_itself() -> void:
	_stage([])
	_sky()._begin()
	_sky()._next = 0.5
	var came: bool = await kit.until(func() -> bool: return _sky().is_busy(), 6.0)
	kit.check(came, "one comes by itself")
	game.fighters[1].fall_out()
	for i in range(2, 5):
		game.fighters[i].fall_out()
	await kit.seconds(1.0)
	kit.check(not _sky().on, "a decided round is left in peace")


## It is a bath duck. It floats.
func _afloat() -> void:
	for place: Array in [[&"stand", 4], [&"castle", 0]]:
		kit.main.go(&"home")
		await kit.until(func() -> bool: return kit.main.game == null, 4.0)
		await kit.seconds(1.5)
		await kit.fight([0], [3, 4, 5, 6, 7], {mode = place[0], arena = place[1], wins = 5})
		game = kit.main.game
		game.bots.clear()
		var level := -1.75
		var at := Vector3(0, -1.0, 3.0)
		if place[0] == &"stand":
			var map: Variant = game.arena.map
			for step in 400:
				if map.level() > 1.0:
					break
				map.clock += 0.25
			level = map.level()
			at = Vector3(0, level + 0.3, 1.0)
		var duck: Node = load("res://surprises/sky_duck.gd").new(_sky(), at)
		_sky().add_child(duck)
		duck.position = at
		duck.way = 1
		duck._wake()
		await kit.seconds(1.6)
		if place[0] == &"stand":
			level = game.arena.map.level()
		if not is_instance_valid(duck):
			kit.check(false, "the duck is gone from %s" % place[0])
			continue
		kit.check(absf(duck.global_position.y - level) < 0.9, "%s: afloat, %.2f from the surface" % [place[0], duck.global_position.y - level])
		if place[0] == &"castle":
			var was: float = duck.global_position.z
			await kit.seconds(2.0)
			kit.check(is_instance_valid(duck) and duck.global_position.z > was + 2.0, "the river carries it along, %.1f to %.1f" % [was, duck.global_position.z])


func _modes() -> void:
	for mode: StringName in [&"castle", &"crown", &"tick", &"ball", &"boss"]:
		var old: int = game.get_instance_id()
		kit.main.go(&"home")
		await kit.until(func() -> bool: return kit.main.game == null, 4.0)
		await kit.seconds(1.5)
		await kit.fight([0], [3, 4, 5, 6, 7], {mode = mode, wins = 5, level = 1}, true)
		game = kit.main.game
		if game == null:
			kit.check(false, "no match of %s" % mode)
			return
		kit.check(game.get_instance_id() != old and game.setup.mode == mode, "on to %s" % mode)
		var wants := mode not in [&"ball", &"boss"]
		kit.check((game.surprises != null) == wants, "%s: %s" % [mode, "surprises" if wants else "none"])
		if OS.get_cmdline_user_args().has("say"):
			print(mode, " is ", game.setup.mode, " toys ", game.setup.toys, " sky ", game.surprises, " phase ", game.phase, " dared ", dared)
		if not wants:
			continue
		for kind: StringName in [&"fish", &"duck", &"pinata"]:
			_sky()._want(kind)
			var came: bool = await kit.until(func() -> bool: return _sky().is_busy(), 8.0)
			kit.check(came or game.phase != 3, "%s finds room for a %s" % [mode, kind])
			await kit.seconds(4.0)
			_sky().clear()
			_sky().on = true
