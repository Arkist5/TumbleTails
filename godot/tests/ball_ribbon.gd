extends SceneTree
## Start a hard shot in an actual two-camera Paw Ball match. With out=FOLDER
## on a GPU, freeze the same shot and compare both panes with and without
## the ribbon. Turning the inactive camera used to make one trail disappear.

var kit: RefCounted
var main: Node
var ball: RigidBody3D
var pane: GDScript
var out := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out=") and DisplayServer.get_name() != "headless":
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "ball_ribbon")
	await kit.open_game()
	main = kit.main
	pane = load("res://front/camera/pane.gd")
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.camera = 0
	settings.values.auto = false
	settings.values.quality = 2
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	seed(317)
	if not await kit.fight([0, 1], [], {mode = &"ball", wins = 3}):
		kit.check(false, "reach Paw Ball")
		await kit.finish()
		return
	var mode: Node = main.game.mode
	ball = mode.ball
	kit.check(await kit.until(func() -> bool: return mode.stage == 1), "the ball is live")
	await kit.frames(45)
	kit.check(pane.now.size() == 2, "two follow cameras are live")
	if pane.now.size() != 2:
		await kit.finish()
		return
	var mesh: Mesh = ball.look._trail.mesh
	kit.check(mesh.get_surface_count() == 1 and not ball.look._lit, "one surface is ready before kickoff")
	ball.place(Vector3(-4, 3.1, 2), Vector3(20, 3.5, 0))
	ball.look.blaze(20.0, 0)
	for i in 22:
		await process_frame
		if out and i in [2, 8, 14, 21]:
			await _photo("live%02d" % i)
	kit.check(ball.look._lit and ball.look._points.size() >= 9, "a hard shot leaves a trail")
	if out:
		await _pair()
	ball.look.settle()
	kit.check(ball.look._points.is_empty() and not ball.look._lit, "a new serve clears the old trail")
	_long_shot()
	kit.check(ball.look._trail.mesh == mesh and mesh.get_surface_count() == 1, "reuse the surface after a replay")
	await kit.finish()


func _long_shot() -> void:
	# Sample a replay at a very high frame rate. Both ends of the
	# recorded path must survive the fixed vertex budget.
	var look: Node = ball.look
	look._clock = 2.
	for i in 121:
		look._points.append([Vector3(float(i) / 20., 1., 0.), 1.68 + float(i) / 375., 1.])
	look._draw_trail(Vector3(6., 1., 0.), 0.)
	var path: PackedVector4Array = look._path
	kit.check(look._lit and path.size() == look.TRAIL_SAMPLES and is_zero_approx(path[0].x)
		and is_equal_approx(path[-1].x, 6.) and path[0].w < path[-1].w,
		"the entire shot fits, with the hottest point at the ball")
	look._clock += 0.4
	look._draw_trail(Vector3(6., 1., 0.), 0.)
	kit.check(not look._lit, "a replay clears the ribbon even without another kick")


func _photo(label: String) -> Image:
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.save_jpg(out.path_join(label + ".jpg"), .968)
	return shot


func _pair() -> void:
	paused = true
	main.set_process(false)
	main.hud.hide()
	main._veil.hide()
	main.split.set_process(false)
	main.view.set_process(false)
	var centre := Vector3(0., 3.35, 2.)
	var eyes := [centre + Vector3(0, 8, 8), centre + Vector3(0, 8, -8)]
	for i in 2:
		var camera: Camera3D = pane.now[i].camera
		camera.set_perspective(48., .2, 400.)
		camera.look_at_from_position(eyes[i], centre)
	var shared := root.get_camera_3d()
	var widths: Array[Vector2i] = []
	for i in 2:
		shared.look_at_from_position(eyes[i], centre)
		ball.look._draw_trail(ball.global_position, 0.)
		ball.look._trail.show()
		await kit.frames(3)
		var on := await _photo("pair%d" % i)
		ball.look._trail.hide()
		await kit.frames(3)
		var off := await _photo("empty%d" % i)
		on.save_png(out.path_join("on%d.png" % i))
		off.save_png(out.path_join("off%d.png" % i))
		var width := Vector2i(_width(on, off, 0), _width(on, off, 1))
		kit.check(width.x >= 45 and width.y >= 45, "the ribbon reads on both sides, widths %s" % width)
		widths.append(width)
	kit.check((widths[1] - widths[0]).length() < 10., "only the two active cameras count")
	ball.look._trail.show()
	paused = false


func _width(on: Image, off: Image, side: int) -> int:
	var half := on.get_width() / 2
	var thick := 0
	for x in range(half / 8, half * 7 / 8, 4):
		var pixels := 0
		for y in range(on.get_height() * 3 / 8, on.get_height() * 5 / 8, 2):
			var d := on.get_pixel(x + side * half, y) - off.get_pixel(x + side * half, y)
			if maxf(absf(d.r), maxf(absf(d.g), absf(d.b))) > .09:
				pixels += 2
		thick = maxi(thick, pixels)
	return thick
