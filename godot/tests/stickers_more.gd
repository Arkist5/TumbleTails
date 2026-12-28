extends SceneTree
## The second half of the sticker book: toys, things that add up over many evenings, the party, and turning pages.

var kit: RefCounted
var main: Node
var book: Node
var bus: Node


func _initialize() -> void:
	_run.call_deferred()


func _has(id: StringName) -> bool:
	return book.earned.has(id)


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "stickers_more")
	await kit.open_game()
	main = kit.main
	book = main.book
	bus = root.get_node("Bus")
	await _toys()
	await _match_ends()
	await _crown()
	_party()
	_kept()
	await _pages()
	await kit.finish()


func _toys() -> void:
	await kit.fight([0, 1], [3, 4, 5, 9], {wins = 2, level = 2})
	var game: Node = main.game
	game.bots.clear()
	var ada: Node = game.fighters[0]
	var bot: Node = game.fighters[3]
	var up := Vector3.UP
	for move: Array in [[&"toy_mallet", &"pancake"], [&"toy_bubble", &"bubble_wrap"], [&"toy_pie", &"pie_face"], [&"bell", &"ding_dong"], [&"prop", &"bullseye"]]:
		bus.hit.emit(ada, bot, move[0], 5.0, up, up)
		bus.hit.emit(bot, null, move[0], 5.0, up, up)
		kit.check(not _has(move[1]), "%s: not for a bot, nor for nobody" % move[1])
		bus.hit.emit(bot, ada, move[0], 5.0, up, up)
		kit.check(_has(move[1]), "%s: for a person" % move[1])
	bus.hit.emit(bot, ada, &"toy_chicken", 2.2, up, up)
	kit.check(not _has(&"fowl_play"), "one slap is not five")
	bus.hit.emit(bot, ada, &"toy_chicken", 9.7, up, up)
	kit.check(_has(&"fowl_play"), "the fifth is the big one")
	bus.hit.emit(ada, null, &"toy_cushion", 3.0, up, up)
	kit.check(_has(&"excuse_me"), "a cushion")
	for index in 5:
		kit.check(not _has(&"sandman"), "%d naps are not enough" % index)
		bus.knocked_out.emit(bot, ada, 2.0)
	kit.check(_has(&"sandman"), "five are")
	var drops: Node = game.get_children().filter(func(node: Node) -> bool: return node.has_method(&"find_spot"))[0]
	kit.check(drops != null, "toys come down here")
	for kind: String in ["mallet", "glove", "wand", "umbrella", "chicken", "pie"]:
		var toy: Node = load("res://toys/toy_%s.gd" % kind).new()
		toy.kind = StringName(kind)
		bus.grabbed.emit(bot, toy)
		bus.grabbed.emit(ada, toy)
		bus.grabbed.emit(ada, toy)
		toy.free()
	kit.check(book.progress(&"toy_box") == [6, 7] and not _has(&"toy_box"), "six toys tried")
	var last: Node = load("res://toys/toy_cushion.gd").new()
	last.kind = &"cushion"
	bus.grabbed.emit(ada, last)
	var art := weakref(last.art) as WeakRef
	last.free()
	kit.check(not art.get_ref(), "an unused toy takes its artwork with it")
	kit.check(_has(&"toy_box"), "and the seventh")


func _match_ends() -> void:
	var game: Node = main.game
	var ada: Node = game.fighters[0]
	game.wins[0] = 2
	book._on_match_ended(game.fighters[3])
	kit.check(book.wins == 0, "a bot's win counts for nobody")
	book._on_match_ended(ada)
	kit.check(book.wins == 1 and book.won_with.size() == 1 and book.won_with[0] == 0, "one win, with one animal")
	kit.check(_has(&"flawless") and not _has(&"full_house") and not _has(&"dream_team"), "flawless, but not a full house nor a team")
	game.wins[3] = 1
	book.earned.erase(&"flawless")
	book._on_match_ended(ada)
	kit.check(not _has(&"flawless"), "a lost round is not flawless")
	game.sudden = true
	book._on_round_ended(ada)
	kit.check(_has(&"photo_finish"), "sudden death")
	for turn in 8:
		kit.check(not _has(&"regular"), "%d wins" % book.wins)
		book._on_match_ended(ada)
	kit.check(_has(&"regular") and not _has(&"legend"), "ten wins")
	book.won_with.assign(range(11))
	ada.animal = 11
	book._on_match_ended(ada)
	kit.check(_has(&"menagerie"), "won with all twelve")
	ada.animal = 0
	main.go(&"home")
	await kit.until(func() -> bool: return main.game == null and not main.wipe.busy, 6.0)
	await kit.fight([0, 1], [3, 4, 5, 9], {wins = 2, teams = true})
	book._on_match_ended(main.game.fighters[1])
	kit.check(_has(&"dream_team"), "two people on one side")
	main.go(&"home")
	await kit.until(func() -> bool: return main.game == null and not main.wipe.busy, 6.0)


func _crown() -> void:
	await kit.fight([0, 1], [3], {mode = &"crown"})
	main.game.bots.clear()
	main.game.mode._give(main.game.fighters[1])
	await kit.seconds(6.0)
	kit.check(not _has(&"long_reign"), "six seconds are not ten")
	await kit.seconds(5.0)
	await kit.until(func() -> bool: return _has(&"long_reign"), 6.0)
	kit.check(_has(&"long_reign"), "ten are (%.1f, %s, phase %d)" % [book._reign, main.game.mode.crown.wearer, main.game.phase])
	main.go(&"home")
	await kit.until(func() -> bool: return main.game == null and not main.wipe.busy, 6.0)


func _party() -> void:
	var party: RefCounted = load("res://front/party/party.gd").from_lineup([0, 1] as Array[int])
	party.stars.fill(0)
	party.stars[2] = 9
	book.party_over(party)
	kit.check(not _has(&"party_win"), "a bot wins the party")
	party.stars[1] = 12
	book.party_over(party)
	kit.check(_has(&"party_win") and not _has(&"party_five"), "a person does, by three")
	party.stars[1] = 14
	book.party_over(party)
	kit.check(_has(&"party_five"), "by five")


func _kept() -> void:
	var again: Node = load("res://front/stickers/sticker_book.gd").new()
	root.add_child(again)
	kit.check(again.wins == book.wins and again.toys_tried.size() == 7 and again.won_with.size() == 12 and again.count() == book.count(), "all kept for another evening")
	again.queue_free()


func _pages() -> void:
	book.fresh.clear()
	main.pages[&"stickers"].at = 0
	main.go(&"stickers")
	await kit.seconds(0.6)
	var page: Control = main.page
	kit.check(page.stops.size() == 72 and page._open == 0, "72 places, open at the front")
	for turn in 8:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(page._open == 1 and page.at == 24, "eight to the right turns the page")
	kit.check(page.stops.filter(func(stop: Control) -> bool: return stop.visible).size() == 24, "24 to look at")
	await kit.seconds(0.6)
	for turn in 8:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(page._open == 2 and page.at == 48, "and again to the castle page")
	kit.check(page.stops.filter(func(stop: Control) -> bool: return stop.visible).size() == 24, "24 on the last one")
	await kit.seconds(0.6)
	for turn in 9:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(page._open == 2 and page.at == 63, "and there the book ends")
	for turn in 8:
		await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(page._open == 1 and page.at == 39, "back a page")
	await kit.seconds(0.6)
	for turn in 8:
		await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(page._open == 0 and page.at == 15, "back over the edge")
	await kit.pad(JOY_BUTTON_B)
	await kit.frames(4)
	kit.check(kit.page() == "home", "and closed")
