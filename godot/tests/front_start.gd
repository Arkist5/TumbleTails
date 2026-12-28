extends SceneTree
## Start the actual entry scene. With a GPU, also capture startup and the
## hand-off at the window's real aspect ratio, using -- out=FOLDER.

var folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out=") and DisplayServer.get_name() != "headless":
			folder = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(folder)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "start")
	var preferences: GDScript = load("res://front/app/settings.gd")
	preferences.file = "user://front_test_start.cfg"
	var config := ConfigFile.new()
	config.set_value("settings", "fullscreen", false)
	config.set_value("settings", "vsync", false)
	config.save(preferences.file)
	var home: String = ProjectSettings.get_setting("application/run/main_scene")
	var first := (load(home) as PackedScene).instantiate()
	root.add_child(first)
	current_scene = first
	var opening: WeakRef = weakref(first)
	if folder:
		await _snap("01_felt")
	var ready: bool = await kit.until(func() -> bool: return current_scene and current_scene.name == "Main", 5.)
	if not ready:
		printerr("The opening never reached the menu")
		quit(1)
		return
	kit.main = current_scene
	kit.main.pause_when_away = false
	kit.check(kit.page() == "home", "Boot goes straight to Home")
	if DisplayServer.get_name() != "headless":
		# These presses can be queued by the OS during the first shader
		# compile. The cover is still opaque and the player sees no menu.
		kit.pad_state(JOY_BUTTON_DPAD_RIGHT, true)
		kit.pad_state(JOY_BUTTON_DPAD_RIGHT, false)
		kit.key_state(KEY_SPACE, true)
		kit.key_state(KEY_SPACE, false)
		Input.flush_buffered_events()
		kit.check(kit.page() == "home" and kit.main.page.at == 0 and not kit.main.wipe.busy,
			"buttons held over from the loading screen cannot choose a game")
	await kit.frames(10)
	await _snap("02_handoff")
	await kit.frames(72)
	kit.check(opening.get_ref() == null, "Opening art retired")
	await _snap("03_home")
	if kit.page() != "home" or kit.main.page.at != 0:
		kit.check(false, "the visible home page still starts at Play")
		current_scene = null
		await kit.finish()
		return
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() != "home" and not kit.main.wipe.busy)
	kit.check(kit.page() == "lineup", "Controller can join Adventure from a clean start")
	await kit.frames(48)
	await _snap("04_lineup")
	current_scene = null
	await kit.finish()


func _snap(label: String) -> void:
	if not folder:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_jpg(folder.path_join(label+".jpg"), .96)
	print(label, " at ", image.get_size(), " after ", Time.get_ticks_msec())
