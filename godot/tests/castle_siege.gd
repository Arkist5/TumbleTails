extends SceneTree
## Use only normal controller actions to operate, dodge and block the machines.
## Run with -- out=... to capture live images in addition to the assertions.

var kit: RefCounted
var game: Node
var mode: Node
var a: Node3D
var b: Node3D
var pin: Node3D
var gun: Node3D
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			out = argument.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_siege")
	await kit.open_game()
	Settings.lineup.camera = 0 if OS.get_cmdline_user_args().has("split") else 1
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "two players at the castles")
	game = kit.main.game
	mode = game.mode
	a = game.fighters[0]
	b = game.fighters[1]
	pin = game.arena.pins[0]
	gun = game.arena.cannons[0]
	await _block()
	await _charge()
	await _uphill()
	await _fire()
	await _dodge()
	await _parry()
	_reset()
	await _machine_crew()
	await kit.finish()


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%s.jpg" % tag), 0.94)


func _line_up(here: Node3D, target: Vector3) -> void:
	here.reset()
	a.spawn(here.global_position + Vector3(-1.29, 0.09, 0), PI * 0.5)
	b.spawn(target + Vector3.UP * 0.12, -PI * 0.5)
	await kit.seconds(0.57)
	kit.check(mode.prompt(a) == &"punch" and not here.ready_for(b), "P1 sees the trigger on the blue machine")


func _block() -> void:
	await _line_up(pin, pin.global_position + Vector3.RIGHT * 3.7)
	await _photo("01_armed")
	await kit.pad(JOY_BUTTON_X)
	await kit.seconds(0.22)
	kit.check(pin.running and pin.threatened(b) and not pin.ready_for(a), "strike starts a readable windup")
	kit.check(pin.arrows.visible and mode.prompt(b) == &"guard", "the defender sees the lane and RB")
	await _photo("02_warning")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, true, 1)
	await kit.seconds(0.57)
	await _photo("03_rolling")
	await kit.seconds(0.57)
	kit.check(mode.count("rams") == 1 and not pin.wall.is_open(), "a block saves the wall")
	kit.check(b.is_guarding() and not b.is_limp() and a.flinch <= 0.0, "neither player was flattened by the block")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false, 1)
	await kit.seconds(1.14)
	print("  return ", pin.distance, " refill ", pin.full, " solid ", pin.collision_layer, " attacker ", a.global_position, " at ", pin.global_position)
	kit.check(is_zero_approx(pin.distance) and pin.full < 0.5 and pin.collision_layer != 0, "back in its berth, recharging")


func _charge() -> void:
	await _line_up(pin, pin.global_position + Vector3.RIGHT * 3.7)
	await kit.pad(JOY_BUTTON_X)
	kit.check(await kit.until(func() -> bool: return mode.count("flattened") == 1, 1.35), "an unguarded defender goes flying")
	kit.check(b.is_limp() and b.last_hit_by == a, "ram credits the attacker")
	await kit.frames(6)
	await _photo("04_squash")
	kit.check(await kit.until(func() -> bool: return pin.wall.is_open(), 0.55), "ram smashes the entrance")
	await kit.frames(7)
	await _photo("05_breach")
	kit.check(mode.count("breaches") == 1, "no second breach on the rebound")


func _uphill() -> void:
	await _line_up(pin, Vector3(19.8, 3.0, pin.position.z))
	await kit.pad(JOY_BUTTON_X)
	kit.check(await kit.until(func() -> bool: return pin.front().y > 1.76, 1.95), "next charge rolls up the wafer")
	await _photo("06_rolling_up")
	kit.check(await kit.until(func() -> bool: return mode.count("flattened") == 2, 0.9), "it can clear the deck")
	await kit.seconds(0.38)


