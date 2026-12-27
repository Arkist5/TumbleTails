extends SceneTree
## Two real seats on the way to the podium, then a table of results,
## rematches, hand-offs and simulated interruptions under a test profile.

var kit: RefCounted
var game: Node
var wall: RefCounted
var path := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "rivalry")
	await kit.open_game()
	wall = kit.main.honours
	path = wall.file.path
	kit.check(path.ends_with("front_test_rivalry_honours.json") and not FileAccess.file_exists(path), "no new file from visiting Home")
	kit.check(wall.played() == 0 and wall.count() == 0, "empty room")
	kit.check(await kit.fight([0, 1], [2, 3], {mode = &"stand", wins = 1, teams = false, toys = false}), "two local seats")
	game = kit.main.game
	wall.record(game)
	kit.check(wall.played() == 0 and not game.tally.awarded, "nothing on abandoning a game")
	game.tally._most(game.fighters[0], "flight", 2.31)
	game.tally._add(game.fighters[1], "victims", 3)
	game.finish_round(game.fighters[1])
	kit.check(await kit.until(func() -> bool: return kit.page() == "results" and not kit.main.wipe.busy, 12.0), "podium")
	kit.check(wall.played() == 1 and wall.p2 == 1 and wall.leader == 2 and wall.run == 1 and wall.together == 0, "first result is P2")
	kit.check(wall.earned("first") and wall.earned("flight") and wall.earned("menace") and not wall.earned("rivalry"), "three awards for two players")
	kit.check(wall.just_won.size() == 3 and wall.fresh.size() == 3 and FileAccess.file_exists(path), "first save")
	wall.record(game)
	kit.check(wall.p2 == 1 and wall.file.revision == 1, "one result per final")
	if not FileAccess.file_exists(path):
		await kit.finish()
		return
	var copy := _read()
	kit.check(copy.p2 == 1 and copy.count() == 3 and copy.fresh.size() == 3 and copy.just_won.is_empty(), "latest kept through reload")
	kit.check(copy.recent[0].a == 0 and copy.recent[0].b == 1 and copy.recent[0].left == 0 and copy.recent[0].right == 1 and copy.recent[0].mode == "stand", "the right faces, mode and score")
	wall.seen()
	kit.check(_read().fresh.is_empty() and FileAccess.file_exists(path + ".prev"), "seen and backed up")
	copy.seen()
	kit.check(copy.file.read_only and _read().file.revision == 2, "second running game cannot overwrite a newer save")
	kit.main.go(&"rematch")
	kit.check(await kit.until(func() -> bool: return game.phase == 3, 8.0), "ready for rematch")
	game.finish_round(game.fighters[1])
	kit.check(await kit.until(func() -> bool: return kit.page() == "results" and not kit.main.wipe.busy, 12.0), "podium after rematch")
	kit.check(wall.run == 2 and wall.p2 == 2 and wall.played() == 2 and wall.fresh.is_empty(), "P2 streak")
	_result(2)
	kit.check(wall.p1 == 0 and wall.p2 == 2 and wall.other == 1 and wall.leader == 0 and wall.run == 0 and wall.earned("rivalry"), "third-party win breaks a streak")
	_result(0)
	_result(0)
	_result(0)
	kit.check(wall.run == 3 and wall.leader == 1, "P1 answers back")
	game.fighters[0].team = 0
	game.fighters[1].team = 0
	game.fighters[2].team = 1
	game.fighters[3].team = 0
	_result(3)
	_result(2)
	game.lost = true
	_result(0)
	game.lost = false
	kit.check(wall.earned("double") and wall.joint == 1 and wall.together == 3 and wall.played() == 6 and wall.run == 3, "bot teammate win, opponent win and a boss loss")
	game.fighters[1].team = 1
	_result(2)
	kit.check(wall.p2 == 3 and wall.leader == 2 and wall.run == 1, "P2's team wins")
	for index in 28:
		_result(0)
	copy = _read()
	kit.check(copy.played() == 35 and copy.run == 28 and copy.recent.size() == 24 and copy.joint == 1, "lifetime scores with a bounded recent list")
	game.hand_to_bot(1)
	game.tally.reset(4)
	game.tally._add(game.fighters[1], "goals", 3)
	game.winner = game.fighters[1]
	wall.record(game)
	kit.check(wall.played() == 35 and wall.together == 3 and not wall.earned("ball"), "handover cannot win a rivalry or earn a trophy")
	_result(0)
	kit.check(_read().played() == 35, "still one person")
	var book: Node = kit.main.book
	book.earned[&"castle_deliver"] = true
	book.earned[&"grumble_more"] = true
	copy = _read()
	kit.check(copy.earned("boss") and copy.earned("king") and not wall.earned("king"), "earlier sticker evidence is honoured on opening")
	_check_file()
	await kit.finish()


func _result(seat: int) -> void:
	game.tally.reset(4)
	game.winner = game.fighters[seat]
	for index in game.wins.size():
		game.wins[index] = int(index == seat or game.allies(game.fighters[index], game.winner))
	wall.record(game)


func _read() -> RefCounted:
	var copy: RefCounted = load("res://front/honours/honours.gd").new()
	copy.read(kit.main.book)
	return copy


func _write(where: String, text: String) -> void:
	var file := FileAccess.open(where, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _check_file() -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var next := base.duplicate(true)
	next.revision += 1
	next.data.together += 1
	_write(path + ".new", JSON.stringify(next))
	var copy := _read()
	kit.check(copy.file.recovered and copy.together == 4, "a complete staged save survives a crash")
	copy.seen()
	kit.check(_read().file.revision == int(next.revision) + 1 and not FileAccess.file_exists(path + ".new"), "promotion and another verified write")
	_write(path, "{")
	copy = _read()
	kit.check(copy.file.recovered and copy.file.revision == int(next.revision) and copy.joint == 1, "torn primary restores the previous verified record")
	copy.seen()
	kit.check(not _read().file.recovered and _read().together == 4, "the recovered data can be saved again")
	for kind in ["bad face", "too many", "fraction", "bad streak", "bogus id", "bad type", "huge"]:
		var bad := next.duplicate(true)
		bad.revision += 50
		match kind:
			"bad face": bad.data.recent[0].b = 999
			"too many": bad.data.recent.append(bad.data.recent[0])
			"fraction": bad.data.p1 = 0.5
			"bad streak": bad.data.leader = 2
			"bogus id": bad.data.best["cheats"] = 1
			"bad type": bad.data.recent[0] = null
			"huge": bad["stuff"] = "      ".repeat(50000)
		_write(path + ".new", JSON.stringify(bad))
		kit.check(_read().file.revision == int(next.revision) + 1, "reject " + kind)
	var future := next.duplicate(true)
	future.version = 2
	_write(path, JSON.stringify(future))
	copy = _read()
	copy.seen()
	kit.check(copy.file.read_only and FileAccess.get_file_as_string(path) == JSON.stringify(future), "never overwrite data from a newer game")
	_write(path, "damaged")
	_write(path + ".prev", "damaged")
	copy = _read()
	copy.seen()
	kit.check(copy.file.read_only and FileAccess.get_file_as_string(path) == "damaged", "keep unrecoverable files intact")
