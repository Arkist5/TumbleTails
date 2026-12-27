extends SceneTree
## Drive the actual menus, including wraparound, a drag and checking the
## rivalry book with no results. A test-only profile supplies the full shelf.

var kit: RefCounted
var hall: Control
var out := ""
var sizes := false
var studio: SubViewport


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		if word == "sizes":
			sizes = true
	kit = load("res://tests/front_kit.gd").new(self, "trophy_room_film" if out else "trophy_room")
	await kit.open_game()
	var home: Control = kit.main.page
	hall = kit.main.pages[&"honours"]
	kit.check(hall.studio == null, "Home does not load or draw the sculptures")
	await kit.seconds(1.3)
	await _shot("01_home")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	kit.check(home.at == 1, "straight down to Stickers")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(home.at == 5, "right to Trophies")
	await _shot("02_point")
	await kit.pad(JOY_BUTTON_A)
	if not await _at("honours"):
		await kit.finish()
		return
	studio = hall.studio
	kit.check(not kit.main.stage.visible and studio.models.size() == 12 and studio.picked.name == &"first", "display the first of 12")
	await kit.seconds(0.75)
	await _shot("03_empty")
	await kit.pad(JOY_BUTTON_Y)
	kit.check(hall.rivalry and studio.picked.name == &"rivalry", "Y for rivalry")
	await kit.seconds(0.7)
	await _shot("04_nobody")
	await kit.pad(JOY_BUTTON_Y)
	await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(hall.at == 11 and studio.picked.name == &"summit", "up and left wrap to summit")
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(0.7)
	kit.check(cos(studio.picked.rotation.y) < -0.7, "A turns the trophy around")
	await _shot("05_spin")
	await kit.seconds(1.1)
	kit.check(cos(studio.picked.rotation.y) > 0.89, "it comes to rest facing you")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	kit.check(hall.at == 10, "LB to adventure")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	kit.check(hall.at == 0, "RB wraps to first")
	await kit.pad(JOY_BUTTON_B)
	if not await _at("home"):
		await kit.finish()
		return
	kit.check(studio.render_target_update_mode == SubViewport.UPDATE_DISABLED and kit.main.stage.visible, "the turntable goes to sleep on Home")
	_populate()
	home.open()
	await kit.frames(64)
	kit.check(home.stops[5].badge == 3, "a Home badge for three prizes")
	await _shot("06_three")
	await kit.key(KEY_S)
	await kit.key(KEY_D)
	await kit.key(KEY_SPACE)
	if not await _at("honours"):
		await kit.finish()
		return
	kit.check(hall.at == 3 and kit.main.honours.fresh.is_empty() and studio.picked.name == &"flight", "first fresh trophy jumps to the front")
	kit.check(not kit.main.honours.file.write_failed and kit.main.honours.file.revision == 1, "a visit saves the seen state once")
	await kit.seconds(0.66)
	await _shot("07_earned")
	await kit.key(KEY_E)
	await kit.seconds(0.66)
	kit.check(hall.rivalry and hall._pages() == 4, "keyboard reads 24 matches")
	await _shot("08_rivals")
	await kit.key(KEY_RIGHT)
	kit.check(hall.page == 1, "arrows page through the list")
	await _click(hall._next.get_global_rect().get_center())
	kit.check(hall.page == 2, "click for older matches")
	await _click(hall._tab.get_global_rect().get_center())
	var spot: Vector2 = hall._origin() + hall._box(6).get_center()
	await _move(spot)
	kit.check(not hall.rivalry and hall.at == 6 and studio.picked.name == &"ball", "mouse hover %s  %d   %s" % [str(hall.rivalry), hall.at, studio.picked.name])
	var middle: Vector2 = hall._origin() + hall._turntable().get_center()
	await _move(middle)
	await _button(middle, true)
	kit.check(hall._drag, "mouse down on turntable starts a drag")
	await _move(middle + Vector2(180, 0), Vector2(180, 0))
	await _button(middle + Vector2(180, 0), false)
	kit.check(not hall._drag and absf(studio.picked.rotation.y) > 0.7, "drag %.1f to inspect a detail (%.2f)" % [hall._distance, studio.picked.rotation.y])
	if out:
		# Capture each sculpture and both ends of the size range.
		var wall: RefCounted = kit.main.honours
		for prize: Dictionary in wall.PRIZES:
			wall._offer(prize.id, prize.goal)
		for index in wall.PRIZES.size():
			hall._select(index)
			await kit.frames(32)
			await _shot("full_%02d" % index)
		if sizes:
			root.mode = Window.MODE_WINDOWED
			for resolution in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1920, 800)]:
				root.size = resolution
				await kit.frames(30)
				await _shot("size_%d" % resolution.x)
				hall._flip()
				await kit.frames(30)
				await _shot("rivals_%d" % resolution.x)
				hall._flip()
	await kit.key(KEY_ESCAPE)
	await _at("home")
	kit.check(kit.main.page.stops[5].badge == 0 or out != "", "seen prizes leave the badge")
	await kit.finish()


func _at(destination: String) -> bool:
	var good: bool = await kit.until(func() -> bool: return kit.page() == destination and not kit.main.wipe.busy, 5.0)
	kit.check(good, "arrived at " + destination)
	return good


func _populate() -> void:
	var wall: RefCounted = kit.main.honours
	wall._offer("flight", 2100)
	wall._offer("double", 1)
	wall._offer("first", 1)
	wall._offer("stickers", 25)
	wall._offer("menace", 2)
	wall.p1 = 12
	wall.p2 = 17
	wall.other = 2
	wall.leader = 2
	wall.run = 4
	wall.together = 7
	wall.joint = 5
	var modes := ["castle", "crown", "stand", "ball", "tick"]
	for i in 24:
		var win := 2 if i < 4 else (0 if i == 5 else i % 2 + 1)
		var line := {mode = modes[i % modes.size()], a = i % 12, b = (i + 5) % 12, left = 3 if win == 1 else 1, right = 3 if win == 2 else 0, win = win, date = 20261226 - i}
		wall.recent.append(line)


func _click(at: Vector2) -> void:
	await _move(at)
	await _button(at, true)
	await _button(at, false)


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)
	await kit.frames(2)


func _move(to: Vector2, step := Vector2(20, 0)) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * to
	event.global_position = event.position
	event.relative = step
	Input.parse_input_event(event)
	await kit.frames(3)


func _shot(name: String) -> void:
	if not out:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.97)
