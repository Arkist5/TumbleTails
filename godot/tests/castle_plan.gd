extends SceneTree
## Turn the pause card over with Y. The map is a snapshot of actual play,
## cannot move the world, and leaves Resume selected.

var kit: RefCounted
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_plan")
	await kit.open_game()
	var main: Node = kit.main
	Settings.lineup.camera = int(OS.get_cmdline_user_args().has("shared"))
	kit.check(await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {mode = &"castle", wins = 3}), "enter the siege")
	var game: Node = main.game
	await kit.seconds(1)
	await kit.pad(JOY_BUTTON_START)
	await kit.frames(21)
	var page: Node = main.page
	kit.check(paused and page and kit.page() == "pause", "pause")
	if kit.failures:
		await kit.finish()
		return
	await _photo("00_controls")
	var now: float = game.mode.played
	await kit.pad(JOY_BUTTON_Y, 1)
	kit.check(not page.plan_open, "an opponent's late jump does not turn the page")
	await kit.pad(JOY_BUTTON_Y)
	kit.check(page.plan_open and page.at == 0 and game.mode.played == now, "Y shows the map with the world frozen")
	await _photo("01_map")
	var map: RefCounted = page._map
	if out:
		var west: Vector2 = map.point(game.mode.kings[0].home)
		var east: Vector2 = map.point(game.mode.kings[1].home)
		kit.check(west.x < east.x and map.yard.has_point(west) and map.yard.has_point(east), "both kings on the right banks")
	await kit.pad(JOY_BUTTON_Y)
	kit.check(not page.plan_open and paused, "back to the buttons")
	await kit.pad(JOY_BUTTON_B)
	kit.check(not paused and main.page == null and game.mode.played > now, "resume")
	game.clock = 43.0
	var wall: Node = game.mode.place.walls[1]
	wall.hit(0, 20, wall.sections[0].global_position, &"punch")
	game.mode.kings[1].global_position = Vector3(0.3, 1.3, 0)
	game.mode.kings[0].global_position = Vector3(-0.3, 1.3, 0)
	game.fighters[0].spawn(Vector3(0.6, 0.2, -0.45), 0)
	game.fighters[1].spawn(Vector3(0.1, 0.2, -0.13), PI)
	game.mode.storm.flood.at_time(6.0, 0.0)
	await kit.frames(3)
	await kit.pad(JOY_BUTTON_START, 1)
	await kit.frames(19)
	kit.check(not page.plan_open, "a new pause offers the normal controls")
	await kit.pad(JOY_BUTTON_Y, 1)
	kit.check(page.plan_open and wall.is_open() and game.mode.storm.finale, "the other player can check a new position")
	await _photo("02_chase")
	await kit.pad(JOY_BUTTON_A, 1)
	kit.check(not paused and main.page == null, "A still resumes")
	await kit.finish()


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(tag + ".jpg"), 0.96)
