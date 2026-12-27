extends SceneTree
## Many matches in one evening: nothing may pile up, no signal may be connected twice, nobody may listen
## after their match is gone. Every mode in turn, by rematch and by new matches.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_pile.gd [-- part=1] [matches=12]

## Two halves, so each is done well within its time.
const PARTS: Array = [[&"stand", &"crown", &"tick"], [&"ball", &"boss", &"castle"]]

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var matches := 12
	var modes: Array = PARTS[0] + PARTS[1]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("matches="):
			matches = arg.trim_prefix("matches=").to_int()
		elif arg.begins_with("part="):
			modes = PARTS[arg.trim_prefix("part=").to_int() - 1]
	kit = load("res://tests/front_kit.gd").new(self, "hunt_pile")
	await kit.open_game()
	main = kit.main
	var after := []
	for index in matches:
		var setup: RefCounted = load("res://front/match/match_setup.gd").new()
		setup.mode = modes[index % modes.size()]
		setup.people.assign([0, 1])
		setup.bots.assign([2, 3, 4])
		setup.arena = index % 6
		setup.wins = 1
		setup.teams = setup.mode in [&"ball", &"castle"]
		main.players.sit(0, main.players.call(&"_pad", 0))
		main.players.sit(1, main.players.call(&"_pad", 1))
		main.start_match(setup)
		if not await _fighting():
			kit.check(false, "match %d starts" % index)
			break
		for go in 2:
			await kit.seconds(0.5)
			# Something in a paw, somebody in somebody's arms, stars round a head.
			for drops in main.game.get_children():
				if drops.has_method(&"find_spot"):
					drops.send(drops.draw(), main.game.fighters[0].global_position + Vector3(0.5, 0, 0))
			main.game.fighters[1].take_hit(main.game.fighters[0], &"haymaker", 12.0, main.game.fighters[1].center(), Vector3.UP)
			await kit.seconds(0.4)
			main.game.wins[0] = main.game.setup.wins - 1
			main.game.finish_round(main.game.fighters[0])
			await kit.until(func() -> bool: return kit.page() == "results" and not main.wipe.busy, 15.0)
			if go == 0:
				main.go(&"rematch")
				await _fighting()
		main.go(&"home")
		await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy, 6.0)
		await kit.seconds(1.5)
		after.append(_count())
		print("  %2d %-6s %s" % [index, setup.mode, after[-1]])
	# The first round of modes loads things that stay.
	var first: Dictionary = after[modes.size() - 1]
	var last: Dictionary = after[-1]
	kit.check(last.nodes <= first.nodes + 12, "nodes: %d, then %d" % [first.nodes, last.nodes])
	kit.check(last.orphans <= first.orphans + 2, "nodes outside the tree: %d, then %d" % [first.orphans, last.orphans])
	kit.check(last.ears <= first.ears, "listeners on the bus: %d, then %d" % [first.ears, last.ears])
	kit.check(last.objects <= first.objects + 60 * (matches / float(modes.size())), "objects: %d, then %d" % [first.objects, last.objects])
	kit.check(_twice().is_empty(), "nothing is connected twice: %s" % [_twice()])
	await kit.finish()


func _fighting() -> bool:
	return await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy and kit.page() == "", 20.0)


func _count() -> Dictionary:
	var bus: Node = root.get_node("Bus")
	var ears := 0
	for entry in bus.get_signal_list():
		ears += bus.get_signal_connection_list(entry.name).size()
	return {nodes = get_node_count(), orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), ears = ears, objects = int(Performance.get_monitor(Performance.OBJECT_COUNT))}


func _twice() -> Array[String]:
	var out: Array[String] = []
	var bus: Node = root.get_node("Bus")
	for entry in bus.get_signal_list():
		var seen := {}
		for link in bus.get_signal_connection_list(entry.name):
			var ear: Callable = link.callable
			if not ear.is_custom():
				var key := "%s %s" % [ear.get_object_id(), ear.get_method()]
				if seen.has(key):
					out.append("%s -> %s" % [entry.name, key])
				seen[key] = true
	return out
