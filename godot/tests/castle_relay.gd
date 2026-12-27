extends SceneTree
## Two real pad seats, one defender. Check release, flight, catch, and the ways a pass can fail.

var kit: RefCounted
var game: Node
var mode: Node
var a: Node3D
var b: Node3D
var guard: Node3D
var brain: RefCounted
var king: RigidBody3D
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			out = argument.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_relay")
	await kit.open_game()
	Settings.lineup.camera = 0 if OS.get_cmdline_user_args().has("split") else 1
	kit.check(await kit.fight([0, 1], [2], {mode = &"castle", teams = true, wins = 3, toys = false}), "partners against a defender")
	game = kit.main.game
	mode = game.mode
	king = mode.kings[1]
	a = game.fighters[0]
	b = game.fighters[1]
	guard = game.fighters[2]
	brain = game.bots.pop_front()
	kit.check(a.team == b.team and b.team != guard.team, "same side")
	await _partners()
	await _miss()
	await _steal()
	await _range()
	await _friend()
	await kit.finish()


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%s.jpg" % tag), 0.94)


func _grab(on: bool, device := 0) -> void:
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if on else 0.0, device)


func _setup_throw(distance := 12.8) -> void:
	_grab(false)
	_grab(false, 1)
	guard.intent.grab = false
	king.reset()
	var spot := Vector3(6.4, 0.12, -1.55)
	a.spawn(spot, -PI * 0.5)
	b.spawn(spot + Vector3.LEFT * distance, PI * 0.5)
	guard.spawn(Vector3(6.8, 0.15, -8), 0.0)
	king.global_position = spot + Vector3.LEFT * 1.2 + Vector3.UP * king.radius()
	king.linear_velocity = Vector3.ZERO
	await kit.seconds(0.5)
	_grab(true)
	kit.check(await kit.until(func() -> bool: return a.holding() == king, 1.1), "P1 picks up their king")
	await kit.seconds(0.5)


func _partners() -> void:
	await _setup_throw()
	await _photo("00_call")
	_grab(true, 1)
	await kit.frames(4)
	kit.check(king.relay.aim(a) == b and king.relay.aim(a, Vector3.BACK) == null, "aimed at a friend, not sideways")
	await _photo("01_aim")
	await kit.pad(JOY_BUTTON_X)
	kit.check(king.is_flying() and king.relay.target == b and a.holding() == null and b.holding() == null, "out of both players' paws")
	_grab(false)
	await kit.frames(12)
	await _photo("02_flight")
	kit.check(king.global_position.y > 1.7 and absf(king.global_position.x) < 2.8, "a real arc above the bridge")
	var good: bool = await kit.until(func() -> bool: return king.carrier() == b, 1.2)
	kit.check(good and king.by == b and not king.is_flying(), "P2 caught the king with RT")
	await kit.seconds(0.6)
	await _photo("03_received")
	kit.check(b.holding() == king and mode.count("catches") == 1 and mode.count("steals") == 1, "still held, one steal and one catch")
	kit.check(mode.score == [0, 0], "the pass alone earns no point")


func _miss() -> void:
	await _setup_throw()
	await kit.pad(JOY_BUTTON_X)
	_grab(false)
	await kit.seconds(1.2)
	kit.check(mode.count("passes") == 2 and mode.count("catches") == 1 and king.carrier() == null, "no RT, no catch")
	kit.check(b.grip.can_receive() and not king.relay.target and not king.is_flying(), "the receiver is unhurt and the flight has expired")


func _steal() -> void:
	await _setup_throw(8.0)
	guard.spawn(Vector3(0.15, 0.1, -1.55), PI * 0.5)
	await kit.seconds(0.4)
	guard.intent.grab = true
	_grab(true, 1)
	await kit.pad(JOY_BUTTON_X)
	_grab(false)
	kit.check(await kit.until(func() -> bool: return king.carrier() == guard, 0.9), "an alert defender cuts off a short pass")
	kit.check(mode.count("interceptions") == 1 and king.by == guard and b.holding() == null, "credit to the defender")
	await _photo("04_intercept")


func _range() -> void:
	await _setup_throw()
	for index in 4:
		king.eat()
	await kit.frames(6)
	kit.check(king.relay.aim(a) == null and king.relay.reach() < 10.0, "a full king is too heavy for that pass")
	var before: int = mode.count("passes")
	await kit.pad(JOY_BUTTON_X)
	_grab(false)
	kit.check(king.is_flying() and not king.relay.target and mode.count("passes") == before, "out of range, X still lobs him")
	await kit.seconds(0.7)
	kit.check(king.global_position.x > 0.0, "the heavy lob stays short")


func _friend() -> void:
	await _setup_throw()
	# Put a cooperating bot on the receiving end. Give it an actual think cycle.
	b.team = 1
	b.spawn(Vector3(9.2, 0.2, -9.0), 0.0)
	guard.team = 0
	guard.spawn(Vector3(-5.65, 0.1, -1.55), PI * 0.5)
	await kit.seconds(0.45)
	game.bots.append(brain)
	brain.back()
	await kit.pad(JOY_BUTTON_X)
	_grab(false)
	kit.check(await kit.until(func() -> bool: return guard.holding() == king, 1.3), "the bot runs onto the pass")
	kit.check(mode.count("catches") == 2, "bot reception counts too")
