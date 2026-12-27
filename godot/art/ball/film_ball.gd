extends SceneTree
## Films a game of Paw Ball from the match camera, or stills of the park from a camera of your own.
## godot --path godot --resolution 1920x1080 -s art/ball/film_ball.gd -- after=4 shots=12 every=0.5 [seed=1] [bots=6] [people=2] [goal=1: wait for a goal]
## [kick=1: a shot 0.12 s after every good kick near the front] [still=1 cam=0,6,19 look=0,1.5,-3 fov=38] [score=1,1 clock=0.5]
## [gallery=1: use --fixed-fps 60 to film both teams scoring, the crest and the airship]

var _args := {after = "3", shots = "8", every = "0.5", seed = "1", bots = "6", people = "2", goal = "0", still = "0", cam = "", look = "0,1,-2", fov = "38", out = "shots/ball", score = "", clock = "", teams = "1", gates = "0", cost = "0", kick = "0", tour = "0"}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_film.call_deferred()


## Several places are parted by ";": one for each shot.
func _vec(key: String, index := 0) -> Vector3:
	var all: PackedStringArray = _args[key].split(";")
	var p := all[index % all.size()].split(",")
	return Vector3(p[0].to_float(), p[1].to_float(), p[2].to_float())


func _film() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "film_ball")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	seed(_args.seed.to_int())
	var gallery: bool = _args.get("gallery") == "1"
	if gallery:
		load("res://front/app/settings.gd").lineup.camera = 1
	await kit.fight(range(_args.people.to_int()), range(2, 2 + _args.bots.to_int()), {mode = &"ball", wins = 3, teams = _args.teams == "1", level = 2}, true)
	var game: Node = kit.main.game
	var mode: Node = game.mode
	if gallery:
		await _gallery(kit, mode)
		await kit.finish()
		return
	if _args.score:
		mode.score.assign([_args.score.get_slice(",", 0).to_int(), _args.score.get_slice(",", 1).to_int()])
	if _args.clock:
		game.clock = _args.clock.to_float()
	if _args.gates == "1":
		mode._gates_at = 0.5
	var out := "res://" + String(_args.out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	var camera := Camera3D.new()
	if _args.cam:
		camera.fov = _args.fov.to_float()
		root.add_child(camera)
		camera.look_at_from_position(_vec("cam"), _vec("look"))
		camera.make_current()
	if _args.still == "1":
		kit.main.hud.hide()
		kit.main._markers.hide()
	await create_timer(_args.after.to_float()).timeout
	if _args.goal == "1":
		while mode.stage != 2:
			await process_frame
	if _args.tour == "1":
		await _tour(kit, mode, out)
		quit()
		return
	for index in _args.shots.to_int():
		if _args.kick == "1":
			while true:
				await mode.ball.kicked
				if mode.ball.global_position.z > 0.8 and mode.ball.linear_velocity.x > 6.0 and mode.ball.linear_velocity.length() > 11.0 and absf(mode.ball.global_position.x + 2.0) < 5.0:
					break
			await create_timer(0.1).timeout
		if _args.cam:
			camera.look_at_from_position(_vec("cam", index), _vec("look", index))
			camera.reset_physics_interpolation()
			await process_frame
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [out, index], 0.93)
		await create_timer(_args.every.to_float(), true, false, true).timeout
	var eye := root.get_camera_3d()
	print("camera %s, fps %d, draws %d, score %s" % [eye.global_position.snapped(Vector3.ONE * 0.1), Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), mode.score])
	if _args.cost == "1":
		await _measure(game)
	quit()


func _measure(game: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("whole picture %.2f ms" % await _time())
	for fighter: Node in game.fighters:
		fighter.visible = false
		fighter.skin.visible = false
	print("park alone %.2f ms" % await _time())
	for part in game.arena.look.get_children():
		if part is VisualInstance3D and part.visible:
			part.visible = false
			print("  without %s %.2f ms" % [part.name, await _time()])
			part.visible = true


func _time() -> float:
	var list := PackedFloat32Array()
	for i in 40:
		await process_frame
		if i > 6:
			list.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	list.sort()
	return list[list.size() / 3]


func _shot(out: String, index: int, wait: float) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [out, index], 0.93)


func _tour(kit: RefCounted, mode: Node, out: String) -> void:
	await kit.until(func() -> bool: return mode.stage == 1, 8.0)
	mode.ball.place(Vector3(3, 2, -1), Vector3(-1, 14.5, 0))
	await _shot(out, 0, 0.75)
	mode.ball.place(Vector3(9.6, 1, 0), Vector3(14, 1, 0))
	mode.ball.note(mode.game.fighters[-1])
	await _shot(out, 1, 0.9)
	mode.score.assign([2, 1])
	await kit.until(func() -> bool: return mode.stage == 1, 8.0)
	mode.ball.place(Vector3(9.6, 1, 0), Vector3(14, 1, 0))
	mode.ball.note(mode.game.fighters[0])
	await _shot(out, 2, 2.6)
	await kit.until(func() -> bool: return kit.page() == "results", 12.0)
	await _shot(out, 3, 2.0)


## Send the real ball across each line. Leave the control of the display to the match.
func _gallery(kit: RefCounted, mode: Node) -> void:
	var folder := String(_args.out)
	if not folder.is_absolute_path():
		folder = "res://" + folder
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		kit.check(false, "Cannot create " + folder)
		return
	var eye := Camera3D.new()
	root.add_child(eye)
	var look: Node = mode.park.look
	kit.check(look._airship != null, "The airship is in the park")
	for team in 2:
		if not await kit.until(func() -> bool: return mode.stage == 1, 8.0):
			kit.check(false, "Kickoff for goal %d" % team)
			break
		var colour := "blue" if team == 0 else "red"
		var way := 1.0 if team == 0 else -1.0
		var before: int = mode.score[team]
		mode.ball.place(Vector3(11.13 * way, 1.05, 0), Vector3(13 * way, 0.5, 0))
		mode.ball.note(mode.side_members(team)[0])
		if not await kit.until(func() -> bool: return mode.stage == 2 and mode.goal_age >= 0.65, 3.0):
			kit.check(false, "The %s shot went in" % colour)
			break
		kit.check(mode.goal_team == team and mode.score[team] == before + 1, colour + " scored")
		kit.check(look._salute > 0.0 and look._salute < 2.4, "The gallery is celebrating")
		kit.main.view.make_current()
		kit.main.hud.show()
		kit.main._markers.show()
		await _still(kit, folder, colour + "_match")
		kit.main.hud.hide()
		kit.main._markers.hide()
		eye.make_current()
		eye.fov = 29
		eye.look_at_from_position(Vector3(0, 4.8, -1), Vector3(0, 4.25, 23))
		await _still(kit, folder, colour + "_airship")
		eye.look_at_from_position(Vector3(0, 4.5, 6), Vector3(0, 4.4, -15))
		await _still(kit, folder, colour + "_crest")
	eye.queue_free()


func _still(kit: RefCounted, folder: String, label: String) -> void:
	await kit.frames(3)
	await RenderingServer.frame_post_draw
	var photo := root.get_texture().get_image()
	kit.check(photo.save_jpg(folder.path_join(label + ".jpg"), 0.95) == OK, label)
