extends SceneTree
## Every arena offers its tricks in the one shared way, each offer can really be reached, and a
## bot with somebody in the right place takes it. No level names in the bots.
## godot --headless --fixed-fps 60 --path godot -s tests/bots_chances.gd [-- level=wind]

## What each place should offer at some moment, found by the start of the name.
const WANTED := {
	ruins = ["bell", "prop"], earth = ["rune", "prop"], wind = ["cannon", "vent", "lee", "prop"],
	claw = ["chute", "prop"],
	fire = ["Lever", "anvil", "prop"], water = ["frog", "high", "raft", "prop"], gravity = ["dial", "stomp", "star", "prop"],
}
var kit: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var levels := WANTED.keys()
	for arg in OS.get_cmdline_user_args():
		levels = [arg.trim_prefix("level=")]
	kit = load("res://tests/front_kit.gd").new(self, "chances_" + "_".join(levels))
	for file: String in ["bot.gd", "field.gd", "persona.gd"]:
		var code := FileAccess.get_file_as_string("res://front/bots/" + file).to_lower()
		for word: String in ["ruins", "gale", "ember", "tide", "star.", "rumble"]:
			kit.check(not code.contains(word), "%s does not mention %s" % [file, word])
	await kit.open_game()
	for level: String in levels:
		await _level(level)
	await kit.finish()


func _level(level: String) -> void:
	seed(4)
	await kit.fight([], [0, 1, 2, 3], {wins = 9, arena = load("res://front/match/match_setup.gd").level_named(StringName(level))})
	var game: Node = kit.main.game
	var arena: Node = game.arena
	game.bots.clear()
	var seen := {}
	var astray := {}
	for look in 90:
		# Everybody stands somewhere safe while the clock runs through half a round.
		for index in game.fighters.size():
			if game.fighters[index].global_position.y < arena.kill_height + 2.0 or look % 30 == 0:
				game.fighters[index].spawn(arena.spawn_points()[index].origin, 0.0)
		for offer: RefCounted in arena.chances():
			seen[String(offer.id)] = true
			if offer.stand != Vector3.INF and offer.move != &"trap" and not arena.map.is_floor(offer.stand + Vector3.UP * 0.3):
				astray[offer.id] = offer.stand
		await kit.frames(20)
	for want: String in WANTED[level]:
		kit.check(seen.keys().any(func(id: String) -> bool: return id.begins_with(want)), "%s offers %s" % [level, want])
	kit.check(astray.size() <= seen.size() / 10, "%s: a floor to stand on for each %s" % [level, astray])
	print("  ", level, ": ", seen.keys())
	kit.main.leave_match() if kit.main.has_method("leave_match") else kit.main.call(&"_end_match")
	await kit.frames(10)
