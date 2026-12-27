extends SceneTree
## Inspect the celestial horizon, physical seams and the king's reach
## from opening, split and shared cameras. --fixed-fps 60 -- out=...

var view := Camera3D.new()
var dir := "res://shots/celeste"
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
	line = load("res://adventure/throne/throne.tscn").instantiate()
	root.add_child(line)
	call_group(&"quality",&"set_quality",2)
	line.set_physics_process(false)
	line.begin_round()
	if "seals" in OS.get_cmdline_user_args():
		await _seals()
		await _finish()
		return
	if "acts" in OS.get_cmdline_user_args():
		await _acts()
		await _finish()
		return
	if "king" in OS.get_cmdline_user_args():
		await _king()
		await _finish()
		return
	_tick(197)
	await _court()
	await _finish()


func _tick(count: int) -> void:
	for n in count:
		line._physics_process(1./120.)
	line.reset_physics_interpolation()


func _court() -> void:
	await _shot("entry",Vector3(3.,1.83,18.),Vector3(0.,4.39,-9.),43.)
	await _shot("hero",Vector3(.1,6.35,21.12),Vector3(0.,3.18,11.42),50.)
	await _shot("lid",Vector3(.02,36.,.1),Vector3(.0,.0,.0),52.)
	await _shot("shared",Vector3(.0,14.63,27.33),Vector3(0.,2.4,3.),44.)
	await _shot("base",Vector3(3.61,-2.81,25.),Vector3(.2,-1.,8.5),46.)
	await _shot("seam",Vector3(-7.33,1.34,12.41),Vector3(-6.1,.0,7.85),40.)
	for i in 8:
		_tick(163)
		var axis := Vector3.FORWARD.rotated(Vector3.DOWN,i*TAU/8.)
		await _shot("land%d"%i,axis*5.+Vector3.UP*6.13,axis*16.+Vector3.UP*3.16,52.)
	line.court.light(0,.98)
	for i in range(8,24):
		line.court.mark(i,1.42+.14*(i-8))
	for i in 10:
		_tick(62)
		await _shot("fall%d"%i,Vector3(1.74,16.2,23.2),Vector3(0.,.1,4.2),53.)
	await _shot("low",Vector3(6.5,4.3,14.4),Vector3(9.72,-3.,2.2),49.)
	_tick(441)
	for i in [1,4,6]:
		line.court.mark(i,1.62)
	_tick(143)
	await _shot("break",Vector3(2.36,11.4,20.),Vector3(1.,.4,2.9),50.)
	await _shot("tear",Vector3(6.77,4.72,11.),Vector3(4.8,.4,5.1),49.)
	_tick(103)
	await _shot("star",Vector3(6.3,9.43,13.61),Vector3(1.,.42,.9),51.)
	_tick(419)
	await _shot("last",Vector3(-2.44,7.15,18.2),Vector3(.2,1.41,.3),53.)
	await _shot("well",Vector3(-1.82,7.3,3.96),Vector3(-8.25,-6.1,-1.86),63.)


func _finish() -> void:
	line.queue_free()
	await process_frame
	await process_frame
	print("regent: ",pictures," frames")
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


func _king() -> void:
	var script := load("res://adventure/throne/royal_pose.gd") as Script
	var king: Node3D = line.king
	for n in 8:
		_tick(53)
		await _shot("audience%d"%n,Vector3(.86,3.34,13.4),Vector3(.0,3.8,.0),33.)
		if n in [0,3,7]:
			await _shot("look%d"%n,Vector3(3.24,4.9,8.1),Vector3(.0,4.63,1.),30.)
			await _shot("moon%d"%n,Vector3(3.,1.83,18.),Vector3(0.,4.39,-9.),43.)
	await _shot("sceptre",Vector3(4.13,4.1,-9.),Vector3(.0,3.36,.0),42.)
	await _shot("trim",Vector3(2.19,2.86,8.1),Vector3(.1,1.63,1.65),34.)
	for i in range(6):
		var p: RefCounted = script.new(1.4+i*.07)
		p.glower = 1.
		p.mouth = 12.6
		var l := float(i)/5.
		var reach := Vector3(3.74,4.125,1.565).lerp(Vector3(.26,.805,11.4),l)
		reach.y += 9.*l*(1.-l)
		p.paw(1.,reach,Vector3(36.+54.*l,.0,-12.*(1.-l)),1.,float(i==5))
		king.dress(p)
		king.reset_physics_interpolation()
		await _shot("stretch%d"%i,Vector3(8.64,5.38,17.86),Vector3(1.19,2.9,4.9),43.)
		if i==4:
			await _shot("detail",Vector3(8.61,5.9,4.1),Vector3(1.61,4.1,5.7),38.)
	for i in 8:
		var p: RefCounted = script.new(5.19+i*.017,.0,Vector3(1.,.0,6.3))
		p.bow = minf(1.,.2*i)
		p.open = smoothstep(3.,7.,i)
		p.close = smoothstep(2.,4.,i)
		king.dress(p)
		king.reset_physics_interpolation()
		print("heart ",i,"  ",king.heart())
		await _shot("bow%d"%i,Vector3(9.67,3.62,9.38),Vector3(.0,2.4,2.),43.)
	line.court.light(0,1.)
	await _shot("gem",Vector3(.09,1.27,9.12),Vector3(.0,1.24,4.3),42.)
	await _shot("lodged",Vector3(.0,4.,13.62),Vector3(.0,1.41,3.45),43.)
	await _shot("fight",Vector3(1.86,6.42,18.46),Vector3(.1,2.17,7.),51.)
	await _shot("profile",Vector3(9.,1.27,4.1),Vector3(.0,1.71,1.),40.)
	await _shot("rear",Vector3(-7.14,5.29,-7.3),Vector3(.0,2.4,.43),41.)


