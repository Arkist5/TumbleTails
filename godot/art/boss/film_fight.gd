extends SceneTree
## Films Boss Bash for judging: pictures into shots/boss_<name>/.
## godot --path godot --resolution 1920x1080 -s art/boss/film_fight.gd -- name=slam act=slam phase=1 from=0 long=6 every=0.2 people=2 bots=2 level=1
## act: enter, slam, sweep, charge, mice, lunge, dizzy, shift, slump, defeat, gloat, loss, or empty for the fight as it comes. shrink=0.5 for small ones.

var kit: RefCounted
var opts := {name = "fight", act = "", phase = "1", from = "0", long = "6", every = "0.2", people = "2", bots = "2", level = "1", shrink = "0.5", hud = "1"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		opts[pair[0]] = pair[1]
	var out := "res://shots/boss_%s" % opts.name
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for old in DirAccess.get_files_at(out):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(out + "/" + old))
	kit = load("res://tests/front_kit.gd").new(self, "boss_film_" + opts.name)
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people.assign([0, 1].slice(0, int(opts.people)))
	setup.bots.assign([3, 4, 5, 9].slice(0, int(opts.bots)))
	setup.mode = &"boss"
	setup.wins = 1
	setup.level = int(opts.level)
	kit.main.start_match(setup)
	await kit.until(func() -> bool: return kit.main.game != null and kit.main.game.phase == 1)
	if opts.act != "enter":
		await kit.until(func() -> bool: return kit.main.game.phase == 3)
	var game: Node = kit.main.game
	var boss: Node = game.mode.boss
	if opts.hud == "0":
		kit.main.hud.modulate.a = 0.0
	for seat in int(opts.people):
		kit.main.players.sit(seat, null)
		game.drive_seat(seat, 1)
	if opts.act != "enter":
		boss.phase = int(opts.phase)
		if boss.phase > 1:
			boss.rig.lose_piece("hat")
		if boss.phase > 2:
			boss.rig.lose_piece("tusk_R")
			boss.rig.long_neck = 1.0
		boss.look.temper = 0.45 * (boss.phase - 1)
		await kit.seconds(1.5)
		if opts.act == "loss":
			game.mode.hearts = 1
			game.mode._lose_heart(game.fighters[0])
		elif opts.act:
			boss.begin(_make(opts.act, game))
	await kit.seconds(float(opts.from))
	var took := 0
	var left := float(opts.long)
	while left > 0.0 and is_instance_valid(game):
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.resize(int(1920 * float(opts.shrink)), int(1080 * float(opts.shrink)), Image.INTERPOLATE_BILINEAR)
		picture.save_jpg("%s/%03d.jpg" % [out, took], 0.9)
		took += 1
		await kit.seconds(float(opts.every))
		left -= float(opts.every)
	print("pictures ", took, "  draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()


func _make(which: String, game: Node) -> RefCounted:
	if which in ["slam", "sweep", "charge", "mice", "lunge"]:
		return game.mode.boss.make(StringName(which))
	var act: RefCounted = load("res://modes/boss/acts/boss_%s.gd" % which).new()
	if which == "defeat":
		act.by = game.fighters[0]
	return act
