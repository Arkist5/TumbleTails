extends SceneTree
## A whole party mix from the menu to its podium: the board, five different games, stars that add up,
## and another party. Games are decided here instead of played.
## godot --headless --fixed-fps 60 --path godot -s tests/front_party.gd

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "party")
	await kit.open_game()
	main = kit.main
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.mode = "party"
	settings.lineup.bots = 5
	main.players.sit(0, main.players.call(&"_pad", 0))
	main.players.sit(1, main.players.call(&"_pad", 1))
	main.go(&"lineup")
	var where: Node = main.pages[&"place"]
	where.animals.assign([0, 1])
	main.go(&"place")
	await kit.seconds(0.6)
	kit.check(where._modes.choice() == &"party", "the picker offers the party: %s" % where._modes.choice())
	kit.check(not where._rows.wins.visible and where._rows.toys.visible and where._rows.bots.visible, "with the options that matter for it")
	where._go.click()
	await _page("party")
	var party: RefCounted = main.party
	kit.check(party != null and kit.page() == "party" and main.game == null, "the board opens before the first game")
	kit.check(party.games.size() == 5 and party.games[3].mode == &"boss" and party.games[4].mode == &"stand", "boss fourth, last one standing to finish: %s" % [party.games.map(func(one: Dictionary) -> StringName: return one.mode)])
	var seen := {}
	for index in 5:
		seen[party.games[index].mode] = true
		await kit.seconds(0.4)
		main.page._go.click()
		await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy, 20.0)
		var game: Node = main.game
		kit.check(game != null and game.setup.mode == party.games[index].mode and game.setup.people.size() == 2, "game %d is %s with %d animals" % [index + 1, game.setup.mode, game.fighters.size()])
		var before: Array = party.stars.duplicate()
		var last: bool = index == 4
		# P2 is good at this.
		var best: Node = game.fighters[1]
		game.wins.fill(0)
		game.wins[1] = game.setup.wins
		if game.setup.mode == &"boss":
			for fighter: Node in game.fighters:
				game.wins[fighter.seat] = 1
		game.winner = best
		game.finished.emit()
		await _page("party")
		await kit.seconds(0.5)
		kit.check(party.at == index + 1 and kit.page() == "party", "back on the board after it")
		var got: int = party.stars[1] - before[1]
		match game.setup.mode if is_instance_valid(game) else party.games[index].mode:
			&"boss":
				kit.check(got == 2 and party.stars[0] - before[0] == 2, "together: two stars each")
			&"ball":
				kit.check(got == 2, "the winning side gets two each: %d" % got)
			_:
				kit.check(got == (6 if last else 3), "first place is worth %d" % got)
	kit.check(seen.size() == 5, "five different games")
	kit.check(party.over() and party.standings()[0] == 1 and main.pages[&"party"].headline() == "Mochi wins the party!", main.pages[&"party"].headline())
	main.page._go.click()
	await kit.until(func() -> bool: return party.at == 0 and not main.wipe.busy, 8.0)
	kit.check(main.party == party and party.stars.max() == 0 and main.game == null, "another party starts from nothing")
	await kit.seconds(0.5)
	main.go(&"home")
	await kit.until(func() -> bool: return kit.page() == "home", 6.0)
	kit.check(main.party == null, "home ends it")
	settings.lineup.mode = "stand"
	await kit.finish()


func _page(name: String) -> void:
	await kit.until(func() -> bool: return kit.page() == name and not main.wipe.busy, 12.0)
