extends SceneTree
## Films Galesail Peaks doing its tricks: a gust, the cannon, a vent, an island leaving.
## godot --path godot --resolution 1920x1080 -s art/wind/film_gale.gd -- [gust] [cannon] [drift] [close]
## Pictures land in shots/wind_gale/.

const OUT := "res://shots/wind_gale"

var main: Node
var kit: RefCounted
var arena: Node
var shots := 0


func _initialize() -> void:
	_run.call_deferred()


func _snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [OUT, label, shots], 0.9)
	shots += 1


func _reel(label: String, count: int, every: float) -> void:
	shots = 0
	for i in count:
		await _snap(label)
		await kit.seconds(every)


func _run() -> void:
	var wanted := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	kit = load("res://tests/front_kit.gd").new(self, "film")
	await kit.open_game()
	main = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var at: int = load("res://front/match/match_setup.gd").level_named(&"wind")
	await kit.fight([0, 1], [3, 4, 5, 9], {wins = 9, arena = at}, false)
	await kit.until(func() -> bool: return main.game.phase == 3)
	arena = main.game.arena
	await kit.seconds(0.6)
	if wanted.is_empty() or "gust" in wanted:
		arena.wind.call_gust(0.0)
		await _reel("gust", 8, 0.45)
	if wanted.is_empty() or "cannon" in wanted:
		arena.wind.phase = 0
		arena.wind.time = 20.0
		var people: Array = main.game.living()
		var out: Vector3 = arena.cannon.way()
		people[-1].spawn(out * 2.2, 0.0)
		people[0].spawn(-out * 1.2, arena.cannon.yaw)
		await kit.seconds(0.2)
		arena.cannon.set_off(people[0])
		await kit.seconds(0.18)
		await _reel("cannon", 5, 0.08)
	if wanted.is_empty() or "drift" in wanted:
		arena.map.clock = 23.6
		arena.wind.time = 1.0
		await kit.seconds(1.2)
		await _reel("drift", 5, 0.9)
	print("shots done, gpu fps ", Performance.get_monitor(Performance.TIME_FPS))
	quit()
