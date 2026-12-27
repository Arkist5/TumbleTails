extends SceneTree
## Numbers for judging the fight camera in one arena: how big the people are, how often they are in
## the picture, how often scenery hides them, and how calm the camera is. Not a pass/fail test.
## godot --headless --fixed-fps 60 --path godot -s tests/camera_judge.gd -- level=wind [rounds=2] [length=13]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {level = "ruins", rounds = "2", length = "13"}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "judge")
	await kit.open_game()
	load("res://front/app/settings.gd").lineup.camera = 1
	root.size = Vector2i(1920, 1080)
	var main: Node = kit.main
	var place: int = load("res://front/match/match_setup.gd").level_named(StringName(args.level))
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, arena = place, level = 1}, true)
	var tall: Array[float] = []
	var speeds: Array[float] = []
	var jerks: Array[float] = []
	var hidden := 0
	var outside := 0
	var alive := 0
	var bots_in := 0
	var bots := 0
	var swings := 0
	var settles: Array[float] = []
	for round_number in args.rounds.to_int():
		var was := Vector3.INF
		var speed := Vector3.INF
		var way := 0.0
		for tick in args.length.to_int() * 60:
			await process_frame
			var game: Node = main.game
			if game.phase != 3 or game.people_left() == 0:
				break
			var view: Camera3D = main.view
			if was != Vector3.INF:
				var now: Vector3 = (view._at - was) * 60.0
				speeds.append(now.length())
				if speed != Vector3.INF:
					jerks.append((now - speed).length() * 60.0)
				# In and out again: the breathing that tires the eyes.
				var out: float = now.dot(view.global_basis.z)
				if absf(out) > 0.7:
					if way * out < 0.0:
						swings += 1
					way = signf(out)
				speed = now
			was = view._at
			var space := (game as Node3D).get_world_3d().direct_space_state
			for fighter: Node3D in game.living():
				var at: Vector3 = fighter.center()
				if at.y < game.arena.focus().position.y - 0.5:
					continue
				var on := Rect2(20, 40, 1880, 1020).has_point(view.unproject_position(at))
				if fighter.is_bot:
					bots += 1
					bots_in += 1 if on else 0
					continue
				alive += 1
				outside += 0 if on else 1
				tall.append(absf(view.unproject_position(at + Vector3.DOWN * 0.8).y - view.unproject_position(at + Vector3.UP * 0.8).y))
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(view.global_position, at + Vector3.UP * 0.4, 1)).is_empty():
					hidden += 1
		main.game.restart()
		await kit.until(func() -> bool: return main.game.phase == 3)
	for list in [tall, speeds, jerks]:
		list.sort()
	var time := speeds.size() / 60.0
	print("%-8s person %3d px middle, %3d small  out %.1f%%  hidden %.1f%%  bots seen %2d%%  camera %.1f m/s, 95%% %.1f, jerk95 %3d  in-out turns %.1f a minute  (%d s)" % [
		args.level, tall[tall.size() / 2], tall[tall.size() / 10], 100.0 * outside / alive, 100.0 * hidden / alive, 100 * bots_in / maxi(bots, 1),
		speeds[speeds.size() / 2], speeds[int(speeds.size() * 0.95)], jerks[int(jerks.size() * 0.95)], swings * 60.0 / time, time])
	quit()
