extends SceneTree
## Film the game itself for the offline play guide. Only the interface is
## out of shot. Keep all of the game's cameras, lights and actors.
## godot --path godot --fixed-fps 60 -s ABSOLUTE_PATH/photograph.gd -- OUTPUT

var folder := ""
var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	var view := root.get_texture().get_image()
	kit.check(view.get_size() == Vector2i(1920, 1080), "1080   " + label)
	kit.check(view.save_jpg(folder.path_join(label + ".jpg"), 0.91) == OK, "photo  " + label)


func _run() -> void:
	folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	kit = load("res://tests/front_kit.gd").new(self, "guide_album_%s" % OS.get_process_id())
	await kit.open_game()
	main = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.values.auto = false
	settings.values.quality = 2
	settings.lineup.camera = 1
	settings.apply_quality(root)
	main._ui.hide()
	main._over.hide()
	await kit.frames(72)
	await _snap("home")
	await kit.frames(59)
	await _snap("cast")
	var trail: GDScript = load("res://adventure/trail.gd")
	var handbook: GDScript = load("res://front/ui/guide/handbook.gd")
	var lessons: GDScript = load("res://front/practice/lesson.gd")
	var map: GDScript = load("res://front/match/match_setup.gd")
	var entries := []
	for i in handbook.GAMES.size():
		entries.append(handbook.entry(handbook.Tab.GAMES, i, main.passport))
	var text := {
		stops = trail.STOPS, games = entries, moves = lessons.LIST, tips = handbook.TECHNIQUES,
		combat = handbook.CONTROLS, extras = handbook.EXTRAS, levels = map.LEVELS,
	}
	var file := FileAccess.open(folder.path_join("pages.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(text, "  "))
	file.close()
	for stop in range(9):
		var two: Array[int] = [0, 1]
		for i in 2:
			main.players.sit(i, main.players._pad(i))
		var plan: RefCounted
		var label: String
		if stop < trail.STOPS.size():
			plan = trail.setup(stop, false, two)
			label = trail.STOPS[stop].id
		else:
			label = ["castle", "ball", "boss", "stand"][stop - trail.STOPS.size()]
			plan = map.new()
			plan.mode = StringName(label)
			plan.people = two
			plan.bots.assign([2, 3, 4, 5] if label == "boss" else [2, 3, 4, 5, 6, 7])
			plan.teams = label in ["castle", "ball"]
		seed(317)
		main.start_match(plan)
		if not await kit.until(func() -> bool: return main.game and main.game.phase > 0):
			kit.check(false, "opening " + label)
			break
		await kit.frames(34)
		await _snap(label)
		await kit.frames(41)
		await _snap(label + "_late")
		if not await kit.until(func() -> bool: return not main.wipe.busy and main.game.phase == 3):
			kit.check(false, "playing " + label)
			break
		if stop >= trail.STOPS.size():
			main.game.drive_seat(0, 1)
			main.game.drive_seat(1, 1)
			await kit.frames(122)
			await _snap(label + "_play")
		main.go(&"home")
		if not await kit.until(func() -> bool: return not main.wipe.busy and main.game == null):
			kit.check(false, "home " + label)
			break
		await kit.frames(15)
	await kit.finish()
