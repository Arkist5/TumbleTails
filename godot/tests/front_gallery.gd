extends SceneTree
## Sit at Home past the carousel timer, hold a direction across the
## arena cards, then back out while a photograph is still arriving.
## Run with a GPU too, to exercise the threaded texture loader.

var kit: RefCounted
var room: Node
var index: GDScript


func _initialize() -> void:
	_trial.call_deferred()


func _trial() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "fast_gallery")
	await kit.open_game()
	var main: Node = kit.main
	index = load("res://front/ui/level_strip.gd")
	room = main.pages[&"place"]
	await kit.frames(185)
	kit.check(room.clock == 0. and not room._loading and not room._now, "no carousel or full pictures on Home")
	kit.check(not room.can_process() and not room._go.can_process(), "hidden pages and controls rest")
	_no_cache()
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() == "lineup" and not main.wipe.busy)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() == "place" and not main.wipe.busy)
	kit.check(room.can_process() and room._go.can_process(), "the picker and buttons wake together")
	kit.check(room._now != null, "a thumbnail while waiting for the print")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	kit.pad_state(JOY_BUTTON_DPAD_RIGHT, true)
	await kit.frames(49)
	kit.pad_state(JOY_BUTTON_DPAD_RIGHT, false)
	await kit.frames(4)
	# Bind the last selection, even if an earlier print finished first.
	for turn in 9:
		if room._places.choice() == "earth":
			break
		await kit.pad(JOY_BUTTON_DPAD_RIGHT, 0, 1)
	kit.check(room._wanted.ends_with("/earth.jpg"), "a quick stick can stop on Earth")
	kit.check(await kit.until(func() -> bool: return not room._loading and not room._was), "earlier requests drain")
	if DisplayServer.get_name() != "headless":
		kit.check(room._now.resource_path == room._wanted, "only the selected print arrives")
	_no_cache()
	room.press(&"right", main.players.latest)
	room.press(&"back", main.players.latest)
	kit.check(await kit.until(func() -> bool: return kit.page() == "lineup" and not room.can_process()), "back during loading releases the worker")
	kit.check(not room._loading and not room._wanted and not room._was and not room._now, "all large pictures retired")
	var clock: float = room.clock
	await kit.frames(171)
	kit.check(room.clock == clock, "no hidden surprise comes back")
	await kit.finish()


func _no_cache() -> void:
	var kept: Array = index._pictures.keys().filter(func(key: String) -> bool: return key.contains("/full/"))
	kit.check(kept.is_empty(), "the shared card cache contains no full backgrounds")
