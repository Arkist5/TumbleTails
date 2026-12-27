extends SceneTree
## Two people dress up at the same time, on controllers and on one keyboard. What they chose goes
## with them into the fight, onto the podium, home and into the settings file. Then the gift box.

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "wardrobe_closet")
	await kit.open_game()
	main = kit.main
	await _pads()
	await _fight()
	await _keys()
	_bots()
	await kit.finish()


func _at(page: String, what: String) -> void:
	kit.check(await kit.until(func() -> bool: return kit.page() == page and not main.wipe.busy, 9.0), what)


func _worn(seat: int) -> Dictionary:
	return load("res://front/app/closet.gd").outfit(seat)


func _pads() -> void:
	await _at("home", "home opens")
	await kit.pad(JOY_BUTTON_A)
	await _at("lineup", "the animals")
	var lineup: Node = main.page
	await kit.pad(JOY_BUTTON_Y, 1)
	kit.check(not lineup.picks[1].closet.is_open(), "no closet for somebody who has not joined")
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_Y)
	kit.check(lineup.picks[0].closet.is_open() and not lineup.picks[1].closet.is_open(), "Y opens player 1's closet")
	await kit.pad(JOY_BUTTON_Y, 1)
	kit.check(lineup.picks[1].closet.is_open(), "and player 2's beside it")
	var cells := [lineup.picks[0].cell, lineup.picks[1].cell]
	kit.axis(JOY_AXIS_LEFT_X, 1.0, 0)
	kit.axis(JOY_AXIS_LEFT_X, -1.0, 1)
	await kit.frames(3)
	kit.axis(JOY_AXIS_LEFT_X, 0.0, 0)
	kit.axis(JOY_AXIS_LEFT_X, 0.0, 1)
	await kit.frames(3)
	var hats: Array = load("res://front/app/closet.gd").open_in(&"head")
	kit.check(_worn(0) == {&"head": hats[0]} and _worn(1) == {&"head": hats[-1]}, "both flip hats with their sticks at the same time")
	kit.check(cells == [lineup.picks[0].cell, lineup.picks[1].cell], "and keep their animals")
	kit.check(main.stage._picks[0].skin.outfit == _worn(0) and main.stage._picks[1].skin.outfit == _worn(1), "the animals on the stands wear them at once")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(_worn(0).has(&"back") and main.stage._turned[0], "up goes round to the back row, and the animal turns round")
	for index in _backs() + 1:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(_worn(0).has(&"back"), "right comes round to the same piece")
	await kit.pad(JOY_BUTTON_B)
	kit.check(not lineup.picks[0].closet.is_open() and kit.page() == "lineup", "B only shuts the closet")
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	kit.check(kit.page() == "lineup" and not lineup.everyone_ready(), "nobody is dragged out of their closet")
	await kit.pad(JOY_BUTTON_X, 1)
	kit.check(main.stage._picks[1].skin.outfit == _worn(1), "Surprise me dresses player 2")
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_A, 1)
	kit.check(lineup.everyone_ready(), "both are ready")
	await kit.pad(JOY_BUTTON_Y)
	kit.check(lineup.picks[0].closet.is_open() and not lineup.everyone_ready(), "the closet opens when ready, too")
	await kit.pad(JOY_BUTTON_Y)
	kit.check(lineup.everyone_ready(), "and Y shuts it, still ready")
	var before := [_worn(0).duplicate(), _worn(1).duplicate()]
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.wardrobe.worn = [{}, {}]
	settings.read()
	kit.check([_worn(0), _worn(1)] == before, "outfits are in the settings file, per player")


func _backs() -> int:
	return load("res://front/app/closet.gd").open_in(&"back").size()


