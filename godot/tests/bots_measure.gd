extends SceneTree
## Measures rounds rather than judging them: how long they last, who goes out and why, who gets
## attacked, and what the bots do with the place. One line of JSON per round at the end.
## godot --headless --fixed-fps 60 --path godot -s tests/bots_measure.gd -- level=wind [seed=1] [rounds=5] [bots=8] [people=0] [skill=1]

var args := {level = "ruins", seed = "1", rounds = "5", bots = "8", people = "0", skill = "1", verbose = "0"}
var game: Node
var arena: Node
var started := 0.0
var trail := {}
var last_hit := {}
var row := {}
var rows := []
var ended := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "measure_%s_%s_%s" % [args.level, args.seed, args.people])
	await kit.open_game()
	var bus := root.get_node("Bus")
	bus.connect(&"fell_out", _on_fell_out)
	bus.connect(&"hit", _on_hit)
	bus.connect(&"thrown", func(by: Node, what: Node, _power: float) -> void:
		if what is Node3D and &"stamina" in what:
			_add("throws")
			pass
		else:
			_add("props"))
	bus.connect(&"arena_moment", func(id: StringName, _at: Vector3, _power: float) -> void:
		if row:
			row.moments[id] = row.moments.get(id, 0) + 1)
	bus.connect(&"round_ended", func(_winner: Node) -> void: ended = true)
	var people := []
	for index in args.people.to_int():
		people.append(index)
	var others := []
	for index in args.bots.to_int():
		others.append(index + people.size())
	seed(args.seed.to_int() * 7919)
	var at: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	await kit.fight(people, others, {wins = 99, arena = at, level = args.skill.to_int(), too_soon = 9.0}, true)
	game = kit.main.game
	arena = game.arena
	# Nobody is watching: fur, effects and the HUD can rest. The fight does not notice.
	for child in kit.main.get_children():
		if child != game and not child is Camera3D and child != kit.main.players and child != game.tempo:
			child.process_mode = Node.PROCESS_MODE_DISABLED
	for fighter in game.fighters:
		fighter.skin.process_mode = Node.PROCESS_MODE_DISABLED
		fighter.set_process(false)
	var began := Time.get_ticks_msec()
	for index in args.rounds.to_int():
		await kit.until(func() -> bool: return game.phase == 3, 15.0)
		row = {level = args.level, seed = args.seed, round = index, outs = [], hits = 0, on = {}, moments = {}, crowded = 0, looks = 0, used = {}}
		trail.clear()
		last_hit.clear()
		ended = false
		var ticks := 0
		while not ended and ticks < 60 * 135:
			await process_frame
			ticks += 1
			_watch(ticks)
		row.seconds = snappedf(ticks / 60.0, 0.1)
		row.sudden = game.sudden
		row.left = game.living().size()
		for bot in game.bots:
			if &"used" in bot:
				for id: StringName in bot.used:
					row.used[id] = row.used.get(id, 0) + bot.used[id]
		rows.append(row)
		print("ROW ", JSON.stringify(row))
		row = {}
	print("took %.0f s for %d ticks" % [(Time.get_ticks_msec() - began) / 1000.0, Engine.get_process_frames()])
	_report()
	await kit.finish()


func _add(what: String) -> void:
	if row:
		row[what] = row.get(what, 0) + 1


func _watch(ticks: int) -> void:
	for bot in game.bots:
		var who: Node = bot.me
		if game.fallen.has(who):
			continue
		if who.is_grounded() and who.state == 0:
			trail[who] = {at = who.global_position, tick = ticks, goal = bot.goal, persona = bot.persona, flow = who.velocity(), held = who.intent.move, landing = bot._landing != Vector3.INF, run = who.intent.run}
	if ticks % 30 == 0:
		var claims := {}
		for bot in game.bots:
			if bot.rival and not game.fallen.has(bot.me) and not game.fallen.has(bot.rival):
				claims[bot.rival] = claims.get(bot.rival, 0) + 1
		row.looks += 1
		if not claims.is_empty() and claims.values().max() >= 3 and game.living().size() > 4:
			row.crowded += 1


func _on_hit(target: Node, by: Node, move: StringName, power: float, _point: Vector3, _direction: Vector3) -> void:
	if row.is_empty():
		return
	last_hit[target] = [Time.get_ticks_msec(), by, move, game.clock]
	if by and by != target:
		row.hits += 1
		var key := str(target.seat)
		row.on[key] = row.on.get(key, 0) + 1
		if move in [&"bell", &"prop", &"ripple", &"stomp", &"star", &"fire"]:
			_add("gadget_hits")


func _on_fell_out(who: Node, by: Node) -> void:
	if row.is_empty():
		return
	var time := snappedf(100.0 - game.clock, 0.1)
	var why := "helped"
	var hit: Array = last_hit.get(who, [])
	if by == null:
		why = _why_alone(who, hit)
	var note: Dictionary = trail.get(who, {})
	var out := {seat = who.seat, t = time, why = why, move = hit[2] if hit else "", y = snappedf(who.center().y, 0.1)}
	if note:
		out.from = [snappedf(note.at.x, 0.1), snappedf(note.at.y, 0.1), snappedf(note.at.z, 0.1)]
		out.goal = note.goal
		out.persona = note.persona
		out.leap = note.landing
		out.flow = [snappedf(note.flow.x, 0.1), snappedf(note.flow.z, 0.1)]
		out.end = [snappedf(who.center().x, 0.1), snappedf(who.center().z, 0.1)]
	row.outs.append(out)
	if args.verbose == "1" and by == null:
		print("  out alone ", out)


## Nobody gets the credit: what was it then?
func _why_alone(who: Node, hit: Array) -> String:
	if hit and hit[3] - game.clock < 5.0:
		return "arena blow" if hit[1] == null else "late blow"
	var note: Dictionary = trail.get(who, {})
	if note and not arena.map.is_floor(note.at + Vector3.UP * 0.3, -0.05) and not arena.map.surface_under(note.at + Vector3.UP * 0.3) >= 0:
		return "floor went"
	if &"wind" in arena and arena.wind.phase == 2:
		return "gust"
	if &"sea" in arena and (arena.map.level() > -0.3 or who.center().z > arena.map.brink - 0.5):
		return "tide"
	if &"pull" in arena and arena.pull.phase == 2:
		return "star"
	return "walked"


func _report() -> void:
	var lengths := rows.map(func(r: Dictionary) -> float: return r.seconds)
	lengths.sort()
	var why := {}
	var outs := 0
	for r: Dictionary in rows:
		for out: Dictionary in r.outs:
			outs += 1
			why[out.why] = why.get(out.why, 0) + 1
	print("SUM %s: rounds %s, middle %.0f s, outs %d %s" % [args.level, lengths, lengths[lengths.size() / 2], outs, why])
