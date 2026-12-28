class_name Settings
## What the players chose, kept between runs in user://settings.cfg.

## [section, default]. Volumes are 0..10. Levels index the names shown in the menu.
const DEFAULTS := {
	master = 8, music = 6, effects = 9, voices = 8, announcer = 8, ambience = 6,
	subtitles = 0, tips = true, shake = 2, rumble = 2, hitstop = true,
	quality = 2, auto = true, rung = 2, fullscreen = true, fps = 0, vsync = true,
}
## What can be set about the follow camera while playing, see CameraDials: name, from, to, step, start, unit.
const DIALS := {
	far = ["Distance", 4.0, 18.0, 0.5, 9.0, " m"],
	tilt = ["Height", 6.0, 55.0, 1.0, 22.0, "°"],
	wide = ["Wide view", 30.0, 80.0, 1.0, 50.0, "°"],
	turn = ["Turning speed", 1.0, 10.0, 0.5, 5.0, ""],
	swing = ["Turns by itself", 0.0, 10.0, 0.5, 4.0, ""],
}
## Ordinary ConfigFile comments. An interrupted save can end on a valid
## line boundary, leaving a readable volume but no wardrobe or records.
const BEGIN_SAVE := "; Tumble Tails\n"
const END_SAVE := "; End of save\n"

const FPS := [0, 60, 90, 120, 144, 165, 240]

static var values := DEFAULTS.duplicate()
## The last line-up, so a second evening starts where the first ended.
static var lineup := {animals = [0, 1], bots = 3, level = 1, teams = false, wins = 3, arena = "surprise", mode = "stand", toys = true, camera = 0}
## How the camera that follows one person stands.
static var follow := {far = 9.0, tilt = 22.0, wide = 50.0, turn = 5.0, swing = 4.0}
## Clothes: what each person wears, what came out of gift boxes, and what nobody tried on yet. See Closet.
static var wardrobe := Closet.tidy({})
## Best times and the like, by name.
static var records := {}
## Tests and films point this somewhere else so they never touch the real one.
static var file := "user://settings.cfg"
static var _changed: Array[Callable] = []


static func read() -> void:
	var config := ConfigFile.new()
	values = DEFAULTS.duplicate()
	wardrobe = Closet.tidy({})
	records = {}
	if not fetch(config, file):
		return
	for key: String in DEFAULTS:
		var saved: Variant = config.get_value("settings", key, DEFAULTS[key])
		if typeof(saved) == typeof(DEFAULTS[key]):
			values[key] = saved
	for key: String in lineup:
		var saved: Variant = config.get_value("lineup", key, lineup[key])
		if typeof(saved) == typeof(lineup[key]):
			lineup[key] = saved
	for key: String in follow:
		var saved: Variant = config.get_value("follow", key, follow[key])
		if saved is float and is_finite(saved):
			follow[key] = clampf(saved, DIALS[key][1], DIALS[key][2])
	var clothes := {}
	for key: String in wardrobe:
		clothes[key] = config.get_value("wardrobe", key, [])
	wardrobe = Closet.tidy(clothes)
	if config.has_section("records"):
		for key in config.get_section_keys("records"):
			var best: Variant = config.get_value("records", key, 0.0)
			if (best is float or best is int) and best > 0.0:
				records[key] = float(best)
	_tidy_lineup()
	values.fps = clampi(values.fps, 0, FPS.size() - 1)
	values.quality = clampi(values.quality, 0, 2)
	for key in ["shake", "rumble", "subtitles"]:
		values[key] = clampi(values[key], 0, 2)
	for key in ["master", "music", "effects", "voices", "announcer", "ambience"]:
		values[key] = clampi(values[key], 0, 10)


## An old or damaged file must not choose an animal, a level or a number of bots that does not exist.
static func _tidy_lineup() -> void:
	var animals: Array = lineup.animals.filter(func(animal: Variant) -> bool: return animal is int and animal >= 0 and animal < Roster.ANIMALS.size())
	for animal in Roster.ANIMALS.size():
		if animals.size() < 2 and not animals.has(animal):
			animals.append(animal)
	if animals[0] == animals[1]:
		animals[1] = (animals[0] + 1) % Roster.ANIMALS.size()
	lineup.animals = animals.slice(0, 2)
	lineup.bots = clampi(lineup.bots, 0, 7)
	lineup.level = clampi(lineup.level, 0, Look.LEVELS.size() - 1)
	lineup.wins = clampi(lineup.wins, 1, 5)
	lineup.camera = clampi(lineup.camera, 0, 1)


