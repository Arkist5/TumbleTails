extends SceneTree
## Check the deck sight lines, water and landmarks at both ends of the storm.
## Use --fixed-fps 60 -s tests/film/harbour.gd -- out=/absolute/path.

var view := Camera3D.new()
var dir := "res://shots/bay"
var port: Node3D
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
	port = load("res://adventure/bay/bay.tscn").instantiate()
	root.add_child(port)
	call_group(&"quality",&"set_quality",2)
	port.set_physics_process(false)
	if "deck" in OS.get_cmdline_user_args():
		await _powder()
		await _finish()
		return
	if "leap" in OS.get_cmdline_user_args():
		await _leap()
		await _finish()
		return
	if "sharks" in OS.get_cmdline_user_args():
		await _sharks()
		await _finish()
		return
	port.pose(.18,0.,0.,0.)
	await _shot("prow",Vector3(23.72,1.49,13.23),Vector3(10.41,.73,0),46)
	await _shot("stern",Vector3(-25.31,.81,14.51),Vector3(-10.,.72,0),42)
	await _shot("drift",Vector3(-18.8,6.19,34.),Vector3(-1.,4.,0),46.)
	await _shot("side",Vector3(22.3,7.92,30.12),Vector3(0,4.84,0),46.)
	await _shot("broad",Vector3(-.84,-2.2,24.63),Vector3(0,3.94,0),51.)
	await _shot("below",Vector3(15.49,-2.73,6.38),Vector3(9.26,-1.84,3.32),46.)
	await _shot("harbor",Vector3(11.93,1.26,2.98),Vector3(53.8,8.4,6.59),53.)
	for i in 8:
		var side := Vector3.FORWARD.rotated(Vector3.UP,TAU*i/8.)
		await _shot("land%d" % i,side*20.+Vector3.UP*1.4,side*60.+Vector3.UP*6.18,46)
	port.pose(3.2,0.,0.,1.)
	await _shot("deck",Vector3(-2.51,10.81,13.48),Vector3(-.39,1.,.82),44)
	await _shot("ladder",Vector3(4.,4.5,.47),Vector3(-4.,1.,0),54)
	await _shot("high",Vector3(.11,21.4,25.4),Vector3(0.,.57,0.),40.)
	await _shot("guns",Vector3(7.96,5.2,8.7),Vector3(3.64,.6,4.5),46.)
	await _shot("pump",Vector3(-2.3,2.7,-.93),Vector3(0.,.67,-4.67),45.)
	await _shot("rails",Vector3(6.16,6.31,-2.3),Vector3(-1.75,.83,1.1),55.)
	port.pose(44.66,.51,.46,.0)
	await _shot("gold",Vector3(23.72,1.49,13.23),Vector3(10.41,.73,0),46)
	port.pose(73.09,1.,.55,.0)
	await _shot("storm",Vector3(23.72,1.49,13.23),Vector3(10.41,.73,0),46)
	await _shot("downpour",Vector3(-18.8,6.19,34.),Vector3(-1.,4.,0),46.)
	await _shot("dark",Vector3(12.31,-1.56,11.32),Vector3(-6.7,1.3,16.2),47.)
	port.pose(73.09,1.,.55,1.)
	await _shot("heel",Vector3(-3.51,9.21,11.78),Vector3(-1.,.45,0),44)
	await _finish()


func _finish() -> void:
	port.queue_free()
	await process_frame
	await process_frame
	print("harbour: ",pictures," frames")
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


func _sharks() -> void:
	for shark: RefCounted in port.sharks:
		shark.actor.visible = false
		shark.actor.wake.visible = false
	var target := Vector3(2.9,-3.25,8.71)
	var friend: Node3D = load("res://adventure/bay/chomper.gd").new()
	var other: Node3D = load("res://adventure/bay/chomper.gd").new()
	port.add_child(friend)
	port.add_child(other)
	other.build(port.sea,true)
	friend.build(port.sea)
	var eye := target+Vector3(4.75,1.85,5.)
	var cam := target+Vector3(2.63,1.91,4.)
	var sequence := [
		["fin",-.955,0.,4.,0.,.9,.0,.0],
		["spy",.0,.0,-6.,2.,1.42,.0,.11],
		["peek",.223,-32.,7.,15.,2.42,.0,.17],
		["gape",.98,-15.,-9.,40.,7./.81,.0,1.],
		["blink",.86,8.,-4.,-2.,-.67,1.,1.]]
	for i in sequence.size():
		var look: Array = sequence[i]
		var phase := 2.41+.32*i
		other.cruise(port.sea,Vector2(-1.39,9.7),1.3,phase+1.12,.45)
		port.pose(phase,.0,.09,.0)
		if i == 2:
			port.sea.splash(target,.59)
		friend.mouth = deg_to_rad(look[4])
		friend.blink = look[6]
		friend.glare = look[7]
		friend.rush = look[7]
		friend.watch = Vector2(.17,.24)
		friend.pose(target+Vector3.UP*look[1],.12,deg_to_rad(look[2]),deg_to_rad(look[3]),look[5])
		await _shot(look[0],eye,target+Vector3.UP*(.59+look[1]*.78),40)
		if i == 2:
			await _shot("smile",cam,target+Vector3.UP*.833,32)
			await _shot("profile",target+Vector3(6.1,1.31,1.61),target+Vector3.UP*.41,37)
			await _shot("pod",eye+Vector3.UP*3.,target+Vector3(-1.75,1.,-.2),47)
		if i == 3:
			await _shot("bite",cam,target+Vector3.UP*1.39,31)
			await _shot("back",target+Vector3(4.26,1.94,-2.23),target+Vector3.UP*1.29,43)
	other.visible = false
	other.wake.visible = false
	friend.blink = 0.
	friend.glare = 1.
	friend.rush = 1.
	friend.mouth = .71
	friend.pose(Vector3(-6.23,.28,-6.96),.15,-.21,.21,5.34)
	port.pose(14.7,.0,.18,1.)
	await _shot("deck_bite",Vector3(-3.7,4.65,.7),Vector3(-6.45,.67,-6.1),48)
	await _shot("low_bite",Vector3(-4.4,1.97,-2.44),Vector3(-6.05,.45,-6.42),44)
	await _shot("high_bite",Vector3(-3.7,12.11,8.12),Vector3(-6.01,0.,-3.1),43)
	port.pose(66.,1.,.55,1.)
	await _shot("rain_bite",Vector3(-3.7,4.65,.7),Vector3(-6.45,.67,-6.1),48)
	port.sea.splash(Vector3(-6,.0,-7.8),1.21)
	for i in 5:
		port.pose(66.08+i*.16,1.,.55,1.)
		await _shot("drop%d" % i,Vector3(-3.33,5.1,1.92),Vector3(-6.11,-.1,-6.39),47)
	friend.set_quality(0)
	await _shot("cheap_bite",Vector3(-4.4,1.97,-2.44),Vector3(-6.05,.45,-6.42),44)


