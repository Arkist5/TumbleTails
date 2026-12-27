extends SceneTree
## The real scene and its animated hardware under controlled camera angles.
## Use --fixed-fps 60 -s tests/film/railway.gd -- out=/absolute/path.

var view := Camera3D.new()
var dir := "res://shots/train"
var train: Node3D
var mode: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			dir = word.trim_prefix("out=")
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		quit(1)
		return
	seed(317)
	root.add_child(view)
	view.near = 0.12
	view.far = 400.0
	var stage: Node = load("res://front/match/match.gd").new()
	root.add_child(stage)
	var seats: Array[int] = [0,4]
	stage.begin(load("res://adventure/trail.gd").setup(1, true, seats))
	stage.set_physics_process(false)
	train = stage.arena
	mode = stage.mode
	call_group(&"quality", &"set_quality", 2)
	for frame in 18:
		await process_frame
	await _take("engine", Vector3(58.6, .85, 14.42), Vector3(44.3,.86,0), 48)
	await _take("wheel", Vector3(41.7, -3.72, 12.5), Vector3(43.5,-3.4,3.5), 42)
	await _take("coach", Vector3(1.3, .94, 18.12), Vector3(-4.14,-1.95,0), 49)
	await _take("deck", Vector3(-17.76, 7.18, 7.75),Vector3(-13.1,.52,0), 51)
	await _take("moon", Vector3(17.28, 1.17, 2.05), Vector3(10.1, 3, -16.0), 49)
	await _take("high", Vector3(1.28, 18.14, 49.34), Vector3(2,-3,0), 48)
	await _take("bridge", Vector3(-16.1, -10.29, 14.79), Vector3(0,-8.64,0), 60)
	await _take("freight", Vector3(31.1, 3.3, 4), Vector3(25.2,.82,0), 44)
	await _take("ticket", Vector3(-30.83,1.99,-2.0), Vector3(-27.08, 1.04, -2.52), 47)
	await _take("corridor", Vector3(-36.84, 4.34, -.07), Vector3(-22.29, .37, .2), 54)
	var sweep: RefCounted = mode.signals[0]
	sweep.announce()
	for i in 80:
		sweep.advance(1. / 120)
	await _take("semaphore", Vector3(-19.06, 7.04, -6.22), Vector3(-17.26, .63, .28), 53)
	for i in 96:
		sweep.advance(1. / 120)
	await _take("swing", Vector3(-20.87, 2.66, -3.94), Vector3(-17.71, .7, .5), 53)
	await _take("crossing", Vector3(-21.15, 7.74, 6.51), Vector3(-17.64, .7, .5), 49)
	await _take("bag", Vector3(-32.08, 1.57, .55), Vector3(-30.67,.4,-2.15), 42)
	await _take("forward", Vector3(57.2, 5.31, 4.8), Vector3(111.,.1,4.8), 46)
	await _take("cab", Vector3(21.76, 5.42, -.12), Vector3(34.2, 1.14,0), 52)
	train.set_physics_process(false)
	var car: Node3D = train.cars[0]
	car.shake(.75, 7.1)
	await _take("warning", Vector3(-29.56,9,8.94), Vector3(-29.02,0,0), 50)
	car.release()
	for k in 13:
		for n in 11:
			train._roll(1.0 / 60.0)
		await _take("roll%02d" % k, Vector3(-14.25,10.02,27.4), Vector3(-30.92,-2.4,0), 49)
	stage.queue_free()
	await process_frame
	await process_frame
	print("railway: complete")
	quit()


func _take(label: String, eye: Vector3, aim: Vector3, fov: float) -> void:
	view.fov = fov
	view.look_at_from_position(eye, aim)
	view.reset_physics_interpolation()
	for frame in 4:
		await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(dir.path_join(label + ".jpg"),.97) != OK:
		quit(1)
