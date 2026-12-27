extends SceneTree
## Sides that do not come out even: two people on one side with nobody to play against, everybody falling
## in the same tick, and no bots at all or seven, in every mode.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_sides.gd

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "hunt_sides")
	await kit.open_game()
	main = kit.main
	var settings: GDScript = load("res://front/app/settings.gd")
	# The menu.
	main.players.sit(0, main.players.call(&"_pad", 0))
	main.players.sit(1, main.players.call(&"_pad", 1))
	settings.lineup.bots = 0
	settings.lineup.teams = true
	settings.lineup.mode = "ball"
	main.pages[&"place"].animals.assign([0, 1])
	main.go(&"place")
	await kit.frames(4)
	kit.check(settings.lineup.bots >= 1, "same team in Paw Ball: somebody to play against")
	settings.lineup.bots = 1
	settings.lineup.mode = "castle"
	main.pages[&"place"].open()
	kit.check(main.pages[&"place"]._rows.bots.value == 4 and settings.lineup.bots == 1, "the castle asks for more bots, and only for itself")
	# The party deals its own games.
	settings.lineup.bots = 0
	settings.lineup.teams = true
	var party: RefCounted = load("res://front/party/party.gd").from_lineup([0, 1] as Array[int])
	for index in party.games.size():
		party.at = index
		var setup: RefCounted = party.setup()
		if setup.mode == &"ball":
			await _begin(setup)
			var teams: Array = main.game.fighters.map(func(fighter: Node) -> int: return fighter.team)
			kit.check(teams.has(0) and teams.has(1), "a party without bots: both goals have an owner, %s" % [teams])
			var mode: Node = main.game.mode
			await kit.until(func() -> bool: return mode.stage == 1, 5.0)
			for goal in main.game.setup.wins:
				mode._goal(1)
				await kit.until(func() -> bool: return mode.stage != 2 or main.game.phase != 3, 8.0)
			kit.check(main.game.winner != null and main.game.winner.team == 1, "and either side can win")
	await _all_down()
	for mode: StringName in [&"stand", &"crown", &"tick", &"ball", &"boss", &"castle"]:
		for count: int in [0, 7]:
			await _few_or_many(mode, count)
	await kit.finish()


func _begin(setup: RefCounted) -> void:
	await kit.until(func() -> bool: return not main.wipe.busy, 6.0)
	if main.game:
		main._end_match()
		await kit.frames(3)
	main.start_match(setup)
	await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy, 15.0)


func _setup(mode: StringName, people: Array, bots: Array) -> RefCounted:
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.mode = mode
	setup.people.assign(people)
	setup.bots.assign(bots)
	setup.wins = 2
	return setup


func _all_down() -> void:
	var setup := _setup(&"stand", [0, 1], [2])
	await _begin(setup)
	var game: Node = main.game
	game.mode.too_soon = 0.0
	for fighter: Node in game.fighters:
		fighter.fall_out()
	await kit.frames(3)
	kit.check(game.phase == 4 and game.wins.max() == 0, "everybody falls in the same tick: a draw")
	kit.check(await kit.until(func() -> bool: return game.phase == 3 and game.round_number == 2, 12.0) and game.living().size() == 3, "and the next round starts with all of them")


func _few_or_many(mode: StringName, count: int) -> void:
	var people := [0, 1] if count == 0 else [0]
	await _begin(_setup(mode, people, range(people.size(), people.size() + count)))
	var game: Node = main.game
	kit.check(game != null and game.fighters.size() == people.size() + count, "%s with %d bots starts" % [mode, count])
	await kit.seconds(4.0)
	kit.check(game.phase == 3 or game.phase == 4, "%s with %d bots runs" % [mode, count])