func _leap() -> void:
	port.begin_round()
	await _shot("start",Vector3(19.,.14,16.),Vector3(8.1,-.31,3.),43)
	await _shot("shy",Vector3(15.7,-.93,17.85),Vector3(10.6,.27,7.65),46)
	await _shot("loose",Vector3(25.3,1.3,22.85),Vector3(6.06,.91,1.65),46)
	await _shot("rig",Vector3(22.,3.85,23.),Vector3(3.83,3.08,1.67),48)
	for n in 275:
		port._physics_process(1./120.)
	var pal: RefCounted = port.sharks[0]
	var mate: RefCounted = port.sharks[1]
	pal.order(0,3.5)
	mate.order(4,3.73)
	for frame in 58:
		for i in 12:
			port._physics_process(1./120.)
		if frame == 35:
			mate.repel()
		if frame in [0,4,13,16,21] or frame in range(24,48) or frame == 56:
			await _shot("leap%02d"%frame,Vector3(-5.4,5.86,2.14),Vector3(-6.81,.53,-7.46),48.)
		if frame in range(30,48):
			await _shot("flip%02d"%frame,Vector3(5.88,2.4,9.51),Vector3(.54,.34,7.14),50.)
		if frame in [0,16,21,26,29,32,34,36,38,42,44,50,56]:
			await _shot("whole%02d"%frame,Vector3(2.12,14.47,19.16),Vector3(.1,.4,-.42),48.)


func _powder() -> void:
	port.begin_round()
	await _shot("prologue",Vector3(25.3,1.3,22.85),Vector3(6.06,.91,1.65),46)
	for n in 280:
		port._physics_process(1./120.)
	await _shot("narrow",Vector3(-2.39,5.21,3.14),Vector3(-2.33,1.06,-4.46),55.)
	await _shot("shop",Vector3(2.42,1.54,-1.72),Vector3(3.71,.76,-4.29),42.)
	await _shot("wheel",Vector3(-2.08,1.49,-1.83),Vector3(.0,.67,-4.846),39.)
	await _shot("broadside",Vector3(16.5,6.46,-12.14), Vector3(1.42,3.52,-28.41),50.)
	await _shot("other",Vector3(-21.31,3.6,17.65), Vector3(-3.62,3.74,27.81),50.)
	var leak: Node3D = port.pumps[2]
	var gun: Node3D = port.guns[0]
	leak.leak()
	var target: RefCounted = port.attacks[0]
	var teeth: RefCounted = port.attacks[3]
	target.order(0,4.4)
	teeth.order(4,4.26)
	port.pumps[0].danger = target
	port.pumps[4].danger = teeth
	for i in 84:
		for j in 6:
			port._physics_process(1./120.)
		if i == 18:
			await _shot("whole",Vector3(.19,19.74,22.61),Vector3(.0,.4,.0),42.)
			await _shot("fresh",Vector3(3.42,3.27,-2.47),Vector3(6.83,.65,-4.53),48.)
			await _shot("wait",Vector3(-6.63,6.4,1.31),Vector3(-4.64,.55,-4.56),48.)
			await _shot("orange",Vector3(-2.43,3.43,-2.96),Vector3(-3.66,.84,-4.52),50.)
		if i == 39:
			leak.patch(.598)
			await _shot("patch",Vector3(10.31,5.56,.76),Vector3(6.9,.65,-4.5),51.)
		if i == 45:
			await _shot("charge",Vector3(-4.,1.45,-2.05),Vector3(-6.81,2.62,-23.6),40.)
		if i in [48,54,59,63,68,73,78]:
			await _shot("at%02d"%i,Vector3(-1.29,4.83,-.51),Vector3(-5.12,2.85,-7.63),56.)
			await _shot("cross%02d"%i,Vector3(-24.62,5.81,-14.23),Vector3(-5.,3.18,-13.1),51.)
		if i == 63:
			gun.fire(null)
		if i == 68:
			leak.patch(.64)
		if i == 72:
			await _shot("arm",Vector3(-5.2,4.31,-1.4),Vector3(-3.62,.217,-5.21),53.)
	port.storm = 1.
	port.flooding = .8
	port.pumps[1].leak()
	for i in 144:
		port._physics_process(1./120.)
	await _shot("rain",Vector3(8.3,4.31,-1.4),Vector3(4.52,.017,-4.11),48.)
	await _shot("late",Vector3(-2.21,8.4,8.63),Vector3(-2.,.5,-4.21),42.)
