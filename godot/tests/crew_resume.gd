extends SceneTree
## Losing a controller in Adventure should never strand that player on
## the ordinary arena menu, or start a chapter while their partner reads.

var kit: RefCounted
var main: Node
var out := ""
var width := 1920


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out=") and DisplayServer.get_name() != "headless":
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		if arg.begins_with("width="):
			width = arg.trim_prefix("width=").to_int()
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "crew_resume")
	await kit.open_game()
	if out:
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(width, 1080)
	main = kit.main
	for seat in 2:
		main.players.sit(seat, main.players._pad(seat))
	var trail: GDScript = load("res://adventure/trail.gd")
	main.start_match(trail.setup(2, true, [1, 8] as Array[int]))
	if not await kit.until(func() -> bool: return main.game != null and main.game.phase == 3):
		kit.check(false, "start a two-player voyage")
		await kit.finish()
		return
	var menu: Node = main.pages[&"pause"]
	var guide: Node = main.pages[&"guide"]
	await _plug(1, false)
	kit.check(paused and kit.page() == "lost", "the missing controller stops the ship")
	await _photo("01_wait")
	await _plug(1, true)
	kit.check(paused and kit.page() == "pause" and menu.who == main.players.seats[1], "let the returning player resume")
	kit.check(menu.game == main.game and menu.plan_open and menu.stops[4].text == "Chapter map", "return to this chapter with the right card and exit")
	await _photo("02_return")
	await kit.pad(JOY_BUTTON_X, 1)
	kit.check(paused and kit.page() == "guide" and guide.tab == 3 and guide.topics[3] == 3, "current chapter help")
	var clock: float = main.game.clock
	await _plug(1, false)
	await kit.key(KEY_SPACE)
	var players: Node = main.players
	kit.check(players.seats[1] == players.halves[0], "the free left keyboard can replace the controller")
	kit.check(paused and kit.page() == "pause" and menu.who == players.halves[0] and main.game.clock == clock, "taking a seat during a pause keeps play stopped")
	if paused:
		await kit.key(KEY_SPACE)
	kit.check(not paused and not main.page, "ready together")
	await _plug(0, false)
	await _photo("03_keyboard")
	await kit.key(KEY_ESCAPE)
	kit.check(paused and kit.page() == "pause" and menu.game == main.game and menu.who == players.halves[0], "the other player can still reach the chapter menu")
	await kit.key(KEY_ESCAPE)
	kit.check(paused and kit.page() == "lost", "resume still waits for the missing player")
	await kit.pad(JOY_BUTTON_A, 4)
	kit.check(not paused and players.seats[0] == players.pads[4], "a spare pad takes over the live seat")
	await _plug(4, false)
	await kit.key(KEY_H)
	kit.check(paused and kit.page() == "lost", "a stray headbutt cannot give a seat away")
	await kit.seconds(1.1)
	await kit.key(KEY_H)
	kit.check(not paused and not players.seats[0] and main.game.fighters[0].is_bot, "the left keyboard can ask a bot to help")
	await kit.frames(100)
	kit.check(main.game.bot_drives(main.game.fighters[0]) and not main.game.bot_drives(main.game.fighters[1]), "one helper and one human")
	var panes := load("res://front/camera/pane.gd") as GDScript
	kit.check(panes.now.size() == 1 and panes.now[0].seat == 1 and panes.now[0].share == Rect2(0, 0, 1, 1), "the crew member who stayed has the whole screen")
	kit.check(main.game.eyes.keys() == [1] and not main._markers._rings[main.game.fighters[0]].visible, "only the human has an active follow camera and player ring")
	await _photo("04_helper")
	await _castle(false)
	await _castle(true)
	await kit.finish()


func _castle(shared: bool) -> void:
	main.go(&"home")
	kit.check(await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy), "back at the menu")
	await _plug(0, true)
	await _plug(1, true)
	var panes := load("res://front/camera/pane.gd") as GDScript
	kit.check(panes.now.is_empty() and not root.disable_3d, "the full-screen viewport was released")
	load("res://front/app/settings.gd").lineup.camera = int(shared)
	if not await kit.fight([0, 1], [3, 5], {mode = &"castle"}):
		kit.check(false, "start the castle")
		return
	await kit.frames(48)
	if shared:
		kit.check(not main.split.always, "Shared uses the wide camera at close range")
	else:
		kit.check(panes.now.size() == 2, "two human seats have their own views again")
	await _plug(1, false)
	await kit.seconds(1.05)
	await kit.pad(JOY_BUTTON_B)
	await kit.frames(65)
	kit.check(not paused and main.game.fighters[1].is_bot and not main.game.fighters[0].is_bot, "Player 1 can also stay")
	if shared:
		kit.check(panes.now.is_empty() and not root.disable_3d and not main.split.is_split(), "shared stays wide after a substitution")
	else:
		kit.check(panes.now.size() == 1 and panes.now[0].seat == 0 and panes.now[0].camera.get_viewport().size == root.size, "Player 1 has the whole follow view")
	await _photo("06_shared" if shared else "05_follow")


func _plug(id: int, here: bool) -> void:
	Input.joy_connection_changed.emit(id, here)
	await kit.frames(4)


func _photo(label: String) -> void:
	if not out:
		return
	await kit.frames(28)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.97)
