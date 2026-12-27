extends SceneTree
## Nobody gets ganged up on, people get their share of the trouble and no more, and the six
## characters really behave differently.
## godot --headless --fixed-fps 60 --path godot -s tests/bots_fair.gd [-- level=earth] [seed=1]

var args := {level = "earth", seed = "1", rounds = "2"}
var hits_on := {people = 0, bots = 0}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kinds: Dictionary = load("res://front/bots/persona.gd").KINDS
	var order: Array = load("res://front/bots/persona.gd").ORDER
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "fair_" + args.level)
	kit.check(order.size() >= 6 and order.all(func(id: StringName) -> bool: return kinds.has(id)), "six characters")
	for trait_: String in kinds[order[0]]:
		kit.check(order.all(func(id: StringName) -> bool: return kinds[id].has(trait_)), "everybody has a number for %s" % trait_)
	await kit.open_game()
	seed(args.seed.to_int())
	var bus := root.get_node("Bus")
	bus.connect(&"hit", func(target: Node, by: Node, _m: StringName, _p: float, _at: Vector3, _d: Vector3) -> void:
		if by and by != target and by.is_bot:
			hits_on["bots" if target.is_bot else "people"] += 1)
	var at: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true)
	var game: Node = kit.main.game
	var first: Array = game.bots.slice(0, 6).map(func(bot: RefCounted) -> StringName: return bot.persona)
	kit.check(first.all(func(id: StringName) -> bool: return first.count(id) == 1), "six bots, six characters %s" % [first])
	var looks := 0
	var gangs := 0
	var worst := 0
	var expected := 0.0
	var goals := {}
	for round_ in args.rounds.to_int():
		await kit.until(func() -> bool: return game.phase == 3, 15.0)
		while game.phase == 3:
			await kit.frames(15)
			if game.living().size() <= 4 or game.phase != 3:
				continue
			looks += 1
			var claims := {}
			for bot: RefCounted in game.bots:
				if game.fallen.has(bot.me):
					continue
				goals[bot.persona] = goals.get(bot.persona, {})
				goals[bot.persona][bot.goal] = goals[bot.persona].get(bot.goal, 0) + 1
				if bot.rival and bot.me.is_bot and not game.fallen.has(bot.rival):
					claims[bot.rival] = claims.get(bot.rival, 0) + 1
			var most: int = claims.values().max() if claims else 0
			worst = maxi(worst, most)
			gangs += 1 if most >= 3 else 0
			expected += float(game.people_left()) / maxf(1.0, game.living().size() - 1)
	var share := float(hits_on.people) / maxf(1.0, hits_on.people + hits_on.bots)
	print("  %s: looks %d, three on one %d, worst %d, people take %.0f %% of the bots' hits, %.0f %% would be even" % [args.level, looks, gangs, worst, share * 100.0, expected / maxf(1.0, looks) * 100.0])
	print("  goals ", goals)
	kit.check(gangs <= looks * 0.1, "three on one is rare: %d of %d looks" % [gangs, looks])
	kit.check(share < 0.55, "people are not everybody's favourite: %.0f %%" % (share * 100.0))
	await kit.finish()
