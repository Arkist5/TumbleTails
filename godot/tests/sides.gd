extends SceneTree
## In a team game everybody wears their side's colour: blue against red. Without teams everybody keeps their own.

var kit: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "sides")
	await kit.open_game()
	await kit.fight([0, 1], [3, 4, 5], {mode = &"stand", wins = 2, arena = 0, level = 1, teams = true}, false)
	var game: Node = kit.main.game
	var look: GDScript = load("res://front/app/look.gd")
	for fighter: Node in game.fighters:
		kit.check(look.of(fighter) == look.SIDES[0 if fighter.seat < 2 else 1], "seat %d is %s" % [fighter.seat, "blue" if fighter.seat < 2 else "red"])
	kit.check(_marks().size() == 1, "everybody stands on a disc when it is team against team")
	if not _marks().is_empty():
		kit.check(_marks()[0]._discs.size() == 5, "all five have one")
		await kit.seconds(0.3)
		var disc: MeshInstance3D = _marks()[0]._discs[game.fighters[0]]
		var gap: float = game.fighters[0].center().y - disc.global_position.y
		kit.check(disc.visible and gap > 0.3 and gap < 1.6, "it lies on the floor under their feet (%.2f)" % gap)
	kit.main.go(&"home")
	await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	await kit.fight([0, 1], [3, 4, 5], {mode = &"stand", wins = 2, arena = 0, level = 1, teams = false}, false)
	game = kit.main.game
	var seen := {}
	for fighter: Node in game.fighters:
		seen[look.of(fighter)] = true
	kit.check(seen.size() == 5, "five colours for five animals on their own")
	kit.check(_marks().is_empty(), "and no discs")
	kit.finish()


func _marks() -> Array[Node]:
	return root.find_children("*", "TeamMarks", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
