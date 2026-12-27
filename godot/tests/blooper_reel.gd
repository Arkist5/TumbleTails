extends SceneTree
## Multiple genuine hits and one knockout. The edit survives the wipe,
## can be operated by either player and leaves the live match untouched.
## With -- out=<dir>, save rendered views while driving those buttons.

var kit: RefCounted
var main: Node
var game: Node
var show: Node
var out := ""
var one: Node3D
var two: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "reel_film" if out else "reel")
	await kit.open_game()
	if out and not OS.get_cmdline_user_args().has("full"):
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1280, 720) if OS.get_cmdline_user_args().has("small") else Vector2i(1920, 1080)
		await kit.frames(4)
	kit.check(await kit.fight([2, 8], [], {mode = &"stand", wins = 1, toys = false}), "two players")
	main = kit.main
	game = main.game
	show = main._replay_show
	one = game.fighters[0]
	two = game.fighters[1]
	var live: Node = show.tape
	# Stage two exchanges in the middle where the animals can recover.
	one.spawn(Vector3(-1.4, 0.04, 1.25), PI * 0.5)
	two.spawn(Vector3(-0.15, 0.04, 1.25), -PI * 0.5)
	await kit.seconds(1.3)
	await kit.pad(JOY_BUTTON_X)
	await kit.seconds(2.5)
	one.spawn(Vector3(0, 0.04, 1.15), PI * 0.5)
	two.spawn(Vector3(1.26, 0.04, 1.15), -PI * 0.5)
	await kit.frames(60)
	kit.pad_state(JOY_BUTTON_X, true, 1)
	await kit.frames(45)
	kit.pad_state(JOY_BUTTON_X, false, 1)
	await kit.frames(2)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, true)
	await kit.frames(24)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false)
	await kit.seconds(3.45)
	print("Ended exchanges at ", live.now, "s. Kept ", show.reel.kept, " in ", show.reel.peak_us, " us max")
	one.spawn(Vector3(0.65, 0.05, 3.89), 0)
	two.spawn(Vector3(0.71, 0.05, 5.24), PI)
	await kit.frames(80)
	await kit.pad(JOY_BUTTON_X, 0, 53)
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 5), "finisher")
	if not game.winner:
		two.fall_out()
	kit.check(await kit.until(func() -> bool: return show.state == 2, 8), "auto replay")
	await kit.frames(43)
	await kit.pad(JOY_BUTTON_B)
	if not await _at("results"):
		await kit.finish()
		return
	await kit.seconds(1.15)
	var shelf: Array = show.reel.clips
	var count := shelf.size()
	print("REEL ", count, " clips, ", show.reel.peak_us, " us max")
	for cut in shelf:
		print("  ", cut.moment.caption, "  ", cut.star, " ", cut.badge, " ", cut.moment.move, " ", cut.begin, " → ", cut.end, "  ", cut.merit)
	kit.check(not live.running and main._ticket.visible and main._ticket.count == count, "a ticket and the recorder stopped")
	kit.check(count >= 2 and count <= 4, "distinct incidents")
	if count == 0:
		await kit.finish()
		return
	kit.check(shelf[-1].moment.finale and shelf[-1].moment.victim == 1 and shelf[-1].badge == "P1", "the shot that decided the match is last")
	var board: Node = main.page
	var old_wins: Array = game.wins.duplicate()
	var awards: Array = board.awards.duplicate(true)
	var standings: Array = main.honours.recent.duplicate(true)
	var clothes: StringName = board.gift.piece
	var rev: int = main.honours.file.revision
	await _shot("01_podium")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	var choice: int = board.at
	await kit.pad(JOY_BUTTON_Y, 1)
	if not await _at("reel"):
		await kit.finish()
		return
	var page: Node = main.page
	kit.check(page.size == root.get_visible_rect().size, "the reel overlay fills the viewport")
	kit.check(game.visible and not main.hud.visible and not main.stage.visible and not main._ticket.visible and show._camera.current, "only the replay set is visible")
	kit.check(show.tape != live and show.cut == shelf[0] and not game.can_process(), "the clip runs with physics parked")
	await kit.frames(33)
	await _shot("02_first")
	await kit.pad(JOY_BUTTON_A)
	var frame: float = show._at
	await kit.frames(45)
	kit.check(show.frozen and is_equal_approx(frame, show._at), "pause holds a pose")
	await _shot("03_hold")
	if DisplayServer.get_name() == "headless":
		page.destination = ProjectSettings.globalize_path("user://movie_test")
		await kit.pad(JOY_BUTTON_X)
		kit.check(not page.movie and not page._positive and show.frozen and is_equal_approx(frame, show._at), "no screen leaves the selected pose untouched")
	elif out and OS.get_cmdline_user_args().has("movie"):
		print("Root size ", root.size, ", logical ", root.get_visible_rect().size, ", texture ", root.get_texture().get_size())
		page.destination = out.path_join("movies")
		await _movie(true)
		if OS.get_cmdline_user_args().has("close"):
			return
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.frames(9)
	kit.check(not show.frozen and show._at > frame, "P2 resumes")
	# Jump while a ribbon and the stars from a previous knockout are fading.
	var effects: Node = main.effects
	effects._on_knocked_out(one, null, 1.0)
	var stars := weakref(effects._dizzy[one]) as WeakRef
	effects._forget(one)
	effects._on_swung(one, &"haymaker")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER, 1)
	kit.check(stars.get_ref() == null and effects._trails.all(func(trail: Node) -> bool: return trail.is_free()), "no stray stars or ribbons after a cut")
	kit.check(page.at == count - 1 and show.cut == shelf[-1], "LB wraps")
	await kit.frames(37)
	await _shot("04_closer")
	if out and OS.get_cmdline_user_args().has("movie") and not OS.get_cmdline_user_args().has("single"):
		await _movie(false)
	await kit.pad(JOY_BUTTON_Y)
	kit.check(show.fraction() < 0.16, "play the selected clip again")
	await kit.key(KEY_RIGHT)
	kit.check(page.at == 0 and not show.frozen, "keyboard wraps and plays")
	kit.check(await kit.until(func() -> bool: return page.at == count - 1 and show.ended, 30.0), "plays through and stops")
	await _shot("05_end")
	await kit.key(KEY_SPACE)
	kit.check(page.at == 0 and not show.ended, "play all again")
	await kit.key(KEY_ESCAPE)
	kit.check(await kit.until(func() -> bool: return kit.page() == "results" and not main.wipe.busy, 6.0), "back to awards")
	kit.check(main.page == board and main.page.at == choice and main.page.gift.piece == clothes, "same board, cursor and gift")
	kit.check(standings == main.honours.recent and main.honours.file.revision == rev and board.awards == awards and old_wins == game.wins, "no extra awards or wins")
	kit.check(show.tape == live and not show.cut and show._parked.is_empty() and show._bodies.is_empty() and not one.skin._on_tape, "all live state unparked")
	kit.check(main.stage.camera.current and not game.visible and not main.hud.visible and Engine.time_scale == 1.0, "world, time and camera back")
	await kit.frames(35)
	await _shot("06_back")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return game.phase == 3 and main.place == 1 and not main.wipe.busy, 9.0), "rematch")
	kit.check(show.reel.clips.is_empty() and show.tape == live and live.running and not main._ticket.visible, "clean empty reel")
	var spot: Vector3 = one.center()
	kit.axis(JOY_AXIS_LEFT_X, 1.0, 0)
	await kit.frames(25)
	kit.axis(JOY_AXIS_LEFT_X, 0.0, 0)
	kit.check(one.center().distance_to(spot) > 0.45, "first player moves again")
	await kit.finish()


