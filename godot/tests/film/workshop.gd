extends SceneTree
## Check the faces, line of sight under a press and the movement of each tread.
## Use --fixed-fps 60 -s tests/film/workshop.gd -- out=/absolute/path.

var view := Camera3D.new()
var dir := "res://shots/factory"
var line: Node3D
var pictures := 0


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
	view.near = .084
	view.far = 404.
	line = load("res://adventure/factory/factory.tscn").instantiate()
	root.add_child(line)
	call_group(&"quality",&"set_quality",2)
	line.set_physics_process(false)
	line.begin_round()
	if "attacks" in OS.get_cmdline_user_args():
		await _attacks()
		await _finish()
		return
	if "press" in OS.get_cmdline_user_args():
		await _press()
		await _finish()
		return
	for i in 327:
		line._physics_process(1./120.)
	line.reset_physics_interpolation()
	await _shot("start",Vector3(.1,7.4,19.6),Vector3(0,1.,6.2),48.)
	await _shot("overview",Vector3(.004,33.,29.65),Vector3(0,.5,-2.),46.)
	await _shot("layout",Vector3(0.,39.,.1),Vector3(0.,0.,-.8),58.)
	await _shot("owl",Vector3(-3.8,2.4,.43),Vector3(0,4.16,-9.65),52.)
	await _shot("rail",Vector3(13.83,1.06,12.86),Vector3(5.,.7,9.62),42.)
	await _shot("side",Vector3(9.71,7.23,15.82),Vector3(12.8,2.4,3.2),47.)
	await _shot("low",Vector3(-9.1,1.11,8.4),Vector3(-14.26,2.17,3.2),51.)
	await _shot("bridge",Vector3(-4.6,1.34,-.6),Vector3(.0,.11,-3.3),45.)
	await _shot("south",Vector3(14.,3.51,-1.41),Vector3(0.,2.,12.8),49.)
	await _shot("pit",Vector3(-6.4,5.85,2.14),Vector3(-6.4,-1.,-3.),62.)
	await _shot("line",Vector3(-22.,12.51,24.86),Vector3(-4.2,2.,2.61),43.)
	for i in 9:
		for j in 6:
			line._physics_process(1./120.)
		line.reset_physics_interpolation()
		await _shot("tread%d" % i,Vector3(8.14,1.36,14.73),Vector3(11.43,-.356,11.7),35.)
	await _finish()


func _attacks() -> void:
	line.presses[2].lamps = 1
	for frame in 1134:
		line._physics_process(1./120.)
		if frame in [294,327,341,355,377,391,405,425]:
			line.reset_physics_interpolation()
			await _shot("wool%d"%frame,Vector3(-6.1,7.0,10.),Vector3(-12.8,1.25,3.2),56.)
			if frame in [355,377]:
				await _shot("braid%d"%frame,Vector3(-9.75,1.44,10.),Vector3(-10.1,.45,6.28),47.)
		if frame in [362,431,473,533,589,640,702,762]:
			line.reset_physics_interpolation()
			await _shot("drive%d"%frame,Vector3(6.42,5.13,12.5),Vector3(9.75,1.37,3.4),58.)
		if frame in [593,665,697,723,744,787,830,861,900,931,981,1062]:
			line.reset_physics_interpolation()
			await _shot("peck%d"%frame,Vector3(3.33,5.05,-2.1),Vector3(.0,3.37,-9.6),52.)


func _finish() -> void:
	line.queue_free()
	await process_frame
	await process_frame
	print("workshop: ",pictures," frames")
	quit()


func _shot(label: String, eye: Vector3, aim: Vector3, fov: float) -> void:
	view.fov = fov
	view.look_at_from_position(eye,aim)
	view.reset_physics_interpolation()
	for frame in 4:
		await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(dir.path_join(label + ".jpg"),.97) != OK:
		quit(1)
	pictures += 1


func _press() -> void:
	var ram: Node3D = line.presses[0]
	for i in 520:
		line._physics_process(1./120.)
		if i not in [0,121,181,233,267,289,302,315,352,391,432,519]:
			continue
		line.reset_physics_interpolation()
		await _shot("stroke%03d"%i,Vector3(-9.,4.38,12.6),Vector3(-12.8,3.65,3.2),46.)
		if i in [0,181,267,289,302,352,432]:
			await _shot("gauge%03d"%i,Vector3(-11.26,3.18,6.1),Vector3(-12.8,.42,3.2),49.)
	ram.lamps = 2
	ram.pose(.0)
	await _shot("two",Vector3(-11.88,1.51,5.15),Vector3(-12.8,.48,3.2),40.)
	ram.lamps = 3
	ram.stop()
	for i in 125:
		line._physics_process(1./120.)
	line.reset_physics_interpolation()
	await _shot("three",Vector3(-11.88,1.51,5.15),Vector3(-12.8,.48,3.2),40.)
	await _shot("rest",Vector3(-8.1,3.51,12.1),Vector3(-12.8,3.65,3.2),46.)
	var parcel: Node3D = line.parcels[1]
	for i in 190:
		await physics_frame
		if i == 13:
			parcel._crack(null,&"punch",8.9,parcel.position,Vector3.RIGHT)
		line._physics_process(1./120.)
		if i in [4,16,21,27,33,45,56,88,173]:
			await _shot("prize%03d"%i,Vector3(18.,2.54,9.16),Vector3(20.65,1.65,3.2),39.)