func _acts() -> void:
	var script := load("res://adventure/throne/royal_move.gd") as Script
	var king: Node3D = line.king
	line.waits = false
	for i in 9:
		var tag: String = script.Kind.keys()[i].to_lower()
		var distance: float = [9.,11.42,6.4,8.6,9.,5.,5.,5.,5.][i]
		var cmd: RefCounted = script.new(i,1,false,Vector3.BACK*distance,-.86 if i in [1,2,3,4,5] else .0)
		var frames := 28 if i==8 else 17
		for f in range(frames+1):
			var t: float = f*cmd.length/frames
			var p: RefCounted = cmd.picture(t,2.89+t)
			king.dress(p)
			_tick(7)
			var eye := Vector3(2.3,5.2,18.)
			var goal := Vector3(.0,3.59,2.55)
			if i==2:
				eye = Vector3(.0,8.61,18.)
				goal = Vector3(.0,2.65,1.)
			elif i==8:
				var u := smoothstep(.43,2.14,t)
				eye = Vector3(7.61,4.1,14.).lerp(Vector3(.92,1.371,5.43),u)
				goal = Vector3(.0,3.18,1.03).lerp(Vector3(.0,1.21,.0),u)
				goal.y += 1.37*sin(PI*u)
			await _shot("%s%02d"%[tag,f],eye,goal,44. if i!=8 else 51.)
			if i in [1,2,7,8]:
				await _shot("%s_alt%02d"%[tag,f],Vector3(14.3,4.44,10.),Vector3(.0,3.69,3.5),48.)


func _seals() -> void:
	var score := load("res://adventure/throne/royal_move.gd") as Script
	var king: Node3D = line.king
	line.waits = false
	for i in [1,2,3,5]:
		var tag: String = score.Kind.keys()[i].to_lower()
		var distance: float = [9.,11.42,6.4,8.6,9.,5.][i]
		var move: RefCounted = score.new(i,2,false,Vector3.BACK*distance,-.43)
		line.hide_marks()
		for f in [1,3,5,7,8,9,10,11,13,14,17,19]:
			var t: float = float(f)*move.due/10.
			line.perform(move,t)
			_tick(10)
			var eye := Vector3(.001,6.42,10.12+distance)
			var goal := Vector3(.0,2.84,distance)
			await _shot("%s%02d"%[tag,f],eye,goal,51.)
			if f in [3,8,9,11,13]:
				await _shot("%s_alt%02d"%[tag,f],Vector3(2.,17.14,20.),Vector3(.0,.0,6.42),48.)
	line.hide_marks()
	var shower: RefCounted = score.new(4,2,false,Vector3.BACK*10.,.0)
	line.perform(shower,.8)
	var wish: Node3D = line.wishes[0]
	var target := Vector3(1.84,.0,10.18)
	wish.cast(0,king.heart(),target,1.19,1.)
	for f in [1,4,7,10,12,14,16,17,18,19]:
		var t: float = f*1.19/18.
		wish.pose(t,0)
		_tick(7)
		await _shot("wish%02d"%f,Vector3(-1.,6.26,20.2),Vector3(1.21,3.11,10.67),49.)
		if f in [7,14,16,17,18]:
			await _shot("wish_alt%02d"%f,Vector3(11.42,4.7,9.62),Vector3(.0,3.3,5.26),46.)
	wish.pose(.63,0)
	wish.stream.hide()
	wish.body.transform = Transform3D(Basis.IDENTITY,Vector3(2.,2.,9.))
	wish.reset_physics_interpolation()
	await _shot("button",Vector3(2.7,2.38,12.86),Vector3(2.,2.,9.),39.)
	await _shot("stamp",Vector3(2.7,2.38,5.16),Vector3(2.,2.,9.),39.)
	wish.reflect(null,target+Vector3.UP,king.heart())
	for f in [1,5,9,13,17]:
		wish.pose(1.19+f*.037,0)
		_tick(7)
		await _shot("return%02d"%f,Vector3(-6.2,5.86,16.1),Vector3(.0,3.13,5.67),48.)
	line.hide_marks()
	line.court.light(0,.7)
	for i in range(8,24):
		line.court.mark(i,.24)
	_tick(414)
	for i in [1,4,7]:
		line.court.mark(i,1.21)
	_tick(355)
	for i in [2,3,5]:
		var move: RefCounted = score.new(i,2,false,Vector3.BACK*6.95,.0)
		line.hide_marks()
		line.perform(move,move.due*(1.45 if i==3 else .7))
		_tick(6)
		await _shot("missing%d"%i,Vector3(-3.,11.91,17.98),Vector3(.0,1.01,1.53),46.)
