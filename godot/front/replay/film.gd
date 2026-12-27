extends SceneTree
## Films the show around the fight on the GPU, as contact sheets in shots/show_<reel>_<level>.jpg.
## godot --path godot --resolution 1920x1080 --fixed-fps 60 -s front/replay/film.gd -- <reel> [level=wind] [seed=8] [every=9]
## Reels: replay (a real finish between bots), entrance, fight.

const COLUMNS := 4
const CELL := Vector2i(640, 360)

var kit: RefCounted
var main: Node
var args := {level = "ruins", seed = "8", every = "9", limit = "120", big = "", bots = "6", count = "16", after = "3"}
var cells: Array[Image] = []
var marks: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var all := OS.get_cmdline_user_args()
	var reel: String = all[0] if all else "replay"
	for arg in all.slice(1):
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	kit = load("res://tests/front_kit.gd").new(self, "show")
	await kit.open_game()
	main = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	AudioServer.set_bus_mute(0, true)
	seed(args.seed.to_int())
	await call(&"_" + reel)
	_sheet("res://shots/show_%s_%s.jpg" % [reel, args.get("mode", "") + args.level])
	quit()


func _snap(mark := "") -> void:
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if args.big != "":
		picture.save_jpg("res://shots/show_big_%s_%03d.jpg" % [args.level, cells.size()], 0.9)
	picture.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	picture.convert(Image.FORMAT_RGB8)
	cells.append(picture)
	marks.append(mark)


func _sheet(path: String) -> void:
	if cells.is_empty():
		print("nothing filmed")
		return
	var rows := ceili(cells.size() / float(COLUMNS))
	var sheet := Image.create(COLUMNS * CELL.x, rows * CELL.y, false, Image.FORMAT_RGB8)
	for index in cells.size():
		sheet.blit_rect(cells[index], Rect2i(Vector2i.ZERO, CELL), Vector2i(index % COLUMNS, index / COLUMNS) * CELL)
	sheet.save_jpg(path, 0.88)
	print(path, "  ", marks)


func _start(wins: int) -> void:
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people.assign([0, 1])
	setup.bots.assign([2, 3, 4, 5, 6, 7].slice(0, args.bots.to_int()))
	setup.wins = wins
	setup.mode = StringName(args.get("mode", "stand"))
	setup.level = 2
	setup.arena = setup.level_named(StringName(args.level))
	for seat in 2:
		main.players.sit(seat, main.players.call(&"_pad", seat))
	main.start_match(setup)
	await kit.until(func() -> bool: return main.game != null and main.game.is_inside_tree())


func _puppets() -> void:
	for seat in 2:
		main.game.drive_seat(seat, 2)


## The frames after blows, cut out of the full-size picture round the spot. least= and most= say how hard.
func _impact() -> void:
	await _start(3)
	await kit.until(func() -> bool: return main.game.phase == 3)
	_puppets()
	var struck := []
	root.get_node("Bus").hit.connect(func(target: Node3D, _by: Node, move: StringName, power: float, point: Vector3, _way: Vector3) -> void:
		if struck.is_empty() and power >= args.get("least", "9").to_float() and power <= args.get("most", "99").to_float():
			struck.append_array([point, move, power, target]))
	for blow in 4:
		struck.clear()
		if not await kit.until(func() -> bool: return not struck.is_empty(), 25.0):
			return
		var at: Vector2 = main.view.unproject_position(struck[0]) - Vector2(CELL) * 0.5
		at = at.clamp(Vector2.ZERO, Vector2(1280, 720))
		for index in 8:
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image().get_region(Rect2i(Vector2i(at), CELL))
			picture.convert(Image.FORMAT_RGB8)
			cells.append(picture)
			marks.append("%s %.1f" % [struck[1], struck[2]] if index == 0 else "")
			await kit.frames([1, 1, 2, 2, 3, 5, 8, 12][index])
		await kit.seconds(1.0)


