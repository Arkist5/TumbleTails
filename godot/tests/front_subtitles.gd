extends SceneTree
## From an old profile to a silent TV. The recorded take, font sizes,
## device hints, and the long overtime rule on the actual split screen.

var kit: RefCounted
var main: Node
var output := ""
var width := 1920
var height := 1080


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			output = arg.trim_prefix("out=")
		if arg.begins_with("width="):
			width = int(arg.trim_prefix("width="))
		if arg.begins_with("height="):
			height = int(arg.trim_prefix("height="))
	_run.call_deferred()


func _window() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(width, height)
	await kit.frames(6)


func _run() -> void:
	if output:
		DirAccess.make_dir_recursive_absolute(output)
	kit = load("res://tests/front_kit.gd").new(self, "subtitles_%d" % OS.get_process_id())
	await kit.open_game()
	await _window()
	main = kit.main
	var choices: GDScript = load("res://front/app/settings.gd")
	var bank: GDScript = load("res://front/sound/bank.gd")
	var strip: Control = main.subtitles
	var voice: Node = main.sound.announcer
	var lines := 0
	var missing := []
	for id: String in bank.info:
		if not id.begins_with("say_"):
			continue
		lines += 1
		if not strip.lines.get(id.trim_prefix("say_"), ""):
			missing.append(id)
	kit.check(not missing and lines >= 210, "%d calls have words, missing %s" % [lines, missing])
	var cards: Array = load("res://front/match/match_setup.gd").LEVELS.duplicate()
	for mode: Dictionary in load("res://modes/modes.gd").ALL:
		cards.append_array(mode.arenas)
	cards.append_array(load("res://adventure/trail.gd").STOPS)
	for card: Dictionary in cards:
		var called: String = voice.venue(card.title)
		kit.check(strip.lines.has(called) and bank.has("say_" + called), "can introduce " + card.title)
	kit.check(not strip.visible and choices.values.tips, "saved games keep the existing picture")
	await kit.frames(55)
	main.go(&"settings")
	await kit.frames(31)
	await _shot("01_settings")
	for n in 4:
		await kit.pad(JOY_BUTTON_DPAD_DOWN)
	for n in choices.values.announcer:
		await kit.pad(JOY_BUTTON_DPAD_LEFT)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(main.sound.ambience.track == "amb_rigging", "a room can be heard on the environment slider")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.frames(12)
	var first := strip.box.size.y as float
	kit.check(strip.visible and strip.words == strip.lines.trip_pair and choices.values.announcer == 0, "subtitles preview at zero speech volume")
	await _shot("02_normal")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.frames(10)
	kit.check(choices.values.subtitles == 2 and strip.box.size.y > first, "larger type")
	await _shot("03_large")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	kit.check(not choices.values.tips and main.page.current().title == "Move tips", "the shoulder switches to the same row")
	await kit.key(KEY_X)
	kit.check(main.page.current().title == "Subtitles", "keyboard can also change columns")
	await kit.frames(12)
	await _shot("04_keys")
	await kit.key(KEY_ESCAPE)
	kit.check(kit.page() == "home" and not main.sound.ambience.track, "back stops the preview")
	await kit.close_game()
	await kit.resume_game()
	await _window()
	main = kit.main
	strip = main.subtitles
	voice = main.sound.announcer
	kit.check(choices.values.subtitles == 2 and choices.values.announcer == 0 and not choices.values.tips,
			"all three choices survive a restart")
	await kit.frames(55)
	voice.hush()
	voice.say("title_christmas", 3)
	await kit.frames(13)
	await _shot("05_holiday")
	kit.check(strip.words.ends_with("Christmas!"), "holiday greeting fits between hints")
	await kit.frames(182)
	kit.check(strip.words.ends_with("Tumble Tails!"), "second phrase follows the breath")
	await _shot("05_welcome")
	voice.hush()
	kit.check(not strip.visible and not strip.words, "a cancelled line cannot hang around")
	voice.say("trip_heart",2)
	voice.say("trip_one",1,.01)
	await kit.frames(8)
	kit.check(strip.words == strip.lines.trip_heart, "a discarded call cannot replace a spoken one")
	voice.hush()
	voice.say("trip_heart",2)
	kit.check(strip.words == strip.lines.trip_heart2, "follows the second take")
	await kit.seconds(3.0)
	kit.check(not strip.visible, "words clear when the speaker has finished")
	await kit.fight([0,1],[3,4], {mode=&"castle", wins=1,level=1})
	await kit.frames(19)
	kit.check(not main.hud.coach.hint[0] and not main.hud.coach.hint[1],"move lessons can be switched off")
	kit.check(not strip.visible, "the starting gun is labelled only once")
	await _shot("06_go")
	await kit.seconds(3.0)
	voice.hush()
	voice.say("castle_race",4)
	await kit.frames(16)
	await _shot("07_rule")
	var box: Rect2 = strip.box
	kit.check(strip.words.contains("twelve") and Rect2(Vector2.ZERO,strip.size).grow(-20).encloses(box),
			"the complete overtime rule fits on the TV")
	main.hud._alert(&"king","Royal robbery!")
	await kit.frames(16)
	kit.check(strip.box.end.y < box.position.y,"a warning keeps its own line")
	await _shot("08_siege")
	await kit.finish()


func _shot(name: String) -> void:
	if not output:
		return
	await RenderingServer.frame_post_draw
	var path := output.path_join("%s_%d.jpg" % [name,width])
	kit.check(root.get_texture().get_image().save_jpg(path, .95) == OK, "saved " + path.get_file())