func _movie(first: bool) -> void:
	var page: Node = main.page
	var clip: Node = show.cut
	var stamp: float = show._at
	var prior: float = main.effects.bursts._clock
	if first:
		await kit.pad(JOY_BUTTON_X, 1)
		await kit.frames(6)
		var live: RefCounted = page.movie
		kit.check(live != null and live.active and live.requested > 0, "P2 starts capturing")
		if not live:
			print("SAVE: ", page._status)
			return
		var partial: String = live._movie.path
		if OS.get_cmdline_user_args().has("close"):
			print("QUITTING MID-SAVE ", partial)
			main.close_game()
			return
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
		kit.check(page.movie == live and show.cut == clip, "no skipping in the middle")
		await kit.pad(JOY_BUTTON_B)
		kit.check(not page.movie and not FileAccess.file_exists(partial) and not FileAccess.file_exists(partial + ".part") and not live._worker.is_started(), "B cancelled, encoder and temporary file closed")
		kit.check(show.frozen and is_equal_approx(show._at, stamp) and show.cut == clip and not clip.movie_path, "cancel puts the selected pose back")
		await _shot("movie_cancel")
		var then: float = main.effects.bursts._clock
		await kit.seconds(0.95)
		kit.check(then == main.effects.bursts._clock and then != prior, "particle clock holds too")
		if OS.get_cmdline_user_args().has("resize"):
			var was := root.size
			await kit.pad(JOY_BUTTON_X, 1)
			var resizing: RefCounted = page.movie
			await kit.frames(4)
			var temp: String = resizing._movie.path
			root.size = Vector2i(was.x - 110, was.y - 60)
			await kit.until(func() -> bool: return not page.movie, 5.0)
			kit.check(not page.movie and not page._positive and not FileAccess.file_exists(temp) and not FileAccess.file_exists(temp + ".part"), "resize leaves no half-written video")
			await _shot("movie_resize")
			root.size = was
			await kit.seconds(1.0)
	var began := Time.get_ticks_msec()
	if first:
		await kit.key(KEY_F)
	else:
		await kit.pad(JOY_BUTTON_X)
	var job: RefCounted = page.movie
	if not job:
		kit.check(false, "no movie. " + page._status)
		return
	await kit.until(func() -> bool: return not page.movie or job.requested >= job.frames / 2, 50.0)
	await _shot("movie_progress_%d" % page.at)
	var good: bool = await kit.until(func() -> bool: return not page.movie, 60.0)
	kit.check(good and page._positive and not clip.movie_path.is_empty() and FileAccess.file_exists(clip.movie_path) and not FileAccess.file_exists(clip.movie_path + ".part"), "playable file. " + page._status)
	kit.check(job.peak_queue <= 2 and job.frames == job.requested and not job._worker.is_started(), "bounded handoff and encoder stopped")
	print("MOVIE ", job.name, " ", job.frames, " frames ", job.size, ", ", Time.get_ticks_msec() - began, " ms, peak queue ", job.peak_queue)
	await kit.frames(12)
	kit.check(show.frozen and show.cut == clip and not show.cues.record.is_valid() and (not first or is_equal_approx(show._at, stamp)), "same pose with live audio restored")
	await _shot("movie_saved_%d" % page.at)


func _at(destination: String) -> bool:
	var result: bool = await kit.until(func() -> bool: return kit.page() == destination and not main.wipe.busy, 8.0)
	kit.check(result, "arrived at " + destination)
	return result


func _shot(name: String) -> void:
	if not out:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.96)
