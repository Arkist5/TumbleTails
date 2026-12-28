extends SceneTree
## Two people press everything in the claw machine, in every way to play there, while
## controllers drop out, the game pauses and animals fall. Nobody may be left hanging.
## -- seed=1 turns=1 mode=stand

var kit: RefCounted
var main: Node
var dice := RandomNumberGenerator.new()
var bad := {}
var counts := {}


func _initialize() -> void:
	_run.call_deferred()


func _option(key: String, other: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key + "="):
			return arg.get_slice("=", 1)
	return other


func _run() -> void:
	var number := _option("seed", "1").to_int()
	kit = load("res://tests/front_kit.gd").new(self, "claw_chaos_%d" % number)
	dice.seed = number
	seed(number)
	await kit.open_game()
	main = kit.main
	var bus := root.get_node("Bus")
	bus.connect(&"arena_moment", func(id: StringName, _at: Vector3, _power: float) -> void:
		if String(id).begins_with("claw"):
			_did(id))
	bus.connect(&"round_ended", func(_who: Node) -> void: _did(&"rounds"))
	var at: int = load("res://front/match/match_setup.gd").level_named(&"claw")
	for turn in _option("turns", "1").to_int():
		var mode := StringName(_option("mode", ["stand", "tick", "crown"][dice.randi() % 3]))
		var many := dice.randi_range(1, 2)
		var bots := range(many, 8)
		var teams := dice.randf() < 0.4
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
			var claw: Node = main.game.arena.claw
			if roll < 0.02:
				main.game.fighters[dice.randi() % main.game.fighters.size()].fall_out()
				_did(&"fell")
			elif roll < 0.035 and claw.prize:
				claw.prize.fall_out()
				_did(&"fell from the claw")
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
	var claw: Node = game.arena.claw
	for who: Node in game.fighters:
		var at: Vector3 = who.driver.global_position
		if not at.is_finite() or not who.center().is_finite():
			_oops("somebody is nowhere")
		if who.state == who.State.SNARED and claw.prize != who:
			_oops("held by nobody")
		if who in game.living() and (absf(at.x) > 12.5 or absf(at.z) > 9.0):
			_oops("outside the glass at %s" % at.snappedf(0.5))
	if claw.prize and claw.prize.state != claw.prize.State.SNARED:
		_oops("the claw holds somebody who is free")
	if claw.driver and (not is_instance_valid(claw.driver) or not claw.driver.is_up()) and game.phase == 3:
		_oops("a driver who is not on a cloud")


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
