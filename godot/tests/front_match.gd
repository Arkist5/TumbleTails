extends SceneTree
## A whole match with nobody at the controls reaches the podium. One press starts it again as if
## the last one never happened.

var kit_name := "match"
var bots := 5
var wins := 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, kit_name)
	await kit.open_game()
	var main: Node = kit.main
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people = [] as Array[int]
	setup.bots.assign(range(bots))
	setup.wins = wins
	setup.level = 2
	var ended := []
	var bus := root.get_node("Bus")
	bus.round_ended.connect(func(winner: Node) -> void: ended.append(winner))
	main.start_match(setup)
	kit.check(await kit.until(func() -> bool: return main.game != null and main.game.phase == 3), "the fight starts")
	var limits := []
	for round_number in 12:
		var before := ended.size()
		var began := Engine.get_process_frames()
		if not await kit.until(func() -> bool: return ended.size() > before or main.place == 2, 140.0):
			break
		limits.append((Engine.get_process_frames() - began) / 60)
		if main.game.winner:
			break
	print("  rounds lasted ", limits, " s")
	kit.check(main.game.winner != null, "somebody wins")
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 8.0), "the podium follows")
	await kit.seconds(1.5)
	kit.check(main.pages[&"results"].awards.size() > 0, "there are awards")
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return main.place == 1 and main.game.phase == 3, 6.0), "one press starts a rematch")
	kit.check(main.game.wins.max() == 0 and main.game.round_number == 1, "the score is clean")
	kit.check(main.game.living().size() == bots, "everybody is back")
	var fighters: Script = load("res://fighter/fighter.gd")
	kit.check(fighters.all.size() == bots, "nobody from the last match is left over")
	var fresh := true
	for fighter: Node3D in main.game.fighters:
		var at: Vector3 = main.game.arena.spawn_points()[fighter.seat].origin
		fresh = fresh and fighter.state == 0 and fighter.stamina > 95.0 and fighter.visible and fighter.holding() == null and fighter.held_by() == null and fighter.last_hit_by == null and fighter.global_position.distance_to(at) < 1.0
	kit.check(fresh, "all standing at their places, rested and empty-handed")
	kit.check(Engine.time_scale == 1.0, "time runs normally")
	var nodes := root.get_tree().get_node_count()
	main.effects._smoke[main.game.fighters[0]] = 0.0
	main.go(&"home")
	await kit.seconds(2.0)
	kit.check(main.effects._smoke.is_empty(), "so does the smoke behind a flying animal")
	kit.check(fighters.all.is_empty(), "the fighters go when the match does")
	print("  nodes in the fight ", nodes, ", at home ", root.get_tree().get_node_count())
	await kit.finish()
