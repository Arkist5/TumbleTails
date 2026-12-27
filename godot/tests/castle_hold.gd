extends SceneTree
## An exhausting tie with two players already holding opposite kings.
## Only possessions in overtime count, even after drops and restarts.

var kit: RefCounted
var out := ""
var mode: Node
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_hold")
	await kit.open_game()
	Settings.lineup.camera = int(OS.get_cmdline_user_args().has("shared"))
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "two rivals in the castles")
	game = kit.main.game
	mode = game.mode
	await _take_both()
	await kit.frames(40)
	kit.check(mode.held == [0.0, 0.0], "nothing carried over from regulation")
	game.clock = 0.1
	kit.check(await kit.until(func() -> bool: return mode.golden, 2.0), "level at the horn")
	await kit.seconds(0.85)
	kit.check(kit.main.sound.announcer.said.has("castle_race"), "explain the hold or delivery rule in the first overtime")
	await _photo("00_call")
	await kit.seconds(3.2)
	kit.check(absf(mode.held[0] - mode.golden_age) < 0.02 and is_equal_approx(mode.held[0], mode.held[1]), "two independent clocks, exactly once per tick")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0, 0)
	await kit.frames(10)
	var kept: float = mode.held[0]
	await kit.seconds(1.2)
	kit.check(mode.held[0] == kept and mode.held[1] > kept + 1.0, "a loose king earns no time, previous time stays")
	await _photo("01_ahead")
	await kit.pad(JOY_BUTTON_START)
	await kit.frames(21)
	var paused_at: Array = mode.held.duplicate()
	await kit.pad(JOY_BUTTON_Y)
	await kit.frames(12)
	kit.check(paused and mode.held == paused_at, "pause and open the battle plan without running a clock")
	await _photo("02_plan")
	await kit.pad(JOY_BUTTON_A)
	await kit.frames(6)
	kit.check(not paused, "resume the tie")
	kit.check(await kit.until(func() -> bool: return mode.held[1] >= mode.HOLD, 9.0), "a full twelve seconds")
	kit.check(mode.count("holds") == 1 and mode.score == [0, 1] and mode._last == game.fighters[1], "red alone wins with the right carrier")
	kit.check(mode._brought.is_empty() and not kit.main.book.earned.has(&"castle_deliver"), "no free cushion sticker")
	await kit.seconds(0.56)
	await _photo("03_won")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0, 1)
	kit.check(await kit.until(func() -> bool: return game.winner != null, 5.0), "winner declared")
	kit.check(game.winner == game.fighters[1] and mode.count("points") == 1, "one point, one winner")
	kit.check(await kit.until(func() -> bool: return kit.page() == "results" and not kit.main.wipe.busy, 14.0), "reach results")
	if kit.failures:
		await kit.finish()
		return
	kit.main.go(&"rematch")
	kit.check(await kit.until(func() -> bool: return game.phase == 3 and not kit.main.wipe.busy, 10.0), "rematch")
	kit.check(not mode.golden and mode.held == [0.0, 0.0] and mode.count("holds") == 0, "fresh clocks on rematch")
	await _take_both()
	game.clock = 0.01
	await kit.frames(8)
	mode.held.fill(mode.HOLD - 0.08)
	await kit.frames(36)
	kit.check(mode.held.min() >= mode.HOLD and mode.score == [0, 0], "same-tick tie gives neither colour priority")
	await _photo("04_tie")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0, 1)
	await kit.frames(14)
	kit.check(mode.score == [1, 0] and mode.count("holds") == 1 and mode._last == game.fighters[0], "blue wins by saving its grip")
	await kit.finish()


func _take_both() -> void:
	for seat in 2:
		var king: Node3D = mode.kings[1 - seat]
		var beside: Vector3 = king.home + Vector3(-1.25 if seat == 0 else 1.25, 0.12, 0)
		game.fighters[seat].spawn(beside, PI * 0.5 if seat == 0 else -PI * 0.5)
	await kit.seconds(0.44)
	for seat in 2:
		kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0, seat)
	kit.check(await kit.until(func() -> bool: return mode.kings[0].is_stolen() and mode.kings[1].is_stolen(), 1.75), "both controllers steal a king with RT")


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(tag + ".jpg"), 0.96)
