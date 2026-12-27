extends SceneTree
## The ribbons on the podium name a real action. A person who didn't
## lead a superlative must not inherit it as a consolation prize.

var kit: RefCounted
var game: Node
var board: Node
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "true_awards")
	await kit.open_game()
	kit.check(await kit.fight([0, 1], [2, 3], {mode = &"stand", wins = 1, teams = false, toys = false}), "four rivals")
	game = kit.main.game
	board = game.tally
	var one: Node3D = game.fighters[0]
	var two: Node3D = game.fighters[1]
	var bus := root.get_node("Bus")
	var spot: Vector3 = two.global_position
	two.spawn(spot + Vector3.UP * 34.0, 0.0)
	await kit.seconds(1.44)
	var air: float = board.counts[1].get("flight", 0.0)
	kit.check(air > 1.28 and air < 1.55 and not two.is_grounded(), "P2 airborne for %.2f s" % air)
	kit.check(_title(board.awards(2), "Most Airborne") == 1, "P2 flew the longest")
	two.spawn(spot, 0.0)
	await kit.seconds(0.35)
	kit.check(board._floats[1] < 0.16 and board.counts[1].flight < 1.65, "landing ends the flight")
	board.reset(4)
	board._most(two, "flight", 1.7)
	board._most(game.fighters[2], "flight", 2.3)
	board._add(game.fighters[2], "goals")
	var prizes: Array = board.awards(2, 2)
	kit.check(_title(prizes, "Most Airborne") != 1, "no superlative for second place")
	board.reset(4)
	for n in 5:
		bus.knocked_out.emit(two, one, 1.0)
	kit.check(board.counts[0].victims == 1 and _title(board.awards(2), "Professional Menace") == -1, "one opponent is only one victim")
	for other in [game.fighters[2], game.fighters[3]]:
		bus.knocked_out.emit(other, one, 2.0)
	kit.check(board.counts[0].victims == 3 and _title(board.awards(2), "Professional Menace") == 0, "three different rivals")
	for n in 3:
		bus.blocked.emit(one, two, 7.0, one.center(), true)
	board._add(game.fighters[3], "saved_against")
	kit.check(_title(board.awards(2), "Absolutely Robbed") == 1, "three attempts parried")
	board._most(game.fighters[2], "flight", 2.8)
	prizes = board.awards(2, 3)
	var names := {}
	var seats := {}
	for award in prizes:
		names[award.title] = true
		seats[award.seat] = true
	kit.check(names.size() == 3 and seats.size() == 3 and seats.has(0) and seats.has(1), "both people represented and no repeated title")
	board.reset(4)
	board._add(one, "own_goals")
	kit.check(_title(board.awards(2), "Wrong Way") == 0, "an own goal with no teammates")
	board.reset(4)
	one.team = 0
	game.fighters[2].team = 0
	board._add(one, "giveaways")
	board._add(two, "picks")
	kit.check(_title(board.awards(2), "Worst Teammate") == 0 and _title(board.awards(2), "Royal Thief") == 1, "a pass to the wrong team credits both sides")
	board.reset(4)
	one.team = -1
	game.fighters[2].team = -1
	kit.check(board.awards(2).is_empty(), "new game, no leftovers")
	board._add(one, "victims", 3)
	board._add(two, "denied", 4)
	board._most(game.fighters[2], "flight", 1.9)
	game.finish_round(one)
	kit.check(await kit.until(func() -> bool: return kit.page() == "results" and not kit.main.wipe.busy, 12.0), "reach awards")
	await kit.seconds(1.9)
	kit.check(kit.main.page.awards.size() == 3, str(kit.main.page.awards))
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("ribbons.jpg"), 0.96)
	await kit.finish()


func _title(prizes: Array, title: String) -> int:
	for award in prizes:
		if award.title == title:
			return award.seat
	return -1
