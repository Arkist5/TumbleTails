extends SceneTree
## Films toys in use in a real arena and lays the frames out on one sheet per toy.
## godot --path godot --resolution 1280x720 --fixed-fps 60 -s art/toys/film.gd -- mallet pie [level=wind] [far] [every=6] [from=0.0]
## Sheets land in shots/toys/<name>.jpg. `far` keeps the game's own camera and whole frames.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var names := []
	var level := &"ruins"
	var far := false
	var every := 6
	var from := 0.0
	var hold := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			level = StringName(arg.trim_prefix("level="))
		elif arg.begins_with("every="):
			every = arg.trim_prefix("every=").to_int()
		elif arg.begins_with("from="):
			from = arg.trim_prefix("from=").to_float()
		elif arg.begins_with("hold="):
			hold = arg.trim_prefix("hold=").to_int()
		elif arg == "far":
			far = true
		else:
			names.append(arg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/toys"))
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "toy_film")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var place: int = load("res://front/match/match_setup.gd").level_named(level)
	await kit.fight([0, 1], [3], {wins = 9, arena = place, toys = false})
	var crew: Node = load("res://art/toys/film_crew.gd").new()
	crew.game = kit.main.game
	crew.hold_from = hold
	kit.main.game.add_child(crew)
	kit.main.game.move_child(crew, 0)
	for name: String in names:
		await crew.shoot(name, far, every, from)
	quit()
