extends SceneTree
## Film real, short, repeatable scoring plays. Run each with the normal
## results screen. Party Mix is an extra case for the travelling board.
## --headless --fixed-fps 60 -s tests/reel_modes.gd -- game=castle
## Use a window and out=... for sampled pictures.
const EXPECT := {
	"castle": ["launch", "catch", "delivery"], "boss": ["nose"],
	"ball": ["shot"], "crown": ["crown", "crown_win"], "party": ["crown_win"],
	"tick": ["tick", "bomb"]
}
const CastleMap := preload("res://modes/castle/castle_map.gd")
const Settings := preload("res://front/app/settings.gd")

var kit: RefCounted
var main: Node
var game: Node
var show: Node
var mode: Node
var a: Node3D
var b: Node3D
var which := "castle"
var out := ""
var party := false
var split := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		if arg.begins_with("game="):
			which = arg.trim_prefix("game=")
		if arg == "split":
			split = true
	party = which == "party"
	kit = load("res://tests/front_kit.gd").new(self, "reel_%s_%s" % [which, "film" if out else "test"])
	await kit.open_game()
	main = kit.main
	if out and not OS.get_cmdline_user_args().has("full"):
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1440, 1080) if OS.get_cmdline_user_args().has("tablet") else Vector2i(1920, 1080)
		await kit.frames(4)
	seed(776)
	Settings.lineup.camera = 0 if split else 1
	if party:
		await _party()
	else:
		var bots := [2] if which == "castle" else []
		kit.check(await kit.fight([11, 1], bots, {mode = StringName(which), teams = which == "castle", toys = false, wins = 1, level = 0}), "started " + which)
	game = main.game
	show = main._replay_show
	mode = game.mode
	game.bots.clear()
	a = game.fighters[0]
	b = game.fighters[1]
	await kit.frames(32)
	match which:
		"castle": await _castle()
		"crown", "party": await _crown()
		"ball": await _ball()
		"tick": await _tick()
		"boss": await _boss()
	await _reel()
	await kit.finish()


func _party() -> void:
	Settings.lineup.bots = 0
	main.players.sit(0, main.players.call(&"_pad", 0))
	main.players.sit(1, main.players.call(&"_pad", 1))
	var animals: Array[int] = [11, 1]
	main.start_party(animals)
	await kit.until(func() -> bool: return kit.page() == "party" and not main.wipe.busy, 8.0)
	var order: Array = main.party.games
	var index := order.find_custom(func(entry: Dictionary) -> bool: return entry.mode == &"crown")
	var swap: Dictionary = order[0]
	order[0] = order[index]
	order[index] = swap
	order[0].arena = 0
	await kit.seconds(0.7)
	main.page._go.click()
	kit.check(await kit.until(func() -> bool: return main.game and main.game.phase == 3 and not main.wipe.busy, 10.0), "party starts with Crown Rush")


func _castle() -> void:
	var cat: Node3D = game.arena.catapults[0]
	a.spawn(cat.seat_at(0) + Vector3.UP * 0.1, PI * 0.5)
	kit.check(await kit.until(func() -> bool: return cat.riders[0] == a, 1.5), "boarded a catapult")
	await kit.seconds(0.7)
	await kit.pad(JOY_BUTTON_X)
	var high := 0.0
	for i in 178:
		await process_frame
		high = maxf(high, a.global_position.y)
	kit.check(high > 5.0 and mode.count("shots") == 1, "launched one rider %.1f m high" % high)
	var king: RigidBody3D = mode.kings[1]
	var spot := Vector3(6.4, 0.12, -1.55)
	a.spawn(spot, -PI * 0.5)
	b.spawn(spot + Vector3.LEFT * 12.8, PI * 0.5)
	king.reset()
	king.global_position = spot + Vector3.LEFT * 1.2 + Vector3.UP * king.radius()
	king.linear_velocity = Vector3.ZERO
	await kit.frames(32)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0, 0)
	kit.check(await kit.until(func() -> bool: return a.holding() == king, 1.3), "lifted the king")
	await kit.frames(40)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0, 1)
	await kit.frames(5)
	await kit.pad(JOY_BUTTON_X)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0, 0)
	kit.check(await kit.until(func() -> bool: return b.holding() == king, 1.3), "caught a long pass")
	await kit.seconds(1.5)
	# Stage the last few metres of the return on the blue balcony.
	var dist: Vector3 = CastleMap.at(0, CastleMap.CUSHION) + Vector3(3.6, 0.1, 0) - b.driver.global_position
	b.driver.global_position += dist
	for body in b.body.bodies:
		body.global_position += dist
	king.global_position += dist
	await kit.seconds(1.15)
	for i in 210:
		if mode.score[0] == 1:
			break
		_move_left()
		await process_frame
	kit.check(mode.score[0] == 1, "a cushion delivery")
	_still()
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0, 1)


