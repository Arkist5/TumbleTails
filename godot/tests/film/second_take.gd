extends SceneTree
## Real gameplay replays filmed at the same points either side of contact.
## With "live", bots play a complete match. Otherwise a staged last blow
## makes repeatable camera comparisons possible.

var kit: RefCounted
var game: Node
var show: Node
var out := ""
var mode := "stand"
var level := "ruins"
var puppet := false
var chosen := 317
var stars := 1
var frames := 0
var lost := 0
var edge := 0
var under := 0
var nearest := INF
var worst := 0.0
var raw := []
var hold := 0
var split := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		elif word.begins_with("mode="):
			mode = word.trim_prefix("mode=")
		elif word.begins_with("level="):
			level = word.trim_prefix("level=")
		elif word.begins_with("seed="):
			chosen = int(word.trim_prefix("seed="))
		elif word.begins_with("wins="):
			stars = int(word.trim_prefix("wins="))
		elif word.begins_with("hold="):
			hold = int(word.trim_prefix("hold="))
		elif word == "live":
			puppet = true
		elif word == "split":
			split = true
	kit = load("res://tests/front_kit.gd").new(self, "second_take_%s_%d" % [level, chosen])
	await kit.open_game()
	seed(chosen)
	var setup: GDScript = load("res://front/match/match_setup.gd")
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.camera = 0 if split else 1
	var bots := [0, 1, 3, 4, 10, 11] if puppet else []
	var options := {mode = StringName(mode), arena = setup.level_named(StringName(level)), level = 2, wins = stars, toys = puppet}
	kit.check(await kit.fight([2, 8], bots, options, puppet), "open")
	game = kit.main.game
	show = kit.main._replay_show
	var recorded := 0
	for round in 28:
		if not puppet:
			await _finish()
		if not await kit.until(func() -> bool:
			game._alone = 0.0
			return show.state == 2 or game.phase == 5 or game.round_number > round + 1, 250):
			break
		if show.state == 2:
			await _take(recorded)
			recorded += 1
		if game.winner:
			break
		if not await kit.until(func() -> bool: return game.phase == 3, 9.0):
			break
	kit.check(recorded > 0, "filmed %d finished rounds" % recorded)
	await kit.until(func() -> bool: return kit.page() == "results" and not kit.main.wipe.busy, 10.0)
	if hold:
		await kit.frames(hold)
	if out != "":
		FileAccess.open(out.path_join("moments.json"), FileAccess.WRITE).store_string(JSON.stringify(raw, "  "))
		await _photo("podium")
	await kit.finish()


func _finish() -> void:
	var one: Node3D = game.fighters[0]
	var two: Node3D = game.fighters[1]
	if mode == "ball":
		await kit.until(func() -> bool: return game.mode.stage == 1, 6.0)
		var ball: RigidBody3D = game.mode.ball
		ball.place(Vector3(5.5, 0.9, 0.5))
		one.spawn(Vector3(3.9, 0.05, 0.5), PI * 0.5)
		two.spawn(Vector3(8, 0.05, -1.2), -PI * 0.5)
		await kit.frames(68)
		ball.struck(one, &"kick", 8.0, ball.global_position, Vector3.RIGHT)
		return
	one.spawn(Vector3(0.65, 0.05, 3.89), 0)
	two.spawn(Vector3(0.71, 0.05, 5.24), PI)
	await kit.frames(83)
	kit.pad_state(JOY_BUTTON_X, true)
	await kit.frames(53)
	kit.pad_state(JOY_BUTTON_X, false)
	await kit.frames(31)
	if game.phase == 3 and not game.fallen and two.is_grounded():
		two.take_hit(one, &"haymaker", 16.0, two.center(), Vector3(0.1, 0.4, 1.0).normalized())
	if not await kit.until(func() -> bool: return game.phase != 3, 5.0):
		two.fall_out()


func _take(number: int) -> void:
	frames = 0
	lost = 0
	edge = 0
	under = 0
	worst = 0.0
	nearest = INF
	var check := [-0.5, -0.25, -0.07, 0.0, 0.035, 0.08, 0.16, 0.29, 0.42, 0.65, 0.89, 1.16, 1.45, 1.9]
	var shot := 0
	var take := {round = game.round_number, move = show.moment.move, who = show.moment.victim, by = show.moment.by, move_at = show.moment.at, in_at = show._begin, out_at = show._end, flight = show.moment.out_at - show.moment.at, clear = show.shot.clear, power = show.moment.power, cost = show.tape.cost, tracks = show.tape.tracks.size(), sparks = show.tape.sparks.size()}
	while show.state == 2 and frames < 350:
		var now: float = show._at - show.moment.at
		_measure()
		if out and shot < check.size() and now >= check[shot]:
			await _photo("clip_%02d_%02d" % [number, shot])
			shot += 1
		frames += 1
		await process_frame
	take.merge({frames = frames, lost = lost, margin = edge, close = nearest, worst = worst, thin = under})
	raw.append(take)
	print("TAKE ", JSON.stringify(take))


func _measure() -> void:
	var cam: Camera3D = show._camera
	var victim: int = show.moment.victim
	var point: Vector3 = show.tape.middle(victim, show._at)
	var rect := root.get_visible_rect()
	var spot := cam.unproject_position(point) / rect.size
	var distance := point.distance_to(cam.global_position)
	nearest = minf(nearest, distance)
	if show.tape.is_seen(victim, show._at):
		if cam.is_position_behind(point) or spot.y < 0.055 or spot.y > 0.945 or spot.x < 0.0 or spot.x > 1.0:
			lost += 1
		if spot.y < 0.18 or spot.y > 0.82 or spot.x < 0.1 or spot.x > 0.9:
			edge += 1
		worst = maxf(worst, absf(spot.y - 0.5))
		if distance < 2.25:
			under += 1


func _photo(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.95)
