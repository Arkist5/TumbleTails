extends SceneTree
## Real menu input from Home through the crew and back, without loading a
## chapter. Populate only the isolated chart for the second batch of pictures.

var kit: RefCounted
var out := ""
var chart: Control
var main: Node
var sizes := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		if word == "sizes":
			sizes = true
	kit = load("res://tests/front_kit.gd").new(self, "chart_film" if out else "adventure_chart")
	await kit.open_game()
	if out:
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1920, 1080)
	main = kit.main
	chart = main.pages[&"chart"]
	kit.check(not chart.studio, "no extra viewport at Home")
	await kit.seconds(1.4)
	await _shot("01_home")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(main.page.at == 6, "right to Adventure")
	await kit.seconds(0.36)
	await _shot("02_adventure")
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(0.85)
	if kit.page() != "lineup":
		kit.check(false, "reached line-up")
		await kit.finish()
		return
	kit.check(main.page.adventure, "same animal and outfit page")
	await _shot("03_solo")
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_A)
	kit.check(main.page.everyone_ready(), "two players")
	await kit.seconds(0.6)
	await _shot("04_crew")
	await kit.pad(JOY_BUTTON_A)
	if not await _at("chart"):
		await kit.finish()
		return
	kit.check(chart.crew.size() == 2 and chart.chapter == 0 and not main.stage.visible and chart.studio, "two ready at Bakery")
	kit.check(chart.studio.islands.size() == 6, "six carved ports")
	kit.check(main.sound.music.track == "music_chart", "chart gets its own tune")
	for port: MeshInstance3D in chart.studio.islands:
		for face in port.mesh.get_surface_count():
			kit.check(port.get_active_material(face).vertex_color_use_as_albedo, "%s surface %d has paint" % [port.name, face])
	await kit.seconds(0.85)
	await _shot("05_bakery")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT, 1)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.seconds(0.55)
	kit.check(kit.page() == "chart" and chart.chapter == 1 and chart._go.disabled, "preview a locked chapter without leaving")
	await _shot("06_locked")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	await kit.pad(JOY_BUTTON_X)
	kit.check(chart.chapter == 0 and not chart.hard, "clear before Hard")
	var before: int = Settings.lineup.camera
	await kit.pad(JOY_BUTTON_Y)
	kit.check(Settings.lineup.camera == 1 - before, "switch views")
	kit.check(chart._camera_note>chart.clock,"explain the difference")
	await _shot("06_shared")
	await kit.pad(JOY_BUTTON_Y)
	await _shot("06_split")
	for n in 6:
		if out:
			chart._choose(n, false)
			await kit.seconds(.65)
			await _shot("06_story_%d"%n)
		main.passport.stamp(n, false, 2, [7, 4, 1, 3, 6, 3][n], 95 if n == 2 else 37500)
		if not n % 2:
			main.passport.stamp(n, true, 2, 2, 86 if n == 2 else 48300)
	chart._choose(0, false)
	await kit.pad(JOY_BUTTON_X)
	kit.check(chart.hard, "X to play Hard")
	for n in 6:
		await kit.seconds(0.47)
		await _shot("07_hard_%d" % n)
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	kit.check(chart.chapter == 0, "bumper wraps around")
	await kit.seconds(0.4)
	await _click(chart._offset + Vector2(905, 668))
	kit.check(chart.chapter == 2, "click the ship")
	await kit.seconds(0.55)
	await _click(chart._paper + Vector2(164, 715))
	kit.check(not chart.hard, "toggle difficulty with the mouse")
	await _shot("08_chosen")
	if sizes and out:
		for dim: Vector2i in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1680, 720)]:
			root.size = dim
			await kit.frames(10)
			await _shot("09_%dx%d" % [dim.x, dim.y])
		root.size = Vector2i(1920, 1080)
		await kit.frames(8)
	var studio: SubViewport = chart.studio
	await kit.pad(JOY_BUTTON_B)
	if not await _at("lineup"):
		await kit.finish()
		return
	kit.check(main.page.adventure and main.stage.visible and not is_instance_valid(studio), "back to the crew, map gone")
	kit.check(main.sound.music.track == "music_menu", "the main band returns")
	await kit.pad(JOY_BUTTON_B, 1)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	if not await _at("chart"):
		await kit.finish()
		return
	kit.check(chart.chapter == 2 and chart.crew.size() == 1, "same stop, now solo")
	kit.check(chart._camera_note==0.,"no stale camera message")
	await _shot("10_solo")
	await kit.pad(JOY_BUTTON_B)
	await _at("lineup")
	await kit.pad(JOY_BUTTON_B)
	await _at("home")
	await kit.pad(JOY_BUTTON_A)
	await _at("lineup")
	kit.check(not main.page.adventure, "ordinary Play still leads to party modes")
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	await _at("place")
	await kit.finish()


func _at(page: String) -> bool:
	var ok: bool = await kit.until(func() -> bool: return kit.page() == page and not main.wipe.busy, 3)
	kit.check(ok, "page " + page)
	return ok


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = root.get_final_transform() * at
		event.global_position = event.position
		Input.parse_input_event(event)
		await kit.frames(3)


func _shot(name: String) -> void:
	if not out:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.97)
