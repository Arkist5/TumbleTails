extends SceneTree
## A mouse that lies still does not take the choice from a controller; a moving one points and clicks.
## Godot --headless --fixed-fps 60 --path . -s tests/front_mouse.gd

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * to
	event.global_position = event.position
	event.relative = Vector2(20, 0)
	Input.parse_input_event(event)
	await kit.frames(3)


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "front_mouse")
	await kit.open_game()
	main = kit.main
	await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy, 4.0)
	await kit.seconds(1.0)
	var home: Node = main.page
	var quit_spot: Vector2 = home.stops[4].get_global_rect().get_center()
	await _move(quit_spot)
	kit.check(home.at == 4, "moving onto Quit points at it")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.pad(JOY_BUTTON_DPAD_UP)
	kit.check(home.at == 0, "a controller goes back up")
	kit.check(not main.players.pointer_active and main.players.latest.is_pad(), "the controller hides the pointer")
	# Off to another page and back: Quit slides in under the mouse.
	main.go(&"guide")
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_B)
	await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy, 4.0)
	await kit.seconds(1.2)
	kit.check(home.at == 0, "a mouse that lies still chooses nothing (%d)" % home.at)
	await _move(home.stops[1].get_global_rect().get_center())
	kit.check(main.players.pointer_active and main.players.latest.is_pad(), "return the cursor without displacing the controller")
	kit.check(home.at == 1, "a moving one does")
	await _move(home.stops[4].get_global_rect().get_center())
	kit.check(home.at == 4, "wherever it goes")
	await _under_curtain()
	await kit.finish()


func _click(spot: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = root.get_final_transform() * spot
		event.global_position = event.position
		Input.parse_input_event(event)
		await kit.frames(1)


func _under_curtain() -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	main.go(&"lineup")
	await kit.frames(40)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func() -> bool: return kit.page() == "place", 3.0):
		kit.check(false, "can reach the game picker")
		return
	await kit.frames(52)
	var here: Vector2 = main.page._view_badge.get_global_rect().get_center()
	var before: int = settings.lineup.camera
	await _click(here)
	var selected: int = settings.lineup.camera
	kit.check(selected != before, "visible camera badge accepts a click")
	main.page._start()
	await kit.frames(12)
	kit.check(main.wipe.busy and kit.page() == "place", "the ticket covers the picker")
	await _click(here)
	kit.check(settings.lineup.camera == selected, "a click while travelling cannot change the camera")
	kit.check(await kit.until(func() -> bool: return main.game != null and not main.wipe.busy),
		"the selected fight opens normally")
