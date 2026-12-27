extends SceneTree
## Choosing what to play and where: the picker after the animals, the surprise, and a new place on a rematch.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "levels")
	await kit.open_game()
	var settings: GDScript = load("res://front/app/settings.gd")
	var setups: GDScript = load("res://front/match/match_setup.gd")
	var ready: Array = setups.ready_levels()
	kit.check(ready.size() >= 1, "levels that are ready: %d" % ready.size())
	var seen := {}
	for turn in ready.size():
		seen[setups.next_place()] = true
	kit.check(seen.size() == ready.size(), "a surprise visits every place before any comes again")
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() == "lineup", 3.0)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	kit.check(kit.page() == "place", "then where to play")
	kit.check(kit.main.page.at == 2, "with Start in hand")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	kit.check(kit.main.page.at == 1, "up reaches the arenas")
	kit.check(settings.lineup.arena == "surprise", "a surprise unless somebody chooses")
	if ready.size() > 1:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
		kit.check(settings.lineup.arena == "tour", "then the grand tour")
	for index: int in ready:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
		kit.check(settings.lineup.arena == String(setups.LEVELS[index].id), "right picks %s" % setups.LEVELS[index].title)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(settings.lineup.arena == "surprise", "and round again to the surprise")
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	await _modes(kit, settings)
	await kit.pad(JOY_BUTTON_START)
	var last: Dictionary = setups.LEVELS[ready[-1]]
	kit.check(await kit.until(func() -> bool: return kit.main.game != null and kit.main.game.phase == 3, 12.0), "the match starts")
	kit.check(kit.main.game.arena.title == last.title, "in the place that was picked: %s" % kit.main.game.arena.title)
	kit.main.game.setup.surprise = true
	kit.main.go(&"rematch")
	var old_id: int = kit.main.game.get_instance_id()
	kit.check(await kit.until(func() -> bool: return kit.main.game != null and (ready.size() == 1 or kit.main.game.get_instance_id() != old_id) and kit.main.game.phase == 3, 14.0), "a surprise rematch starts")
	var fighters: Array = load("res://fighter/fighter.gd").all
	kit.check(fighters.size() == kit.main.game.fighters.size(), "with only its own animals: %d" % fighters.size())
	await _tour(kit, setups)
	await kit.finish()


## Each way to play, its own places, and the match options.
func _modes(kit: RefCounted, settings: GDScript) -> void:
	var modes: Array = load("res://modes/modes.gd").ready_modes()
	var chosen: String = settings.lineup.arena
	await kit.pad(JOY_BUTTON_DPAD_UP)
	kit.check(kit.main.page.at == 0 and settings.lineup.mode == "stand", "last one standing unless somebody chooses")
	for turn in range(1, modes.size() + 1):
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
		if turn == modes.size():
			kit.check(settings.lineup.mode == "party", "past the last game comes the party mix")
			await kit.pad(JOY_BUTTON_DPAD_RIGHT)
		var mode: Dictionary = modes[turn % modes.size()]
		kit.check(settings.lineup.mode == String(mode.id), "right picks %s" % mode.title)
		var setup: RefCounted = load("res://front/match/match_setup.gd").from_lineup([0] as Array[int])
		kit.check(setup.mode == mode.id and ResourceLoader.exists(setup.place().scene), "it has somewhere to play: %s" % setup.place().title)
	kit.check(settings.lineup.arena == chosen, "and the arena is still the one picked")
	await kit.pad(JOY_BUTTON_X)
	var bots: int = settings.lineup.bots
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(settings.lineup.bots == bots + 1, "options: one more bot")
	await kit.pad(JOY_BUTTON_B)
	kit.check(kit.page() == "place" and kit.main.page.at == 2, "B closes the options, not the page")


## Every round somewhere else, with the score carried along. With one level ready it goes there twice.
func _tour(kit: RefCounted, setups: GDScript) -> void:
	await kit.until(func() -> bool: return not kit.main.wipe.busy, 5.0)
	kit.main.call(&"_end_match")
	await kit.frames(6)
	kit.check(await kit.fight([0], [3, 4], {wins = 5, tour = true}), "a tour starts")
	var nodes := 0
	for stop in 3:
		var game: Node = kit.main.game
		var here: Node = game.arena
		for fighter: Node3D in game.fighters.slice(1):
			fighter.fall_out()
		kit.check(await kit.until(func() -> bool: return game.round_number == stop + 2 and game.phase == 3, 12.0), "round %d begins" % (stop + 2))
		kit.check(not is_instance_valid(here) and game.arena != null, "somewhere new: %s" % game.arena.title)
		kit.check(game.wins[0] == stop + 1, "the score comes along")
		kit.check(game.fighters.all(func(fighter: Node3D) -> bool: return fighter.center().y > game.arena.kill_height and game.arena.is_safe(fighter.global_position, 0.5)), "everybody has ground to stand on")
		if stop == 0:
			nodes = get_node_count()
	kit.check(get_node_count() < nodes + 400, "old places are cleared away: %d nodes, %d before" % [get_node_count(), nodes])
