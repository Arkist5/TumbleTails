extends SceneTree
## Walk the new shortcuts on two pads, the two halves of the keyboard
## and the mouse. Check that the option arrows describe the team that
## will actually take the field, even after a change of game.

var kit: RefCounted
var main: Node
var menu: Node
var options: GDScript
var setups: GDScript
var out := ""
var n := 0


func _initialize() -> void:
	_trial.call_deferred()


func _trial() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "picker")
	options = load("res://front/app/settings.gd")
	setups = load("res://front/match/match_setup.gd")
	await kit.open_game()
	main = kit.main
	menu = main.pages[&"place"]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	await kit.frames(28)
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() == "lineup" and not main.wipe.busy)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() == "place")
	kit.check(menu.animals.size() == 2 and menu.at == 2, "both players arrive with Start selected")
	await _print("start")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER, 1)
	kit.check(menu._modes.choice() == &"party" and menu.at == 2, "LB on P2 changes game without losing Start")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	kit.check(menu.at == 0, "one arena means one less stop on the stick")
	await _print("party")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	kit.check(menu.at == 1, "the normal arenas still have their own row")
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	await _print("gravity")
	await kit.pad(JOY_BUTTON_Y, 1)
	kit.check(options.lineup.camera == 1 and menu._rows.camera.value == 1, "the second player can switch camera")
	await _click(menu._view_badge.get_global_rect().get_center())
	kit.check(options.lineup.camera == 0, "mouse toggles the same camera")
	await kit.key(KEY_Q)
	kit.check(menu._modes.choice() == &"party" and menu.at == 0, "Q leaves the old row when there is no other venue")
	await kit.key(KEY_R)
	await kit.key(KEY_U)
	kit.check(menu._modes.choice() == &"party", "U on the other half")
	await kit.key(KEY_P)
	kit.check(menu._modes.choice() == &"stand", "P steps forward too")
	await kit.key(KEY_O)
	kit.check(options.lineup.camera == 1, "O changes view on the second half")
	await _print("keys")
	await kit.key(KEY_E)
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	kit.check(menu._modes.choice() == &"castle" and menu._rows.bots.value == 4, "two friends need four bots at the castle")
	kit.check(options.lineup.bots == 3, "the castle leaves the other games' roster alone")
	await _print("castle")
	await kit.pad(JOY_BUTTON_X)
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(menu._rows.bots.value == 4 and options.lineup.bots == 3, "the arrow stops at the minimum")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(menu._rows.bots.value == 6 and options.lineup.bots == 6, "never more than eight players")
	await _print("limits")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	kit.check(menu._rows.bots.value == 4 and options.lineup.bots == 6, "the boss is capped at four helpers")
	await kit.pad(JOY_BUTTON_X)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await _print("allies")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	kit.check(menu._rows.bots.value == 6, "returning restores the big roster")
	await _print("eight")
	_matrix()
	await kit.finish()


func _matrix() -> void:
	var correct := true
	for crew: Array[int] in [[0] as Array[int], [0,1] as Array[int]]:
		menu.animals = crew
		for entry in load("res://modes/modes.gd").ready_modes():
			options.lineup.mode = String(entry.id)
			for bots in [0,1,3,5,7]:
				for team in [false,true]:
					options.lineup.teams = team
					options.lineup.bots = bots
					menu.open()
					var setup: RefCounted = setups.from_lineup(crew)
					correct = correct and setup.bots.size() == menu._rows.bots.value and setup.size() <= 8
	kit.check(correct, "every regular lineup agrees with the number on the card")


func _click(pos: Vector2) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = root.get_final_transform() * pos
		click.global_position = click.position
		Input.parse_input_event(click)
		await kit.frames(3)


func _print(label: String) -> void:
	if out.is_empty():
		return
	await kit.frames(44)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("%02d_%s.jpg" % [n,label]), .95)
	n += 1
