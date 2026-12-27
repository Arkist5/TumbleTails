extends SceneTree
## The chocolate follows the round, never the wall clock. Wait out the
## entire last minute to see the music, all seven collapses and overtime.

var kit: RefCounted
var game: Node
var mode: Node
var storm: RefCounted
var flood: Node3D
var a: Node3D
var b: Node3D
var out := ""
var moments := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			out = argument.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_storm")
	await kit.open_game()
	Settings.lineup.camera = 1
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "test both sides of the river")
	game = kit.main.game
	mode = game.mode
	a = game.fighters[0]
	b = game.fighters[1]
	storm = mode.storm
	flood = storm.flood
	root.get_node("Bus").mode_moment.connect(func(id: StringName, _where: Vector3, _power: float) -> void:
		moments[id] = moments.get(id, 0) + 1)
	await _wave()
	await _finale()
	await kit.finish()


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%s.jpg" % tag), 0.95)


func _glide() -> float:
	a.spawn(Vector3(-6.6, 0.12, 0.75), PI * 0.5)
	await kit.seconds(0.36)
	kit.axis(JOY_AXIS_LEFT_X, 1.0)
	await kit.seconds(0.62)
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	var x := a.global_position.x
	await kit.seconds(0.55)
	return a.global_position.x - x


func _wave() -> void:
	b.spawn(Vector3(5.95, 0.16, -1.15), -PI * 0.5)
	var dry: float = await _glide()
	kit.check(not flood.visible and flood.cover(a.global_position) == 0.0, "dry at the whistle")
	await _photo("00_dry")
	storm.next = 0.1
	await kit.seconds(1.0)
	kit.check(mode.count("floods") == 1 and moments.has(&"choc_rush") and not flood.visible, "warning ahead of the wave")
	await _photo("01_coming")
	await kit.seconds(2.0)
	kit.check(flood.level(-9.5) > flood.level(10.0), "rising upstream first")
	await _photo("02_river")
	await kit.seconds(1.9)
	await _photo("03_bank")
	await kit.seconds(1.4)
	kit.check(flood.cover(Vector3(6.1, 0.0, -2.0)) > 0.9 and flood.cover(Vector3(-6.1, 0.0, 6.5)) > 0.9, "over both banks")
	kit.check(flood.cover(Vector3.ZERO) > 0.95 and flood.cover(Vector3(0, -1.1, 11.5)) > 0.95, "bridge and ford are slick")
	kit.check(flood.cover(Vector3(0, 0, -12)) == 0.0 and flood.cover(Vector3(5.2, 0, -12)) == 0.0, "covered tunnel and porch stay dry")
	kit.check(flood.cover(Vector3(0, 0, -6)) == 0.0 and flood.cover(Vector3(6.4, 1.0, 5.4)) == 0.0, "neither a pit nor a crate counts as a wet road")
	kit.check(flood.level(0.0) < -0.1 and flood.level(11.5) < -1.1, "deep chocolate stays below the actual crossings")
	await _photo("04_full")
	var wet: float = await _glide()
	kit.check(wet > dry * 1.9 and wet < 1.7, "braking distance %.2f m dry, %.2f m wet" % [dry, wet])
	await _photo("05_skid")
	a.spawn(Vector3(0, 0.2, -12.1), 0)
	b.spawn(Vector3(0, -1.0, 11.5), PI)
	await kit.seconds(0.58)
	await _photo("06_routes")
	kit.check(flood.cover(a.global_position) == 0.0 and flood.cover(b.global_position) > 0.9, "real feet at different crossings")
	kit.check(await kit.until(func() -> bool: return not flood.visible, 8.5), "the banks dry out")
	kit.check(await kit.until(func() -> bool: return flood.age < 0.0, 3.2), "the river settles fully")
	kit.check(mode.count("spills") >= 2 and moments.has(&"choc_wave"), "the wave reached both players")
	var sounds: Dictionary = kit.main.sound.mixer.heard
	kit.check(sounds.has("choc_wave") and sounds.has("choc_rush"), "both the warning and the splash play")


func _finale() -> void:
	a.spawn(Vector3(18.8, 3.14, -3.5), -PI * 0.45)
	b.spawn(Vector3(21.9, 3.14, -6.0), PI)
	game.clock = 60.12
	await kit.seconds(0.67)
	kit.check(storm.finale and moments.get(&"castle_alarm") == 1, "one alarm at the final minute")
	kit.check(kit.main.sound.mixer.heard.get("castle_alarm") == 1, "the bell reached the mixer")
	await _photo("07_alarm")
	await kit.seconds(3.9)
	kit.check(kit.main.sound.announcer.said.count("castle_frenzy") == 1, "a single spoken warning ahead of the chocolate wave")
	kit.check(storm._warning and storm.fallen == 0, "crumble is telegraphed before the first loss")
	await _photo("08_tremor")
	await kit.seconds(0.78)
	kit.check(storm.fallen == 1 and mode.count("crumbled") == 2, "the two castles lost a matching piece")
	await _photo("09_fall")
	kit.check(await kit.until(func() -> bool: return storm.fallen == 3, 18.0), "secret ramps open if nobody has broken in")
	kit.check(game.arena.walls[0].is_open() and game.arena.walls[1].is_open(), "entrances open together")
	await _photo("10_ramps")
	var song: Node = kit.main.sound.music
	kit.check(song._rate > 1.03 and song._rate < 1.1, "orchestra picks up the pace")
	kit.check(await kit.until(func() -> bool: return storm.fallen == 7, 38.0), "the full last minute plays out")
	await _photo("11_final")
	kit.check(song._rate > 1.11 and song._rate <= 1.121 and mode.count("alarms") == 1, "final tempo bounded at 112 percent")
	kit.check(mode.count("crumbled") == 12 and mode.count("breaches") == 2, "all fourteen sections break just once")
	var sounds: Dictionary = kit.main.sound.mixer.heard
	kit.check(sounds.get("wafer_rattle") == 7 and sounds.get("wafer_break_1", 0) + sounds.get("wafer_break_2", 0) == 7, "one tremor and one crash per pair")
	kit.check(mode.count("floods") >= 4, "faster waves during the finale")
	kit.check(await kit.until(func() -> bool: return mode.golden, 5.0), "next capture wins")
	await kit.seconds(1.0)
	kit.check(mode.count("alarms") == 1 and storm.fallen == 7, "overtime cannot rewind the collapse")
	await _photo("12_overtime")
	game.clock = mode.round_time
	game.arena.begin_round()
	mode.begin_round()
	await kit.frames(8)
	kit.check(not storm.finale and song._rate == 1.0 and game.arena.look._finale == 0.0, "normal light and tempo on a new round")
	kit.check(flood.age < 0.0 and not flood.visible and not game.arena.walls[1].is_open(), "water and walls reset too")
