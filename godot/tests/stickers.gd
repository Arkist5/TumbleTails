extends SceneTree
## The sticker book: people earn stickers for the right thing and only that, bots never do, each one comes
## once, it is kept between evenings, and the book opens from the home screen.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "stickers")
	var settings: GDScript = load("res://front/app/settings.gd")
	await kit.open_game()
	var main: Node = kit.main
	var book: Node = main.book
	var bus: Node = root.get_node("Bus")
	kit.check(book.count() == 0 and settings.file.contains("front_test"), "an empty book, and not the real one")
	await kit.fight([0, 1], [3, 4, 5, 9], {wins = 1, level = 2})
	var game: Node = main.game
	game.bots.clear()
	var ada: Node = game.fighters[0]
	var bot: Node = game.fighters[2]
	var other: Node = game.fighters[3]
	var up := Vector3.UP

	bus.hit.emit(ada, bot, &"haymaker", 12.0, up, up)
	bus.knocked_out.emit(ada, bot, 2.0)
	await kit.frames(3)
	kit.check(book.earned.is_empty(), "a bot's haymaker earns nothing")
	bus.hit.emit(bot, ada, &"punch", 6.0, up, up)
	bus.knocked_out.emit(bot, ada, 2.0)
	await kit.frames(3)
	kit.check(not book.earned.has(&"goodnight"), "nor does a plain punch")
	bus.knocked_out.emit(bot, ada, 2.0)
	bus.hit.emit(bot, ada, &"haymaker", 12.0, up, up)
	await kit.frames(3)
	kit.check(book.earned.has(&"goodnight"), "a haymaker knock-out does, whichever is announced first")

	for time in 2:
		bus.blocked.emit(ada, bot, 5.0, up, true)
	bus.blocked.emit(ada, bot, 5.0, up, false)
	kit.check(not book.earned.has(&"no_thanks"), "two perfect blocks are not three")
	bus.blocked.emit(ada, bot, 5.0, up, true)
	kit.check(book.earned.has(&"no_thanks"), "three are")

	bus.thrown.emit(ada, bot, 10.0)
	bot.last_hit_by = ada
	bot._hit_age = 0.0
	bot.fall_out()
	kit.check(book.earned.has(&"delivery"), "thrown over the edge")
	kit.check(not book.earned.has(&"flying_kick") and not book.earned.has(&"two_for_one"), "and nothing else")
	bus.hit.emit(other, ada, &"dropkick", 12.0, up, up)
	other.last_hit_by = ada
	other._hit_age = 0.0
	other.fall_out()
	kit.check(book.earned.has(&"flying_kick") and book.earned.has(&"two_for_one"), "drop kicked out, right after the last one")
	for seat in [4, 5]:
		var last: Node = game.fighters[seat]
		last.last_hit_by = ada
		last._hit_age = 0.0
		last.fall_out()
	kit.check(book.earned.has(&"clean_sweep"), "four in one round")
	bus.ledge_caught.emit(ada)
	game.fighters[1].fall_out()
	await kit.until(func() -> bool: return game.phase >= 4, 2.0)
	for id: StringName in [&"top_dog", &"too_rowdy", &"at_ruins", &"not_today"]:
		kit.check(book.earned.has(id), "winning gives %s" % id)
	for id: StringName in [&"world_tour", &"crowned", &"at_fire", &"never_give_up", &"not_a_scratch"]:
		kit.check(not book.earned.has(id), "but not %s" % id)
	var count: int = book.count()
	book.give(&"top_dog", 0)
	kit.check(book.count() == count and book.fresh.count(&"top_dog") == 1, "each one only once")

	var again: Node = load("res://front/stickers/sticker_book.gd").new()
	root.add_child(again)
	kit.check(again.count() == count and again.fresh.size() == count, "kept for another evening")
	again.queue_free()

	await kit.until(func() -> bool: return main.place == 2, 12.0)
	await kit.until(func() -> bool: return not main.wipe.busy, 4.0)
	main.go(&"home")
	await kit.until(func() -> bool: return main.place == 0 and not main.wipe.busy, 6.0)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(1.0)
	kit.check(kit.page() == "stickers", "the book opens from home")
	kit.check(main.page.stops.size() == load("res://front/stickers/sticker_book.gd").in_book().size(), "a place for every sticker")
	kit.check(book.fresh.is_empty(), "and nothing is new any more")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_B)
	await kit.frames(4)
	kit.check(kit.page() == "home", "and closes again")
	await kit.finish()
