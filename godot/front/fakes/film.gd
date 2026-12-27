extends SceneTree
## Films the game being played by a script of button presses, on the GPU.
## godot --path godot --resolution 1920x1080 -s front/fakes/film.gd -- <reel> [every=0.25]
## Add level=wind for another level, mode=crown for another mode, dressed for clothes on everybody.
## Reels: menus, closet, stickers, party, fight, finish, replay, podium, pause. Pictures land in shots/front_<reel>/.

var kit: RefCounted
var main: Node
var _shots := 0
var _out := ""
var _level := &"ruins"
var _mode := &"stand"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var reel: String = args[0] if args else "menus"
	for arg in args:
		if arg.begins_with("level="):
			_level = StringName(arg.trim_prefix("level="))
		if arg.begins_with("mode="):
			_mode = StringName(arg.trim_prefix("mode="))
	_out = "res://shots/%s_%s" % [_mode if _mode != &"stand" else "front" if _level == &"ruins" else _level, reel]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	# Without this the editor imports every picture as a texture.
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	kit = load("res://tests/front_kit.gd").new(self, "film")
	await kit.open_game()
	main = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	await call(&"_" + reel)
	print("shots ", _shots, " fps ", Performance.get_monitor(Performance.TIME_FPS), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()


func _snap(name := "") -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%03d%s.jpg" % [_out, _shots, "_" + name if name else ""], 0.88)
	_shots += 1


func _reel(length: float, every: float, name := "") -> void:
	var left := length
	while left > 0.0:
		await _snap(name)
		await kit.seconds(every)
		left -= every


func _menus() -> void:
	await kit.seconds(1.3)
	await _snap("home")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(0.6)
	await _snap("settings")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(0.6)
	await _snap("guide")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(0.4)
	await _snap("fly")
	await kit.seconds(0.8)
	await _snap("lineup")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.seconds(0.5)
	await _snap("lineup2")
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.seconds(0.7)
	await _snap("ready")
	await _place()


## Two people in their closets at once, and the present after a match.
func _closet() -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.wardrobe.won.append_array([&"crown", &"viking", &"bubble", &"frog", &"jetpack", &"key", &"disguise"])
	settings.wardrobe.fresh.append(&"frog")
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT, 1)
	await kit.seconds(0.4)
	await _snap("plates")
	await kit.pad(JOY_BUTTON_Y)
	await kit.pad(JOY_BUTTON_DPAD_LEFT)
	await kit.pad(JOY_BUTTON_Y, 1)
	await kit.seconds(0.6)
	await _snap("both")
	for turn in 3:
		for step in 2:
			await kit.pad(JOY_BUTTON_DPAD_RIGHT)
			await kit.pad(JOY_BUTTON_DPAD_LEFT, 1)
			await kit.seconds(0.7)
			await _snap("row%d" % turn)
		await kit.pad(JOY_BUTTON_DPAD_DOWN)
		await kit.pad(JOY_BUTTON_DPAD_DOWN, 1)
	await kit.pad(JOY_BUTTON_X)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.seconds(0.6)
	await _snap("one")
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A, 1)
	await kit.seconds(0.7)
	await _snap("ready")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_B)
	await kit.seconds(1.0)
	await _snap("home")


## The sticker book: a pop-up in a fight, then the book with some stickers in it.
func _stickers() -> void:
	await _start(2, 4)
	await kit.until(func() -> bool: return main.game.phase == 3)
	await kit.seconds(1.0)
	main.book.give(&"delivery", 0)
	main.book.give(&"no_thanks", 1)
	for shot in 4:
		await kit.seconds(0.22)
		await _snap("popup")
	main.go(&"home")
	await kit.until(func() -> bool: return main.game == null and not main.wipe.busy, 6.0)
	for id: StringName in [&"top_dog", &"goodnight", &"two_for_one", &"at_ruins", &"at_wind", &"at_gravity", &"crowned", &"tick_tock"]:
		main.book.give(id)
	await kit.seconds(1.2)
	await _snap("home")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	for shot in 5:
		await kit.seconds(0.45)
		await _snap("book")
	await kit.seconds(2.5)
	await _snap("book")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.seconds(0.4)
	await _snap("book")
	for id: StringName in [&"pancake", &"bubble_wrap", &"pie_face", &"excuse_me", &"party_win", &"dream_team", &"big_heart", &"ding_dong", &"sandman", &"menagerie"]:
		main.book.give(id)
		main.page._spots[main.page._spots.map(func(spot: Node) -> StringName: return spot.entry.id).find(id)].got = true
	while main.page._open == 0:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	for shot in 3:
		await kit.seconds(0.05)
		await _snap("turn")
	await kit.seconds(0.6)
	for step in 5:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.seconds(0.4)
	await _snap("pages")