static func write() -> void:
	var config := ConfigFile.new()
	for key: String in values:
		config.set_value("settings", key, values[key])
	for key: String in lineup:
		config.set_value("lineup", key, lineup[key])
	for key: String in follow:
		config.set_value("follow", key, follow[key])
	for key: String in wardrobe:
		config.set_value("wardrobe", key, wardrobe[key])
	for key: String in records:
		config.set_value("records", key, records[key])
	keep(config, file)


## Settings and stickers keep their original file format. Set aside the
## last intact version only after reading back the complete replacement.
static func keep(config: ConfigFile, path: String) -> void:
	if OS.get_cmdline_user_args().has("bench"):
		return
	var current := ProjectSettings.globalize_path(path)
	var next := current + ".new"
	var good := _read_copy(ConfigFile.new(), path)
	if not good and _read_copy(ConfigFile.new(), path + ".new"):
		# This was the only complete save at startup. Secure it before
		# reusing the staging path, even if another write gets cut short.
		if DirAccess.rename_absolute(next, current) != OK:
			return
		good = true
	var text := BEGIN_SAVE + config.encode_to_text() + "\n" + END_SAVE
	var output := FileAccess.open(next, FileAccess.WRITE)
	if not output:
		return
	var written := output.store_string(text)
	output.close()
	if not written or FileAccess.get_file_as_string(next) != text:
		return
	if good and DirAccess.rename_absolute(current, current + ".prev") != OK:
		return
	DirAccess.rename_absolute(next, current)


static func fetch(config: ConfigFile, path: String) -> bool:
	for suffix: String in ["", ".new", ".prev"]:
		if _read_copy(config, path + suffix):
			return true
	config.clear()
	return false


static func _read_copy(config: ConfigFile, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var source := FileAccess.open(path, FileAccess.READ)
	if not source or source.get_length() == 0 or source.get_length() > 262144:
		return false
	var text := source.get_as_text()
	source.close()
	if text.begins_with(BEGIN_SAVE) and not text.ends_with(END_SAVE):
		return false
	# Older releases have no markers. Load those through the same parser.
	config.clear()
	return config.load(path) == OK and not config.get_sections().is_empty()


## The best time under this name, or 0.
static func record(key: String) -> float:
	return records.get(key, 0.0)


## Keeps a time if it beats the old one. Says whether it did.
static func set_record(key: String, seconds: float) -> bool:
	if records.has(key) and records[key] <= seconds:
		return false
	records[key] = seconds
	write()
	return true


static func put(key: String, value: Variant) -> void:
	values[key] = value
	write()
	for listener in _changed:
		if listener.is_valid():
			listener.call()


static func on_change(listener: Callable) -> void:
	_changed = _changed.filter(func(old: Callable) -> bool: return old.is_valid())
	_changed.append(listener)


## 0..1, with a gentle curve so each step of the slider sounds like one step.
static func volume(key: String) -> float:
	return pow(values[key] / 10.0, 1.6)


static func apply_picture(window: Window) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var full := window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN or window.mode == Window.MODE_FULLSCREEN
	if full != values.fullscreen:
		window.mode = Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = FPS[values.fps]
	apply_quality(window)


static func apply_quality(viewport: Viewport) -> void:
	var level := Steady.detail()
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	var high := (viewport as Window).size.y if viewport is Window else int(viewport.get_visible_rect().size.y)
	viewport.scaling_3d_scale = Steady.scale_for(high)
	var metal := RenderingServer.get_current_rendering_driver_name() == "metal"
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if viewport.scaling_3d_scale >= 0.999 else (Viewport.SCALING_3D_MODE_METALFX_SPATIAL if metal else Viewport.SCALING_3D_MODE_FSR)
	viewport.fsr_sharpness = 0.6
	viewport.positional_shadow_atlas_size = [2048, 4096, 4096][level]
	ShadowDetail.sun(level, [2048, 4096, 4096][level])
	ShadowDetail.local_lights(level)
	AnimalSkin.quality = level as AnimalSkin.Quality
	# Arenas and anything else with its own savings to make join this group.
	viewport.get_tree().call_group(&"quality", &"set_quality", level)