func _fire() -> void:
	await _line_up(gun, Vector3(5.25, 0, 1.15))
	kit.check(gun.pick() == b, "cannon selects the runner")
	await _photo("07_loaded")
	await kit.pad(JOY_BUTTON_X)
	await kit.seconds(0.36)
	kit.check(gun.running and gun.ring.visible and not gun.puff.visible, "dodge window before the cream leaves the barrel")
	kit.check(mode.prompt(b) == &"guard", "the marked defender sees RB")
	if game.eyes.has(a.seat):
		kit.check(mode.looks_at(a).is_finite(), "a stationary gunner can watch the arc")
		a.intent.move = Vector2.RIGHT
		kit.check(not mode.looks_at(a).is_finite(), "moving immediately releases the additional framing")
		a.intent.move = Vector2.ZERO
	await _photo("08_lock")
	kit.check(await kit.until(func() -> bool: return gun.flying, 0.4), "punch fired the cream cannon")
	await kit.frames(5)
	await _photo("09_fire")
	await kit.frames(13)
	await _photo("10_arc")
	kit.check(gun.puff.visible and gun.puff.global_position.y > 1.5, "dollop crosses above the river")
	kit.check(await kit.until(func() -> bool: return b.hand.creamed > 0.0, 0.9), "it splats the defender")
	kit.check(not gun.flying and not gun.ring.visible and gun.sticky > 0.0, "one short-lived patch")
	await kit.frames(8)
	await _photo("11_splat")
	kit.check(mode.count("cannons") == 1 and mode.count("creamed") == 1, "one shot, one hit")
	await kit.seconds(1.1)
	kit.check(b.hand.creamed <= 0.0 and not gun.ready_for(a), "eyes clear before the next shot")


func _dodge() -> void:
	await _line_up(gun, Vector3(5.36, 0, 0.95))
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(10)
	var locked: Vector3 = gun.aim
	# Moving the stick after the lock can't steer the projectile after us.
	kit.axis(JOY_AXIS_LEFT_Y, -1.0, 1)
	await kit.seconds(0.85)
	kit.axis(JOY_AXIS_LEFT_Y, 0.0, 1)
	await kit.seconds(0.55)
	kit.check(locked == gun.aim and gun.sticky > 0.0 and b.hand.creamed <= 0.0, "step clear and the cannon misses")
	kit.check(mode.count("creamed") == 1 and not gun.puff.visible, "a miss is counted honestly")
	await _photo("12_dodge")
	b.spawn(gun.splat.global_position + Vector3.UP * 0.07, 0.0)
	await kit.seconds(0.36)
	kit.check(b.hand.slick > 0.0, "running through spilled cream is slippery")
	await kit.seconds(2.55)
	kit.check(not gun.splat.visible and b.hand.slick <= 0.0 and gun.sticky <= 0.0, "patch melts and grip returns")


func _parry() -> void:
	await _line_up(gun, Vector3(5.25, 0, 1.15))
	await kit.pad(JOY_BUTTON_X)
	kit.check(await kit.until(func() -> bool: return gun.flying and gun._duration - gun._age < 0.145, 1.45), "time a tap just before impact")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, true, 1)
	await kit.frames(13)
	kit.check(not b.is_limp() and b.hand.creamed <= 0.0 and mode.count("creamed") == 1, "perfectly guarded shot")
	kit.check(not a.is_limp() and a.flinch <= 0.0, "a distant parry cannot throw the gunner")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false, 1)


func _reset() -> void:
	game.arena.begin_round()
	for machine in game.arena.machines:
		kit.check(machine.full == 1.0 and not machine.running and machine.by == null, "armed for the next match")
	kit.check(not gun.puff.visible and not gun.ring.visible and not gun.splat.visible and not pin.arrows.visible, "all old effects retired")


func _machine_crew() -> void:
	a.is_bot = true
	var brain: RefCounted = load("res://front/bots/bot.gd").new(a, game, 2)
	game.bots.append(brain)
	for machine: Node3D in [pin, gun]:
		game.arena.begin_round()
		mode._bots.reset()
		mode._bots.jobs[a] = 0
		mode._bots._until[a] = mode.played + 8.0
		a.spawn(machine.global_position + Vector3(-1.91, 0.1, 1.6), PI * 0.5)
		b.spawn(Vector3(4.8, 0.1, 0.45) if machine == gun else Vector3(14.8, 0.1, 13.4), -PI * 0.5)
		brain.begin_round()
		var used: bool = await kit.until(func() -> bool: return machine.by == a and machine.full < 1.0, 3.5)
		kit.check(used, "a raider can operate the %s" % machine.kind)
		if not used:
			print("  crew ", a.global_position, " heading ", a.facing, " goal ", brain.goal, " job ", mode._bots.jobs.get(a))
		await kit.seconds(1.7)
	kit.check(not pin.wall.is_open(), "new rounds have independent walls")
