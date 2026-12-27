extends SceneTree
## A party mix: everybody keeps their clothes from game to game and on the steps, and each game brings a present.

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "wardrobe_party")
	await kit.open_game()
	main = kit.main
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.bots = 5
	settings.wardrobe.worn[0] = {&"head": &"chef", &"back": &"cape"}
	for seat in 2:
		main.players.sit(seat, main.players.call(&"_pad", seat))
	main.start_party([0, 1] as Array[int])
	await _board()
	var party: RefCounted = main.party
	kit.check(_steps_right(party), "dressed before the first game")
	kit.check(main.stage._gift == null and main.page.gift.piece == &"", "no present for nothing")
	var wore := []
	for index in 2:
		await kit.seconds(0.4)
		main.page._go.click()
		await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy, 20.0)
		var game: Node = main.game
		wore.append(game.fighters.map(func(fighter: Node) -> Dictionary: return fighter.skin.outfit))
		game.wins[1] = game.setup.wins
		game.winner = game.fighters[1]
		game.finished.emit()
		await _board()
		kit.check(_steps_right(party), "the steps wear the same after game %d" % (index + 1))
		kit.check(settings.wardrobe.won.size() == index + 1 and main.stage._gift != null and main.page.gift.piece == settings.wardrobe.won[-1], "and there is a present")
		kit.check(main.page.current() == main.page._go, "Next game is ready to press")
	kit.check(wore[0] == wore[1] and wore[0][0].get(&"head") == &"chef", "nobody changed between the games")
	await kit.finish()


func _steps_right(party: RefCounted) -> bool:
	var order: Array = party.standings()
	for index in order.size():
		if main.stage._podium[index].skin.outfit != party.outfit(order[index]):
			return false
	return true


func _board() -> void:
	await kit.until(func() -> bool: return kit.page() == "party" and not main.wipe.busy, 12.0)
