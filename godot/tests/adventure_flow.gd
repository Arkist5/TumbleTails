extends SceneTree
## Crew chart -> real two-view round -> help-up -> expiry -> retry -> service
## bells -> carry -> podium and replay -> next port -> Hard -> chart -> crew.
## Place fighters for the individual exchanges. Controllers drive the moves.
## As elsewhere, use a dedicated user-data directory and --fixed-fps 60.

var kit: RefCounted
var main: Node
var trip: Node
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "expedition_film" if out else "adventure_flow")
	await kit.open_game()
	if out:
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1920, 1080)
	main = kit.main
	Settings.lineup.camera = 0
	await kit.seconds(1.1)
	main.players.sit(0, main.players._pad(0))
	main.players.sit(1, main.players._pad(1))
	var chart: Control = main.pages[&"chart"]
	chart.crew.assign([2, 3])
	main.go(&"chart")
	if not await _at("chart"):
		await kit.finish()
		return
	await kit.pad(JOY_BUTTON_A)
	if not await _fight():
		await kit.finish()
		return
	kit.check(trip.team.size() == 2 and trip.guards.size() == 2 and main.game.eyes.size() == 2, "two split views against two cooks")
	kit.check(trip.struck == 0 and not trip.cake.ready_to_take, "van route starts with a locked cake")
	await kit.seconds(0.68)
	await _shot("01_go")
	await kit.pad(JOY_BUTTON_START, 1)
	await kit.seconds(0.42)
	kit.check(paused and kit.page() == "pause" and main.page.plan_open, "Start to see objectives")
	var frozen: float = trip.elapsed
	await _shot("02_job")
	await kit.pad(JOY_BUTTON_Y, 1)
	kit.check(not main.page.plan_open and is_equal_approx(trip.elapsed, frozen), "Y to controls, level frozen")
	await _shot("03_help")
	await kit.pad(JOY_BUTTON_B, 1)
	await kit.seconds(0.27)
	kit.check(not paused and trip.elapsed > frozen, "back in the kitchen")
	# Stop the cooks interfering while testing individual controls.
	main.game.bots.clear()
	var a: Node3D = trip.team[0]
	var b: Node3D = trip.team[1]
	a.spawn(Vector3(-12, 0.04, 0), PI * 0.5)
	b.spawn(Vector3(-10.5, 0.04, 0), -PI * 0.5)
	await kit.frames(8)
	b.hurt.knock_out(4.2, null)
	await kit.frames(3)
	kit.check(trip.can_rescue(a), "can help up a nearby teammate")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, true)
	await kit.frames(15)
	await _shot("04_revival")
	await kit.frames(19)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false)
	kit.check(trip.revivals == 1 and b.hurt.ko_left <= 0.0, "hold guard for less than half a second")
	await kit.seconds(0.95)
	a.spawn(Vector3(-7.9, -6.8, 3.86), 0.0)
	await kit.until(func() -> bool: return main.game.fallen.has(a), 0.7)
	kit.check(trip.falls == 1 and trip.penalties == 3 and main.game.fallen.has(a), "fall charges three seconds")
	await kit.seconds(1.96)
	kit.check(not main.game.fallen.has(a) and a.center().y > 0.0, "both players stay in")
	main.game.clock = 0.02
	if not await _at("chapter_end"):
		await kit.finish()
		return
	kit.check(not trip.success and not main.passport.cleared(0) and main.passport.stars() == 0, "failure awards no stars or unlocks")
	await _shot("05_try")
	await kit.pad(JOY_BUTTON_A)
	if not await _fight():
		await kit.finish()
		return
	kit.check(trip.falls == 0 and trip.penalties == 0 and trip.revivals == 0 and trip.struck == 0, "clear stats on retry")
	main.game.bots.clear()
	for n in trip.guards.size():
		trip.guards[n].spawn(Vector3(-12, 0, -6.2 + 12.4 * n), 0.0)
	a = trip.team[0]
	b = trip.team[1]
	for i in 3:
		a.spawn(trip.map.biscuits[i] + Vector3.UP * 0.05, 0.0)
		await kit.frames(6)
	kit.check(trip.collected == 3, "three heart biscuits")
	a.spawn(trip.map.bells[0] - Vector3(1.43, -0.04, 0), PI * 0.5)
	b.spawn(trip.map.bells[1] - Vector3(1.4, -0.04, 0), PI * 0.5)
	await kit.frames(20)
	await _shot("06_bells")
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(17)
	kit.check(trip.struck == 1 and not trip.cake.ready_to_take, "punch first bell once")
	await kit.pad(JOY_BUTTON_X, 1)
	await kit.frames(18)
	kit.check(trip.struck == 2 and trip.cake.ready_to_take, "P2 opens birthday order with the second bell")
	await _shot("07_open")
	if not trip.cake.ready_to_take:
		await kit.finish()
		return
	a.spawn(Vector3(13.82, 0.08, 0.0), PI * 0.5)
	b.spawn(Vector3(12.1, 0.08, -1.96), PI * 0.5)
	await kit.frames(27)
	await _shot("08_order")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await kit.frames(28)
	kit.check(trip.cake.carrier() == a and trip.cake.stolen, "RT picks up the cake")
	await _shot("09_taken")
	if not trip.cake.stolen:
		await kit.finish()
		return
	# Last stretch from the edge of the loading zone.
	var finish: Vector3 = trip.map.van + Vector3.RIGHT * 2.9
	a.driver.place(finish)
	a.global_position = finish
	a.facing = -PI * 0.5
	trip.cake.position = finish + Vector3(-1.04, 1.04, 0)
	trip.cake.linear_velocity = Vector3.ZERO
	await kit.frames(6)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	if not await _at("chapter_end"):
		await kit.finish()
		return
	kit.check(trip.success and trip.medal_bits == 7 and main.passport.stars() == 3, "clear banks the three challenges")
	kit.check(main.passport.unlocked(1) and main.passport.unlocked(0, true), "opens Express and Hard")
	kit.check(main.passport.best(0, false, 2) == trip.value and main.passport.best(0, false, 1) == 0, "pair record separate")
	kit.check(main.page.next == 1 and main.page._gift, "offers next stop and a new outfit")
	await _shot("10_earned")
	await kit.pad(JOY_BUTTON_X, 1)
	await kit.seconds(0.31)
	kit.check(Closet.outfit(1).get(&"head") == &"shortcake" and Closet.outfit(0).get(&"head") != &"shortcake", "P2 can wear it alone")
	await _shot("11_wear")
	await kit.pad(JOY_BUTTON_X, 1)
	kit.check(Closet.outfit(1).get(&"head") != &"shortcake", "X again restores the old look")
	kit.check(main._ticket.visible, "highlight available")
	await kit.pad(JOY_BUTTON_Y)
	if await _at("reel"):
		await _shot("12_film")
		await kit.pad(JOY_BUTTON_B)
		await _at("chapter_end")
		kit.check(main.page.trip == trip and main.passport.stars() == 3, "film returns to intact results")
	await kit.pad(JOY_BUTTON_A)
	if not await _at("chart"):
		await kit.finish()
		return
	kit.check(chart.chapter == 1 and chart.crew == [2, 3] and not main.game, "crew on Express, round released")
	await _shot("13_next")
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	await kit.pad(JOY_BUTTON_X)
	await kit.pad(JOY_BUTTON_A)
	if await _fight():
		kit.check(trip.hard and trip.guards.size() == 3 and trip.round_time == 72.0, "Hard has another cook and a shorter clock")
		await _shot("14_hard")
		main.game.bots.clear()
		trip.bells[0].struck(trip.team[0], &"punch", 4.0, trip.bells[0].position, Vector3.RIGHT)
		await kit.frames(7)
		kit.check(trip.window > 7.8 and trip.window < 8.0 and trip.struck == 1, "first Hard bell starts the eight-second window")
		await _shot("15_hurry")
		trip.window = 0.05
		await kit.frames(7)
		kit.check(trip.struck == 0 and not trip.cake.ready_to_take and trip.bells[0].enabled and trip.bells[1].enabled, "miss the window and both bells relatch")
		await kit.pad(JOY_BUTTON_START)
		await kit.seconds(0.46)
		for n in 4:
			await kit.pad(JOY_BUTTON_DPAD_DOWN)
		await kit.pad(JOY_BUTTON_A)
		if await _at("chart"):
			kit.check(chart.chapter == 0 and chart.hard and chart.crew == [2, 3] and not paused, "map from pause keeps the challenge and pair")
			await kit.pad(JOY_BUTTON_B)
			if await _at("lineup"):
				kit.check(main.page.adventure and main.players.count() == 2, "still sitting together")
	await kit.finish()


func _fight() -> bool:
	var reached: bool = await kit.until(func() -> bool: return main.game != null and main.game.phase == 3, 14.0)
	kit.check(reached, "round starts")
	if reached:
		trip = main.game.mode
	return reached


func _at(page: String) -> bool:
	var reached: bool = await kit.until(func() -> bool: return kit.page() == page, 16.0)
	kit.check(reached, "reached " + page)
	if reached:
		await kit.seconds(1.08)
	return reached


func _shot(name: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.97)