func _move_left() -> void:
	var yaw: float = game.yaw_of(b)
	kit.axis(JOY_AXIS_LEFT_X, -cos(yaw), 1)
	kit.axis(JOY_AXIS_LEFT_Y, -sin(yaw), 1)


func _still() -> void:
	kit.axis(JOY_AXIS_LEFT_X, 0.0, 1)
	kit.axis(JOY_AXIS_LEFT_Y, 0.0, 1)


func _crown() -> void:
	kit.check(await kit.until(func() -> bool: return mode.crown.where == 2, 6.0), "crown is down")
	await kit.seconds(0.7)
	var place: Vector3 = mode.crown.global_position
	b.spawn(place + Vector3.RIGHT * 2.0 + Vector3.UP * 0.3, -PI * 0.5)
	await kit.frames(40)
	for i in 120:
		if mode.crown.wearer == b:
			break
		_move_left()
		await process_frame
	kit.check(mode.crown.wearer == b, "P2 picks up the crown")
	_still()
	await kit.seconds(1.95)
	mode.held[1] = 19.0
	await kit.frames(29)
	await kit.pad(JOY_BUTTON_Y, 1)


func _ball() -> void:
	var ball: RigidBody3D = mode.ball
	await kit.until(func() -> bool: return mode.stage == 1, 6.0)
	await kit.seconds(1.5)
	ball.place(Vector3(5.5, 0.9, 0.5))
	a.spawn(Vector3(3.9, 0.05, 0.5), PI / 2.0)
	await kit.frames(56)
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func() -> bool: return mode.score[0] == 1, 2.0):
		ball.place(Vector3(5.5, 0.9, 0.5))
		await kit.frames(35)
		ball.struck(a, &"kick", 8.0, ball.global_position, Vector3.RIGHT)
	kit.check(await kit.until(func() -> bool: return mode.score[0] == 1, 3.0), "P1 kicks a goal")


func _tick() -> void:
	kit.check(await kit.until(func() -> bool: return not mode.bombs.is_empty(), 5.0), "a bomb")
	var bomb: Node = mode.bombs[0]
	await kit.seconds(1.4)
	var from: Node = bomb.carrier
	var to: Node = b if from == a else a
	var spot: Vector3 = game.arena.spawn_points()[0].origin
	from.spawn(spot, PI * 0.5)
	to.spawn(spot + Vector3.RIGHT * 1.25, -PI * 0.5)
	await kit.seconds(0.92)
	await kit.pad(JOY_BUTTON_X, from.seat)
	kit.check(await kit.until(func() -> bool: return bomb.carrier == to, 0.6), "a light tap passes the bomb")
	bomb.left = 2.45
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 4.0), "carrier goes up in smoke")


func _boss() -> void:
	var boss: Node = mode.boss
	for i in 3:
		await kit.until(func() -> bool: return boss.act == null or not boss.act.tough, 12.0)
		boss.hurt(a, boss.hp + 5.0, boss.rig.head_middle(), Vector3.FORWARD, false)
		await kit.frames(3)
	await kit.seconds(1.3)
	var spot: Vector3 = boss.rig.head_middle()
	var outwards: Vector3 = boss.rig.facing()
	b.spawn(Vector3(spot.x, 0.14, spot.z) + outwards * 1.9, atan2(-outwards.x, -outwards.z))
	await kit.frames(53)
	await kit.pad(JOY_BUTTON_X, 1)
	if not await kit.until(func() -> bool: return boss.done, 0.48):
		boss.rig.head_part.struck(b, &"punch", 8.0, spot, -outwards)
	kit.check(await kit.until(func() -> bool: return boss.done, 1.0), "P2 taps the nose")


