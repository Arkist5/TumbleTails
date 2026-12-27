extends SceneTree
## A far shot over a bomb and the hand-off between the two catapult seats.
## Keep the same 16 m limit as the full match, also with a second impulse.

var kit: RefCounted
var game: Node
var cat: Node3D
var king: RigidBody3D
var rider: Node3D
var gunner: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "castle_clearance")
	await kit.open_game()
	Settings.lineup.camera = 1
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "start")
	game = kit.main.game
	rider = game.fighters[0]
	gunner = game.fighters[1]
	cat = game.arena.catapults[0]
	king = game.mode.kings[1]
	await _launch(false)
	await _launch(true)
	await _mat()
	await kit.finish()


func _launch(boom: bool) -> void:
	cat.reset()
	king.go_home(&"start")
	king.global_position = cat.spoon() + Vector3.UP * (king.radius() + 0.06)
	king.linear_velocity = Vector3.ZERO
	king.reset_physics_interpolation()
	await kit.frames(5)
	var goal: Vector3 = cat.spoon() + Vector3(33.4, 0, 12.0).normalized() * 35.5 + Vector3.UP * 3
	cat.aim = goal
	cat._move_ring(Vector2.ZERO, 0.01)
	kit.check(cat.is_loaded() and absf(cat.aim.x - goal.x) < 0.01, "ready at full reach")
	cat.fire_now(gunner)
	await kit.frames(6)
	if boom:
		var bomb: Node3D = game.mode.pumpkins()[0]
		bomb.global_position = king.global_position - Vector3.UP * 1.4
		bomb._go_off()
	var peak := 0.0
	var mark := Vector3.INF
	for frame in 193:
		await process_frame
		var pos := king.global_position
		peak = maxf(peak, pos.y)
		if pos.y < 4.0 and king.linear_velocity.y < -0.5:
			mark = pos
			break
	kit.check(peak > 9 and peak < 16.0, "%s reached %.2f m" % ["the bomb-assisted launch" if boom else "the ordinary shot", peak])
	kit.check(mark.is_finite(), "the hamster comes down again")
	if not boom:
		kit.check(Vector2(mark.x - goal.x, mark.z - goal.z).length() < 1.7, "the ordinary shot still hits the ring at %s" % mark)
	else:
		kit.check(absf(mark.x) < 31.0, "the blast cannot launch him beyond the entire castle")
	king.go_home(&"start")
	await kit.frames(35)


func _mat() -> void:
	cat.reset()
	gunner.spawn(cat.mat() + Vector3.UP * 0.1, PI * 0.5)
	kit.check(await kit.until(func() -> bool: return cat.riders[1] == gunner, 1.0), "stand on an empty mat")
	kit.check(game.mode.prompt(gunner) == &"guard", "the mat tells a person how to step off")
	rider.spawn(cat.spoon() + Vector3.UP * 0.1, PI * 0.5)
	kit.check(await kit.until(func() -> bool: return cat.riders[0] == rider, 1.0), "a passenger joins the gunner")
	kit.check(game.mode.prompt(gunner) == &"punch" and game.mode.prompt(rider) == &"guard", "the gunner, not the passenger, fires")
	var bot: RefCounted = load("res://front/bots/bot.gd").new(rider, game, 1)
	game.bots.append(bot)
	bot.begin_round()
	cat.wanted = cat.aim
	await kit.seconds(1.1)
	kit.check(cat.full >= 1.0 and cat.riders[0] == rider, "an automatic passenger cannot override a human aim")
	await kit.pad(JOY_BUTTON_X, 1)
	kit.check(cat.full < 0.3 and not cat.rides(rider), "the human launches the rider")
	var autopilot: RefCounted = load("res://front/bots/bot.gd").new(gunner, game, 1)
	game.bots.append(autopilot)
	autopilot.begin_round()
	kit.check(await kit.until(func() -> bool: return not cat.rides(gunner), 1.25), "an automatic seat lets go of an empty mat")
