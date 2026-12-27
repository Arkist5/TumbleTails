extends SceneTree
## The goal that wins a game of Paw Ball is shown again: the kick, and the ball going in. A game that
## is over because the time ran out has nothing to show.

const PLAYING := 2
const PLAY := 1

var kit: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "replay_goal")
	await kit.open_game()
	await kit.fight([0, 1], [], {mode = &"ball", wins = 1})
	var main: Node = kit.main
	var game: Node = main.game
	var show: Node = main._replay_show
	var ball: RigidBody3D = game.mode.ball
	game.bots.clear()
	await kit.until(func() -> bool: return game.mode.stage == PLAY, 6.0)
	await kit.seconds(1.5)
	var one: Node3D = game.fighters[0]
	ball.place(Vector3(5.5, 0.9, 0.5))
	one.spawn(Vector3(3.9, 0.05, 0.5), PI / 2.0)
	await kit.frames(50)
	ball.struck(one, &"kick", 8.0, ball.global_position, Vector3.RIGHT)
	kit.check(await kit.until(func() -> bool: return game.mode.score[0] == 1, 4.0), "a kick goes in")
	kit.check(await kit.until(func() -> bool: return show.state == PLAYING, 8.0), "the goal is shown again")
	var moment: RefCounted = show.moment
	kit.check(moment != null and moment.move == &"shot" and moment.by == 0 and moment.team == 0, "it knows the shot and who took it")
	var mesh: Node3D = ball.look._mesh
	var places: Array[Vector3] = []
	var out_of_sight := 0
	var frames := 0
	var truth := ball.global_transform
	while show.state == PLAYING and frames < 400:
		await process_frame
		frames += 1
		if show.state != PLAYING:
			break
		places.append(mesh.global_position)
		var spot: Vector2 = show._camera.unproject_position(mesh.global_position)
		if show._camera.is_position_behind(mesh.global_position) or not root.get_visible_rect().has_point(spot):
			out_of_sight += 1
	print("  %d frames, ball from %s to %s, out of the picture in %d" % [frames, places[0].snapped(Vector3.ONE * 0.1), places[-1].snapped(Vector3.ONE * 0.1), out_of_sight])
	kit.check(frames > 100 and frames < 280, "for two to four and a half seconds")
	kit.check(places[0].distance_to(Vector3(5.5, 0.8, 0.5)) < 0.6 and places[-1].x > 10.0, "from the kick into the net")
	kit.check(out_of_sight == 0, "the ball never leaves the picture")
	kit.check(ball.global_transform == truth and game.mode.score == [1, 0], "ball and score untouched")
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 8.0), "then the podium")
	await kit.seconds(1.5)
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return main.place == 1 and game.phase == 3 and game.mode.stage == PLAY, 9.0), "a rematch starts")
	await kit.seconds(0.6)
	kit.check(mesh.global_position.distance_to(ball.global_position) < 0.6 and not ball.freeze, "with the ball in play")
	_shoot_in(ball, game.fighters[1])
	await kit.until(func() -> bool: return game.mode.score[1] == 1, 4.0)
	kit.check(await kit.until(func() -> bool: return show.state == PLAYING, 8.0), "the other side's goal is shown too")
	await kit.frames(50)
	await kit.pad(JOY_BUTTON_X)
	kit.check(await kit.until(func() -> bool: return show.state != PLAYING, 0.3), "a button ends it")
	await kit.until(func() -> bool: return kit.page() == "results", 8.0)
	await kit.seconds(1.5)
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return main.place == 1 and game.phase == 3 and game.mode.stage == PLAY, 9.0)
	game.mode.score[0] = 1
	await kit.seconds(1.0)
	game.mode.time_up()
	var seen := [false]
	await kit.until(func() -> bool:
		seen[0] = seen[0] or show.state != 0
		return kit.page() == "results", 8.0)
	kit.check(kit.page() == "results" and not seen[0], "no goal at the end, no replay")
	kit.check(Engine.time_scale == 1.0, "and time runs normally")
	await kit.finish()


func _shoot_in(ball: RigidBody3D, by: Node3D) -> void:
	ball.place(Vector3(-9.4, 1.0, 0), Vector3(-14.0, 0.5, 0))
	ball.note(by)
