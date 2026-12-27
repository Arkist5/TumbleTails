extends SceneTree
## The welcome slices teach feeding. They never grow in the castle again.
## A human arriving first has room to practise.

var kit: RefCounted
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_pantry")
	await kit.open_game()
	Settings.lineup.camera = 1
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "start with a person in each castle")
	var game: Node = kit.main.game
	var mode: Node = game.mode
	var blue: Node3D = game.fighters[0]
	var red: Node3D = game.fighters[1]
	var slice: Node3D = mode.first_slices[0]
	var spare: Node3D = mode.first_slices[1]
	kit.check(mode.cakes().size() == 7 and mode.pumpkins().size() == 6, "two in the pantry, five in play, and pumpkins ready")
	kit.check(mode._bots._save_for_player(slice, 0) and mode._bots._save_for_player(spare, 1), "friends let people move first")
	await _photo("00_start")
	blue.spawn(slice.global_position + Vector3(1.0, 0.15, 0), -PI * 0.5)
	await kit.seconds(1.8)
	kit.check(mode._bots._save_for_player(slice, 0) and not mode._bots._save_for_player(spare, 1), "only the slice next to a person is reserved")
	var other := red.global_position
	kit.check(mode.prompt(blue) == &"grab", "the first slice has a grab prompt")
	await _photo("01_take")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	kit.check(await kit.until(func() -> bool: return blue.holding() == slice, 1.2), "press RT to carry it")
	var goal: Vector3 = mode.kings[0].home
	var move := Vector2(goal.x - blue.global_position.x, goal.z - blue.global_position.z).normalized()
	kit.axis(JOY_AXIS_LEFT_X, move.x)
	kit.axis(JOY_AXIS_LEFT_Y, move.y)
	kit.check(await kit.until(func() -> bool: return mode.kings[0].bites > 0, 1.65), "carry it all the way to the throne")
	kit.axis(JOY_AXIS_LEFT_X, 0)
	kit.axis(JOY_AXIS_LEFT_Y, 0)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	await kit.frames(8)
	kit.check(blue.holding() == null and mode.count("cakes") == 1 and mode.kings[0].bites == 1, "just one bite")
	await _photo("02_gulp")
	var field: Array = mode.cakes().filter(func(cake: Node) -> bool: return cake.spot >= 0)
	field[0].vanish()
	await kit.seconds(8.25)
	kit.check(mode.cakes().size() == 6 and not is_instance_valid(slice) and is_instance_valid(spare), "one field cake grew back, the pantry stayed empty")
	kit.check(red.global_position.distance_to(other) < 0.3, "a second controller can stay still")
	game.restart()
	await kit.frames(8)
	kit.check(mode.first_slices.size() == 2 and mode.cakes().size() == 7 and mode.kings[0].bites == 0, "fresh slices, no duplicates after a restart")
	await kit.finish()


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(tag + ".jpg"), 0.96)