func _fight() -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.wins = 1
	settings.lineup.bots = 4
	await kit.pad(JOY_BUTTON_A)
	await _at("place", "on to the arenas")
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return main.game != null and main.game.phase == 3, 9.0), "the fight starts")
	var fighters: Array = main.game.fighters
	kit.check(fighters[0].skin.outfit == _worn(0) and fighters[1].skin.outfit == _worn(1), "people fight in what they chose")
	var dressed: Array = fighters.map(func(fighter: Node) -> Dictionary: return fighter.skin.outfit)
	await _finish_match()
	var first: Node = main.game.standings()[0]
	kit.check(main.stage._podium[0].skin.outfit == first.skin.outfit and main.stage._podium[-1].skin.outfit == main.game.standings()[-1].skin.outfit, "the podium wears the same")
	var gift: StringName = main.page.gift.piece
	kit.check(gift != &"" and settings.wardrobe.won == [gift] and main.stage._gift != null, "a gift box with one new piece")
	var again: Control = main.page.stops[0]
	kit.check(main.page.current() == again and again.visible, "Rematch is ready to press")
	kit.check(await kit.until(func() -> bool: return main.stage._gift._opened, 6.0), "the box opens by itself")
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and kit.page() == "", 9.0), "rematch")
	kit.check(main.game.setup.size() == dressed.size() and range(dressed.size()).all(func(seat: int) -> bool: return main.game.fighters[seat].skin.outfit == dressed[seat]), "everybody still wears the same")
	# The last piece of all, and then none.
	var closet: GDScript = load("res://front/app/closet.gd")
	while closet.still_wrapped().size() > 1:
		closet.unwrap()
	await _finish_match()
	kit.check(closet.still_wrapped().is_empty() and main.page.gift.piece != &"", "the last present")
	kit.check(closet.unwrap() == &"", "no present once everything is open")
	settings.read()
	kit.check(closet.still_wrapped().is_empty() and settings.wardrobe.won.size() == settings.wardrobe.fresh.size(), "all of it is saved")
	# Straight on, before the box is open.
	await kit.seconds(0.8)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	await _at("lineup", "the box holds nobody up")
	await kit.pad(JOY_BUTTON_Y)
	var card: Control = main.page.picks[0].closet
	kit.check(closet.open_in(card.slot()).any(closet.is_fresh), "the closet opens where something is new")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_B, 1)
	await kit.pad(JOY_BUTTON_B)
	await _at("home", "home")
	kit.check(main.stage._home.cast[settings.lineup.animals[0]].skin.outfit == _worn(0) and not _worn(0).is_empty(), "player 1's animal waits there, dressed")


func _finish_match() -> void:
	main.game.mode.too_soon = 0.0
	for fighter: Node in main.game.fighters.slice(1):
		fighter.fall_out()
		await kit.frames(3)
	await _at("results", "the results")


func _keys() -> void:
	await kit.key(KEY_SPACE)
	await _at("lineup", "keyboard: the animals")
	await kit.key(KEY_I)
	var lineup: Node = main.page
	await kit.key(KEY_E)
	await kit.key(KEY_O)
	kit.check(lineup.picks[0].closet.is_open() and lineup.picks[1].closet.is_open(), "E and O open both closets")
	var before := [_worn(0).duplicate(), _worn(1).duplicate()]
	await kit.key(KEY_D)
	await kit.key(KEY_LEFT)
	kit.check(_worn(0) != before[0] and _worn(1) != before[1], "each half flips its own")
	await kit.key(KEY_H)
	await kit.key(KEY_I)
	kit.check(not lineup.picks[0].closet.is_open() and not lineup.picks[1].closet.is_open(), "back and OK shut them")
	await kit.key(KEY_E)
	await kit.key(KEY_ESCAPE)
	kit.check(not lineup.picks[0].closet.is_open() and kit.page() == "lineup", "Escape shuts the closet first")


func _bots() -> void:
	var closet: GDScript = load("res://front/app/closet.gd")
	var wardrobe: GDScript = load("res://animals/wardrobe.gd")
	var dressed := 0
	for index in 600:
		var outfit: Dictionary = closet.for_bot()
		if outfit:
			dressed += 1
			if outfit.size() > 2 or wardrobe.tidy(outfit) != outfit:
				kit.check(false, "a bot in a wrong outfit: %s" % outfit)
	kit.check(dressed > 150 and dressed < 250, "one bot in three dresses up (%d of 600)" % dressed)
