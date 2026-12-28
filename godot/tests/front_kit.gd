extends RefCounted
## Shared by the front tests: opens the real game, presses real buttons through the input system,
## and keeps score. Run tests with --fixed-fps 60 so they go as fast as the machine allows.

var tree: SceneTree
var main: Node
var failures := 0
var _name := ""


func _init(in_tree: SceneTree, name: String) -> void:
	tree = in_tree
	_name = name
	seed(20261224)


func open_game() -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.file = "user://front_test_%s.cfg" % _name
	for suffix: String in ["", ".prev", ".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.file + suffix))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.file.get_basename() + "_stickers.cfg" + suffix))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.file.get_basename() + "_honours.json" + suffix))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.file.get_basename() + "_adventure.json" + suffix))
	await resume_game()


## Load the same isolated household again, without re-seeding its data.
func resume_game() -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.file = "user://front_test_%s.cfg" % _name
	main = (load("res://front/main.tscn") as PackedScene).instantiate()
	main.pause_when_away = false
	tree.root.add_child(main)
	await frames(4)


func frames(count: int) -> void:
	for index in count:
		await tree.process_frame


func seconds(length: float) -> void:
	await frames(ceili(length * 60.0))


## Wait until `ready` returns true. Says whether it did in time.
func until(ready: Callable, limit := 10.0) -> bool:
	for index in ceili(limit * 60.0):
		if ready.call():
			return true
		await tree.process_frame
	return false


func pad(button: JoyButton, device := 0, held := 3) -> void:
	pad_state(button, true, device)
	await frames(held)
	pad_state(button, false, device)
	await frames(3)


func pad_state(button: JoyButton, down: bool, device := 0) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = down
	event.pressure = 1.0 if down else 0.0
	Input.parse_input_event(event)


func axis(which: JoyAxis, value: float, device := 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)


func key(code: Key, held := 3, side := KEY_LOCATION_UNSPECIFIED) -> void:
	key_state(code, true, side)
	await frames(held)
	key_state(code, false, side)
	await frames(3)


func key_state(code: Key, down: bool, side := KEY_LOCATION_UNSPECIFIED) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.location = side
	event.pressed = down
	Input.parse_input_event(event)


## Straight into a fight. `puppets` gives the people bot brains so they play for themselves.
func fight(people: Array, bots: Array, options := {}, puppets := false) -> bool:
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people.assign(people)
	setup.bots.assign(bots)
	for key: String in options:
		if key == "too_soon":
			continue
		setup.set(key, options[key])
	for seat in people.size():
		if main.players.seats[seat] == null:
			main.players.sit(seat, main.players.call(&"_pad", seat))
	main.start_match(setup)
	if not await until(func() -> bool: return main.game != null and main.game.phase == 3):
		return false
	# Tests throw animals out whenever they like and expect them to stay out.
	main.game.mode.too_soon = options.get("too_soon", 0.0)
	if puppets:
		for seat in people.size():
			main.game.drive_seat(seat, 1)
	return true


func page() -> String:
	return String(main.page.name) if main.page else ""


func check(good: bool, what: String) -> void:
	print("  ok    " if good else "  FAIL  ", what)
	if not good:
		failures += 1


## The dummy audio driver releases MP3 playbacks on its own clock. At --fixed-fps
## even dozens of empty frames can pass before it has mixed a single buffer.
func close_game() -> void:
	if main:
		main.queue_free()
	await frames(2)
	for buffer in 4:
		OS.delay_msec(20)
		await tree.process_frame


func finish() -> void:
	print(_name, ": ", "passed" if failures == 0 else "%d failed" % failures)
	await close_game()
	tree.quit(0 if failures == 0 else 1)
