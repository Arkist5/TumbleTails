extends SceneTree
## Two people walk through every page with controllers, then one does it again on the keyboard.

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "menus")
	await kit.open_game()
	main = kit.main
	await _pads()
	await _keys()
	await kit.finish()


func _at(page: String, what: String) -> void:
	kit.check(await kit.until(func() -> bool: return kit.page() == page and not main.wipe.busy, 4.0), what)


func _pads() -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	await _at("home", "home opens")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	await _at("settings", "settings open")
	var before: int = settings.values.master
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(settings.values.master == before - 1, "left turns the volume down")
	settings.values.master = 0
	settings.read()
	kit.check(settings.values.master == before - 1, "and it is saved")
	# Every row can be reached and changed with the stick alone.
	var seen := {}
	for row in main.page.stops.size():
		seen[main.page.current()] = true
		kit.axis(JOY_AXIS_LEFT_Y, 1.0)
		await kit.frames(3)
		kit.axis(JOY_AXIS_LEFT_Y, 0.0)
		await kit.frames(2)
	kit.check(seen.size() == main.page.stops.size(), "the stick reaches %d of %d settings" % [seen.size(), main.page.stops.size()])
	await kit.pad(JOY_BUTTON_B)
	await _at("home", "B goes back")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(main.page.at == 3, "how to play sits beside settings")
	await kit.pad(JOY_BUTTON_A)
	await _at("guide", "how to play opens")
	await kit.pad(JOY_BUTTON_B)
	for press in 3:
		await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.pad(JOY_BUTTON_A)
	await _at("lineup", "play opens the line-up")

	var lineup: Node = main.page
	kit.check(main.players.count() == 1, "whoever pressed play is player 1")
	await kit.pad(JOY_BUTTON_A, 1)
	kit.check(main.players.count() == 2, "a second controller joins with A")
	await kit.pad(JOY_BUTTON_A, 2)
	kit.check(main.players.count() == 2, "a third is turned away")
	for turn in 7:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT, 1)
	kit.check(lineup.picks[0].cell != lineup.picks[1].cell, "two people never hold the same animal")
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_START, 1)
	kit.check(kit.page() == "lineup", "no start until both are ready")
	await kit.pad(JOY_BUTTON_A)
	var picked := [lineup.picks[0].cell, lineup.picks[1].cell]
	await kit.pad(JOY_BUTTON_A)
	await _at("place", "then where to play")
	await kit.pad(JOY_BUTTON_X, 1)
	var bots: int = settings.lineup.bots
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(settings.lineup.bots == bots + 1, "options: one more bot")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return main.game != null and main.game.phase == 3, 9.0), "the fight starts")
	kit.check(main.game.fighters.size() == 3 + bots, "with the right number of animals")
	kit.check([main.game.fighters[0].animal, main.game.fighters[1].animal] == picked, "and the chosen ones")

	await kit.pad(JOY_BUTTON_START, 1)
	await _at("pause", "Menu pauses")
	kit.check(paused, "the fight stands still")
	kit.check(main.page.who == main.players.seats[1], "the controls card belongs to who paused")
	# The other one is not heard at once: they may still be hammering kick.
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	await _at("settings", "settings open from pause")
	await kit.pad(JOY_BUTTON_B)
	await _at("pause", "and go back to pause")
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_B)
	kit.check(kit.page() == "" and not paused, "B resumes")
	kit.check(not main.game.fighters[0].intent.headbutt, "and does not headbutt")
	await kit.pad(JOY_BUTTON_START)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return kit.page() == "" and main.game.round_number == 1 and main.game.phase == 3, 6.0), "start over")
	await kit.pad(JOY_BUTTON_START)
	for step in main.page.stops.size():
		if main.page.current().text == "New animals":
			break
		await kit.pad(JOY_BUTTON_DPAD_DOWN)
	kit.check(main.page.current().text == "New animals", "find New animals past the camera settings")
	await kit.pad(JOY_BUTTON_A)
	await _at("lineup", "new animals")
	kit.check(main.game == null and not paused and main.players.count() == 2, "both are still in")
	await kit.pad(JOY_BUTTON_B, 1)
	kit.check(main.players.count() == 1, "player 2 can leave")
	await kit.pad(JOY_BUTTON_B)
	await _at("home", "back home")


func _keys() -> void:
	await kit.key(KEY_SPACE)
	await _at("lineup", "keyboard: space plays")
	await kit.key(KEY_I)
	kit.check(main.players.seats == ([main.players.halves[0], main.players.halves[1]] as Array[Device]), "the other half of the keyboard joins")
	await kit.key(KEY_D)
	await kit.key(KEY_DOWN)
	await kit.key(KEY_SPACE)
	await kit.key(KEY_I)
	await kit.key(KEY_ENTER)
	await _at("place", "Enter goes on")
	await kit.key(KEY_ENTER)
	kit.check(await kit.until(func() -> bool: return main.game != null and main.game.phase == 3, 9.0), "the fight starts")
	await kit.key(KEY_ESCAPE)
	await _at("pause", "escape pauses")
	await kit.key(KEY_ESCAPE)
	kit.check(kit.page() == "" and not paused, "and resumes")
	await kit.key(KEY_ESCAPE)
	await kit.key(KEY_W)
	while main.page.current().text != "Home":
		await kit.key(KEY_S)
	await kit.key(KEY_SPACE)
	await _at("home", "home from pause")
	kit.check(main.players.count() == 0 and main.game == null, "everybody has left")
