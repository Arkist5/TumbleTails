extends SceneTree
## Two people press everything on one of the other maps, in every way to play there, while
## controllers drop out, the game pauses and animals fall. Nobody may be left stuck or lost.
## -- level=earth seed=1 turns=1 mode=stand

var kit: RefCounted
var main: Node
var dice := RandomNumberGenerator.new()
var bad := {}
var counts := {}
## Somebody -> steps they have been held, lying down or below the floor.
var stuck := {}


func _initialize() -> void:
	_run.call_deferred()


func _option(key: String, other: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key + "="):
			return arg.get_slice("=", 1)
	return other


func _run() -> void:
	var number := _option("seed", "1").to_int()
	kit = load("res://tests/front_kit.gd").new(self, "map_chaos_%s_%d" % [_option("level", "earth"), number])
	dice.seed = number
	seed(number)
	await kit.open_game()
	main = kit.main
	var bus := root.get_node("Bus")
	bus.connect(&"round_ended", func(_who: Node) -> void: _did(&"rounds"))
	var at: int = load("res://front/match/match_setup.gd").level_named(StringName(_option("level", "earth")))
	for turn in _option("turns", "1").to_int():
		var mode := StringName(_option("mode", ["stand", "tick", "crown"][dice.randi() % 3]))
		var many := dice.randi_range(1, 2)
		var bots := range(many, 8)
		if mode in [&"castle", &"ball"]:
			at = 0
		var teams := mode == &"ball" or dice.randf() < 0.4
		print("  ", mode, " people ", many, " teams ", teams)
		if not await kit.fight(range(many), bots, {mode = mode, arena = at, teams = teams, wins = 3, toys = true}):
			_oops("could not start")
			break
		await _mash(many, 280)
		# A curtain already on its way swallows the request, for a person too.
		await kit.until(func() -> bool: return not main.wipe.busy, 12.0)
		if paused:
			await _pause(many)
		main.go(&"home")
		if not await kit.until(func() -> bool: return kit.page() == "home" and main.game == null and not main.wipe.busy, 10.0):
			_oops("cannot go home from " + kit.page())
	print("  did ", counts)
	kit.check(bad.is_empty(), "nothing went wrong: %s" % bad)
	await kit.finish()


func _oops(what: String) -> void:
	if not bad.has(what):
		print("  OOPS ", what)
	bad[what] = bad.get(what, 0) + 1


func _did(what: StringName) -> void:
	counts[what] = counts.get(what, 0) + 1


func _mash(seats: int, steps: int) -> void:
	const KEYS := [JOY_BUTTON_X, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER]
	for i in steps:
		if main.game == null:
			return
		for seat in seats:
			if dice.randf() < 0.3:
				kit.axis(JOY_AXIS_LEFT_X, dice.randf_range(-1.0, 1.0), seat)
				kit.axis(JOY_AXIS_LEFT_Y, dice.randf_range(-1.0, 1.0), seat)
			kit.pad_state(KEYS[dice.randi() % KEYS.size()], dice.randf() < 0.5, seat)
		var roll := dice.randf()
		if main.game.phase == 3:
			if roll < 0.02:
				main.game.fighters[dice.randi() % main.game.fighters.size()].fall_out()
				_did(&"fell")
			elif roll < 0.045:
				await _pause(seats)
				_did(&"paused")
			elif roll < 0.05:
				await _unplug(dice.randi() % seats)
				_did(&"unplugged")
		await kit.frames(10)
		_look()


func _look() -> void:
	var game: Node = main.game
	if game == null or game.arena == null or paused:
		return
	var area: AABB = game.arena.focus().grow(14.0)
	for who: Node in game.fighters:
		var at: Vector3 = who.driver.global_position
		if not at.is_finite() or not who.center().is_finite():
			_oops("somebody is nowhere")
			continue
		if game.phase != 3 or who not in game.living():
			stuck.erase(who)
			continue
		if not area.has_point(at):
			_oops("far outside the map at %s, state %d" % [at.snappedf(1.0), who.state])
		if who.center().distance_to(at) > 6.0:
			_oops("body and feet apart")
		stuck[who] = stuck.get(who, 0) + 1 if who.state != who.State.ACTIVE else 0
		# Ten frames a step: twenty seconds.
		if stuck[who] == 120:
			_oops("twenty seconds in state %d at %s" % [who.state, at.snappedf(0.5)])


func _pause(seats: int) -> void:
	for seat in seats:
		for button: JoyButton in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER]:
			kit.pad_state(button, false, seat)
	await kit.frames(3)
	await kit.pad(JOY_BUTTON_START)
	await kit.frames(20)
	if paused:
		await kit.pad(JOY_BUTTON_START)
	if not await kit.until(func() -> bool: return not paused, 3.0):
		await kit.pad(JOY_BUTTON_B)
		if not await kit.until(func() -> bool: return not paused, 3.0):
			_oops("stuck paused on " + kit.page())


func _unplug(seat: int) -> void:
	Input.joy_connection_changed.emit(seat, false)
	await kit.frames(12)
	Input.joy_connection_changed.emit(seat, true)
	await kit.frames(8)
	for i in 4:
		if paused:
			await kit.pad(JOY_BUTTON_START, seat)
			await kit.frames(12)
	if paused:
		_oops("stuck after a controller came back on " + kit.page())
		main.go(&"resume")