## A party mix: the picker, the board before, between and after the games.
func _party() -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.mode = "party"
	settings.lineup.bots = 4
	main.players.sit(0, main.players.call(&"_pad", 0))
	main.players.sit(1, main.players.call(&"_pad", 1))
	main.pages[&"place"].animals.assign([0, 1])
	main.go(&"place")
	await kit.seconds(1.5)
	await _snap("picker")
	main.pages[&"place"]._go.click()
	await kit.until(func() -> bool: return kit.page() == "party" and not main.wipe.busy, 9.0)
	await kit.seconds(1.2)
	await _snap("start")
	for index in 5:
		main.page._go.click()
		await kit.until(func() -> bool: return main.game != null and main.game.phase == 3 and not main.wipe.busy, 20.0)
		var game: Node = main.game
		var best: Node = game.fighters[[1, 3, 0, 1, 0][index]]
		for fighter: Node in game.fighters:
			game.wins[fighter.seat] = randi_range(0, 1)
		game.wins[best.seat] = 3
		game.winner = best
		game.finished.emit()
		await kit.until(func() -> bool: return kit.page() == "party" and not main.wipe.busy, 9.0)
		if index in [0, 3, 4]:
			for at in 5:
				await kit.seconds([0.7, 0.7, 0.7, 1.3, 0.8][at])
				await _snap("board%d" % (index + 1))


## Only the picker: every other card, and the options.
func _place() -> void:
	if kit.page() != "lineup":
		await kit.seconds(0.6)
		await kit.pad(JOY_BUTTON_A)
		await kit.seconds(1.0)
		await kit.pad(JOY_BUTTON_A)
		await kit.pad(JOY_BUTTON_A, 1)
		await kit.pad(JOY_BUTTON_A, 1)
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(1.0)
	await _snap("place")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	for turn in 4:
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
		await kit.pad(JOY_BUTTON_DPAD_RIGHT)
		await kit.seconds(0.9)
		await _snap("place")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.seconds(0.4)
	await _snap("place_mode")
	await kit.pad(JOY_BUTTON_X)
	await kit.seconds(0.6)
	await _snap("options")


func _start(people: int, bots: int, wins := 3) -> void:
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people.assign([0, 1].slice(0, people))
	setup.bots.assign([3, 4, 5, 9, 11, 7].slice(0, bots))
	setup.wins = wins
	setup.mode = _mode
	setup.arena = setup.level_named(_level)
	for seat in people:
		main.players.sit(seat, main.players.call(&"_pad", seat))
	if OS.get_cmdline_user_args().has("dressed"):
		var closet: GDScript = load("res://front/app/settings.gd")
		var wardrobe: GDScript = load("res://animals/wardrobe.gd")
		closet.wardrobe.worn = [{&"head": &"crown", &"back": &"cape"}, {&"head": &"pirate", &"back": &"butterfly"}]
		var dice := RandomNumberGenerator.new()
		dice.seed = 4
		for bot in bots:
			setup.bot_outfits.append(wardrobe.surprise(dice))
	main.start_match(setup)
	await kit.until(func() -> bool: return main.game != null and main.game.is_inside_tree())


func _fight() -> void:
	await _start(2, 6 if OS.get_cmdline_user_args().has("eight") else 4)
	await kit.seconds(0.9)
	await _snap("intro")
	await kit.until(func() -> bool: return main.game.phase == 2)
	await kit.seconds(0.7)
	await _snap("count")
	await kit.until(func() -> bool: return main.game.phase == 3)
	for seat in 2:
		_puppet(seat)
	await _reel(18.0, 0.5, "fight")


## Gives a person's fighter a bot brain so films have somebody to follow.
func _puppet(seat: int) -> void:
	main.players.sit(seat, null)
	main.game.drive_seat(seat, 2)


## Waits for a real finishing blow and films it closely.
func _finish() -> void:
	seed(8)
	await _start(2, 2, 1)
	await kit.until(func() -> bool: return main.game.phase == 3)
	for seat in 2:
		_puppet(seat)
	var spotted := [false]
	main.game.final_blow.spotted.connect(func(_loser: Node, _by: Node) -> void: spotted[0] = true)
	await kit.until(func() -> bool: return spotted[0] or main.game.phase > 3, 90.0)
	print("a real finishing blow: ", spotted[0])
	await _reel(2.6, 0.17, "finish")


## A real fight to the end by bots, and only its replay. seed=3 for another one.
func _replay() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seed="):
			seed(arg.trim_prefix("seed=").to_int())
	await _start(2, 4, 1)
	await kit.until(func() -> bool: return main.game.phase == 3)
	for seat in 2:
		_puppet(seat)
	await kit.until(func() -> bool: return main.game.phase > 3, 80.0)
	var show: Node = main._replay_show
	if await kit.until(func() -> bool: return show.state == 2, 4.0):
		print("replay of ", show.moment.move, " by ", show.moment.by, ", out after ", snappedf(show.moment.out_at - show.moment.at, 0.01), " s, score of the shot ", snappedf(show.shot.score, 0.01))
	while show.state == 2:
		await _snap("replay")
		await kit.seconds(0.2)


func _podium() -> void:
	await _start(2, 6 if OS.get_cmdline_user_args().has("eight") else 4, 1)
	await kit.until(func() -> bool: return main.game.phase == 3)
	await kit.seconds(0.6)
	main.game.mode.too_soon = 0.0
	for fighter in main.game.fighters.slice(1):
		fighter.fall_out()
		await kit.seconds(0.15)
	await _reel(2.4, 0.4, "win")
	await kit.until(func() -> bool: return kit.page() == "results")
	await _reel(4.8, 0.4, "podium")


func _pause() -> void:
	await _start(2, 4, 3)
	await kit.until(func() -> bool: return main.game.phase == 3)
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_START)
	await kit.seconds(0.6)
	await _snap("pause")
	await kit.pad(JOY_BUTTON_B)
	await kit.seconds(0.4)
	Input.joy_connection_changed.emit(1, false)
	await kit.seconds(0.6)
	await _snap("lost")
