extends SceneTree
## Films moments of a round that come late or seldom, with a bot in every seat.
## godot --path godot --resolution 1920x1080 -s art/gravity/film_star.gd -- [at=24,52,76] [secs=5] [every=0.5] [zoom=]

var _shots := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {at = "24,52,76", secs = "5", every = "0.5"}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/gravity_late"))
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "film_star")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var at: int = load("res://front/match/match_setup.gd").level_named(&"gravity")
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = at}, true)
	var game: Node = kit.main.game
	for seat in 2:
		kit.main.players.sit(seat, null)
		game.drive_seat(seat, 2)
	for moment: String in args.at.split(","):
		# Everybody back in, so there is always a fight to film.
		for fighter: Node in game.fighters:
			fighter.safe = 6.0
		game.arena.map.clock = maxf(game.arena.map.clock, moment.to_float())
		var left: float = args.secs.to_float()
		while left > 0.0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("res://shots/gravity_late/%03d_%s.jpg" % [_shots, moment], 0.9)
			_shots += 1
			await kit.seconds(args.every.to_float())
			left -= args.every.to_float()
	print("shots ", _shots)
	quit()
