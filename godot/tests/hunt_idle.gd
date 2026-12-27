extends SceneTree
## Nobody presses anything for a long time, on every page, and then somebody does. The real thing is minutes=10,
## a page or two at a time.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_idle.gd [-- minutes=10] [pages=home,lineup]

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var minutes := 0.5
	var pages: PackedStringArray = ["home", "stickers", "lineup", "place", "pause", "results", "party"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("minutes="):
			minutes = arg.trim_prefix("minutes=").to_float()
		elif arg.begins_with("pages="):
			pages = arg.trim_prefix("pages=").split(",")
	kit = load("res://tests/front_kit.gd").new(self, "hunt_idle" + "".join(pages))
	await kit.open_game()
	main = kit.main
	for page in pages:
		if not await _reach(page):
			kit.check(false, "%s opens" % page)
			continue
		await kit.seconds(5.0)
		var before := get_node_count()
		await kit.seconds(minutes * 60.0)
		kit.check(kit.page() == page and get_node_count() <= before + 12, "%s after %d minutes: %d parts, then %d" % [page, minutes, before, get_node_count()])
		await kit.pad(JOY_BUTTON_DPAD_DOWN)
		await kit.pad(JOY_BUTTON_DPAD_UP)
		await _leave(page)
	await kit.finish()


func _reach(page: String) -> bool:
	match page:
		"stickers", "lineup":
			main.go(StringName(page))
		"place":
			main.players.sit(0, main.players.call(&"_pad", 0))
			main.pages[&"place"].animals.assign([0])
			main.go(&"place")
		"pause", "results":
			if not await kit.fight([0, 1], [2, 3], {wins = 1}):
				return false
			if page == "pause":
				await kit.pad(JOY_BUTTON_START)
			else:
				main.game.finish_round(main.game.fighters[0])
		"party":
			main.start_party([0, 1] as Array[int])
	return await kit.until(func() -> bool: return kit.page() == page and not main.wipe.busy, 20.0)


func _leave(page: String) -> void:
	main.go(&"home")
	kit.check(await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy, 6.0), "and from %s back home" % page)