## The moment animals go out, and the moment a match is won.
func _outs() -> void:
	await _start(1)
	await kit.until(func() -> bool: return main.game.phase == 3)
	_puppets()
	var gone := []
	root.get_node("Bus").fell_out.connect(func(target: Node3D, _by: Node) -> void: gone.append("P%d" % (target.seat + 1)))
	for out in 4:
		if out == 3:
			if not await kit.until(func() -> bool:
				main.game._alone = 0.0
				return main.game.phase == 4, 90.0):
				return
			gone = ["won"]
		else:
			gone.clear()
			if not await kit.until(func() -> bool:
				main.game._alone = 0.0
				return not gone.is_empty(), 60.0):
				return
		for index in 8:
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			picture.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			picture.convert(Image.FORMAT_RGB8)
			cells.append(picture)
			marks.append(gone[0] if index == 0 else "")
			await kit.frames(5 if out < 3 else 9)


## Plays until a round is shown again, and films that.
func _replay() -> void:
	await _start(1)
	await kit.until(func() -> bool: return main.game.phase == 3)
	_puppets()
	var show: Node = main._replay_show
	if not await kit.until(func() -> bool:
		# Nobody is really playing, so let the bots finish it.
		main.game._alone = 0.0
		if args.has("toy") and main.game.phase == 3:
			_hand_out(StringName(args.toy))
		return show.state == 2, args.limit.to_float()):
		print("no replay; phase ", main.game.phase, " moment ", show.moment)
		return
	var moment: RefCounted = show.moment
	print("move ", moment.move, " power ", snappedf(moment.power, 0.1), " points ", snappedf(moment.points, 0.01), " flight ", snappedf(moment.out_at - moment.at, 0.01), " s  shot ", snappedf(show.shot.score, 0.01), " clear ", show.shot.clear, " tape us ", snappedf(show.tape.cost, 1.0), " parts ", show.tape.tracks.size())
	print("starts at ", show._at - moment.at, " ends at ", show._end - moment.at, " age ", show._age, " begin ", show._begin - moment.at, " at ", moment.at, " now ", show.tape.now, " count ", show.tape._count, " first ", show.tape._first, " t ", show.tape.starts_at())
	var frame := 0
	while show.state == 2 and frame < 300:
		if frame % args.every.to_int() == 0:
			await _snap("%.2f" % (show._at - moment.at))
		await process_frame
		frame += 1
	print("frames ", frame, " state ", show.state, " age ", show._age, " engine frame ", Engine.get_process_frames())


## toy=mallet: everybody always has one.
func _hand_out(kind: StringName) -> void:
	for fighter in main.game.living():
		if fighter.hand.toy == null and fighter.in_control():
			var toy: Node3D = load("res://toys/toy.gd").make(kind)
			toy.position = fighter.center()
			main.game.add_child(toy)
			fighter.hand.take(toy)


func _entrance() -> void:
	await _start(3)
	var frame := 0
	while main.game.phase != 3 and frame < 400:
		if frame % args.every.to_int() == 0:
			await _snap()
		await process_frame
		frame += 1
	print("first round starts after ", frame / 60.0, " s")
	for more in 2:
		await kit.frames(args.every.to_int())
		await _snap()


func _fight() -> void:
	await _start(3)
	await kit.until(func() -> bool: return main.game.phase == 3)
	_puppets()
	await kit.seconds(args.after.to_float())
	for index in args.count.to_int():
		await _snap("%d" % main.game.phase)
		await kit.frames(args.every.to_int())


## The goal that wins a game of Paw Ball, shown again.
func _goal() -> void:
	args.mode = "ball"
	await _start(1)
	await kit.until(func() -> bool: return main.game.phase == 3)
	_puppets()
	var show: Node = main._replay_show
	if not await kit.until(func() -> bool: return show.state == 2, args.limit.to_float()):
		print("no replay; phase ", main.game.phase, " score ", main.game.mode.score, " events ", show.tape.events.slice(-6))
		return
	print("move ", show.moment.move, " by ", show.moment.by, " flight ", snappedf(show.moment.out_at - show.moment.at, 0.01), " shot ", snappedf(show.shot.score, 0.01), " tape us ", snappedf(show.tape.cost, 1.0), " parts ", show.tape.tracks.size())
	var frame := 0
	while show.state == 2 and frame < 300:
		if frame % args.every.to_int() == 0:
			await _snap("%.2f" % (show._at - show.moment.at))
		await process_frame
		frame += 1
	print("frames ", frame, " age ", show._age)