func _reel() -> void:
	var board := "party" if party else "results"
	print("Visible area ", root.get_visible_rect().size, " output ", root.size)
	if not await kit.until(func() -> bool: return kit.page() == board and not main.wipe.busy, 22.0):
		kit.check(false, "no podium after " + which)
		return
	await kit.seconds(0.82)
	var shelf: Array = show.reel.clips
	var names := shelf.map(func(c: Node) -> String: return c.moment.move)
	var bank := load("res://front/sound/bank.gd") as GDScript
	kit.check(show.cues.CONTACT.values().all(func(f: String) -> bool: return bank.has(f)), "every action has a real sound")
	print("Auto ", show.shown, "  Reel ", names, "  peak copy ", show.reel.peak_us, " us")
	kit.check(show.shown == (0 if which == "boss" else 1), "decisive play shown once when appropriate")
	for move in EXPECT[which]:
		kit.check(names.has(move), "saved " + move)
	await _shot("podium")
	if shelf.is_empty():
		return
	var wins: Array = game.wins.duplicate()
	var stars: Array = main.party.stars.duplicate() if party else []
	var revision: int = main.honours.file.revision
	await kit.pad(JOY_BUTTON_Y, 1)
	if not await kit.until(func() -> bool: return kit.page() == "reel" and not main.wipe.busy, 8.0):
		kit.check(false, "no reel from " + board)
		return
	for i in shelf.size():
		var take: Node = shelf[i]
		if not await kit.until(func() -> bool: return show.cut == take, 8.0):
			kit.check(false, "next clip never arrived")
			break
		if take.moment.team >= 0:
			var t: float = take.moment.at
			print("goal by ", take.moment.by, " lens ", take.shot.from, " ball ", take.tape.middle(take.moment.victim, t), " P1 ", take.tape.middle(0, t), " P2 ", take.tape.middle(1, t))
		if which == "boss":
			kit.check(mode.boss.rig._holes[0].w == 0.0, "no holes from the live players in the boss close-up")
		var misses := 0
		var clocks := 0
		var strings := 0
		var clipped := 0
		var visible_frames := 0
		var frames := 0
		var short := INF
		var far := 0.0
		var photo := 0
		var contact := false
		var sample := [0.07, 0.24, 0.38, 0.51, 0.67, 0.81, 0.93, 0.985]
		while show.cut == take and not show.ended and frames < 600:
			var pos: Vector3 = take.tape.middle(take.moment.victim, show._at)
			var camera: Camera3D = show._camera
			var distance := pos.distance_to(camera.global_position)
			short = minf(short, distance)
			far = maxf(far, distance)
			if take.tape.is_seen(take.moment.victim, show._at):
				visible_frames += 1
				var screen: Vector2 = camera.unproject_position(pos) / root.get_visible_rect().size
				if camera.is_position_behind(pos) or screen.y < 0.09 or screen.y > 0.91 or screen.x < 0 or screen.x > 1.0:
					if misses == 0:
						print("first miss ", screen, " root ", root.get_visible_rect().size, " viewport ", camera.get_viewport().get_visible_rect().size, " at ", show.fraction())
					misses += 1
			if take.moment.move in [&"tick", &"bomb"]:
				for clock: Node in show._bombs._stand_ins.values():
					if not clock.is_visible_in_tree():
						continue
					clocks += 1
					var pos_clock: Vector2 = camera.unproject_position(clock._look.global_position) / root.get_visible_rect().size
					if pos_clock.y < 0.09 or pos_clock.y > 0.91 or pos_clock.x < 0.0 or pos_clock.x > 1.0:
						clipped += 1
					if clock._string.visible:
						strings += 1
			if not contact and show._at >= take.moment.at:
				contact = true
				await _shot("%02d_%s_hit" % [i, take.moment.move])
			if photo < sample.size() and show.fraction() >= sample[photo]:
				await _shot("%02d_%s_%02d" % [i, take.moment.move, photo])
				photo += 1
			frames += 1
			await process_frame
		print("TAKE %d %s %.2f s, %d/%d frames missed, distance %.2f..%.2f" % [i, take.moment.move, take.end - take.begin, misses, visible_frames, short, far])
		if take.moment.move in [&"tick", &"bomb"]:
			kit.check(clocks > 28 and strings == clocks and clipped == 0, "clock on its string, %d/%d frames out" % [clipped, clocks])
		if take.moment.move == &"launch":
			kit.check(far < 9.0, "followed the flight all the way across")
		kit.check(frames >= 35 and frames < 600 and visible_frames > 24 and misses == 0, "clear play " + String(take.moment.move))
	if out and OS.get_cmdline_user_args().has("movie"):
		main.page.destination = out.path_join("movies")
		for i in shelf.size():
			await _save_clip(i)
	await kit.pad(JOY_BUTTON_B)
	await kit.until(func() -> bool: return kit.page() == board and not main.wipe.busy, 5.0)
	kit.check(kit.page() == board and wins == game.wins and revision == main.honours.file.revision and Engine.time_scale == 1.0, "same results, game clock restored")
	if party:
		kit.check(main.party.at == 1 and stars == main.party.stars and main._ticket.visible, "no second stars, ticket still available")
		await kit.seconds(0.6)
		main.page._go.click()
		kit.check(await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy, 12.0), "continued into the next game")
		kit.check(main._replay_show.reel.clips.is_empty() and main.party.at == 1, "new reel for the next game")


func _save_clip(index: int) -> void:
	var page: Node = main.page
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER, 1)
	kit.check(page.at == index, "went to clip %d" % index)
	await kit.frames(26)
	var clip: Node = show.cut
	var begin := Time.get_ticks_msec()
	await kit.pad(JOY_BUTTON_X)
	var done: bool = await kit.until(func() -> bool: return not page.movie, 75.0)
	if not done:
		kit.check(false, "saving still running")
		await kit.pad(JOY_BUTTON_B)
		return
	kit.check(show.cut == clip and show.frozen and page._positive and FileAccess.file_exists(clip.movie_path), "saved %s in %d ms" % [clip.moment.move, Time.get_ticks_msec() - begin])
	await _shot("saved_%d" % index)


func _shot(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(tag + ".jpg"), 0.95)
