extends SceneTree
## On every page, once it has settled, each button can be reached with the stick alone, and down
## never jumps over a row. Godot --headless --fixed-fps 60 --path . -s tests/front_reach.gd

const WAYS := [&"up", &"down", &"left", &"right"]

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "front_reach")
	await kit.open_game()
	main = kit.main
	await _page(&"home")
	kit.check(_step(1, &"down") == 2, "down from Stickers is Settings, not Quit")
	kit.check(_step(2, &"right") == 3 and _step(3, &"left") == 2, "How to play is beside it")
	kit.check(_step(2, &"down") == 4 and _step(3, &"down") == 4, "and Quit below both")
	for page: StringName in [&"stickers", &"settings", &"place"]:
		main.go(page)
		await _page(page)
	main.go(&"home")
	await _page(&"home")
	await kit.fight([0, 1], [3], {wins = 1})
	await kit.pad(JOY_BUTTON_START)
	await _page(&"pause")
	await kit.pad(JOY_BUTTON_B)
	main.game.finish_round(main.game.fighters[0])
	await _page(&"results")
	await kit.finish()


func _page(name: StringName) -> void:
	kit.check(await kit.until(func() -> bool: return kit.page() == String(name) and not main.wipe.busy, 25.0), "%s opens" % name)
	await kit.seconds(1.5)
	var page: Node = main.page
	if page == null:
		return
	var open: Array[int] = []
	for index in page.stops.size():
		if page.stops[index].is_visible_in_tree() and page.stops[index].get(&"disabled") != true:
			open.append(index)
	var seen: Array[int] = [page.at]
	var next: Array[int] = [page.at]
	while next:
		var from: int = next.pop_back()
		for way: StringName in WAYS:
			var to := _step(from, way)
			if not seen.has(to):
				seen.append(to)
				next.append(to)
	page.focus(0, false)
	var missed := open.filter(func(index: int) -> bool: return not seen.has(index))
	kit.check(missed.is_empty(), "%s: all %d can be reached, missed %s" % [name, open.size(), missed])


func _step(from: int, way: StringName) -> int:
	main.page.focus(from, false)
	main.page._move(way)
	return main.page.at
