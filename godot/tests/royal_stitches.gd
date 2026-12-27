extends SceneTree
## Move every joint over both shoulders and keep the cuff, the helical
## spring and the paw in contact. Repeat the landing at every compass point.

var kit: RefCounted
var king: Node3D
var pose: Script
var furthest := .0
var tear := .0
var offset := .0
var worst := .0
var flips := 0
var dropped := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"royal_stitches")
	pose = load("res://adventure/throne/royal_pose.gd")
	king = load("res://adventure/throne/bobbin.gd").new()
	root.add_child(king)
	king.build()
	kit.check(king.bones.size()==42 and king.petals.size()==6,"a full suit of regalia")
	for n in [2,1,0,1,2]:
		king.set_quality(n)
		kit.check(king._passes==n*3,"pile tier %d"%n)
	for i in 16:
		var p: RefCounted = pose.new(.0,i*TAU/16.)
		p.bow = 1.
		p.open = 1.
		king.dress(p)
		var goal := Vector3(.0,.984,4.931).rotated(Vector3.UP,p.yaw)
		offset = maxf(offset,goal.distance_to(king.heart()))
		var a: float = king.palm(1.).y
		var b: float = king.palm(-1.).y
		if absf(a-.805)>.001 or absf(b-.805)>.001:
			dropped += 1
	kit.check(offset < .001 and dropped==0,"heart is upright and both paws planted in sixteen lanes, %.5f m variation"%offset)
	for n in 2160:
		var t := float(n)/120.
		var wave := (1.-cos(TAU*t/1.5))*.5
		var p: RefCounted = pose.new(t,t*1.31,Vector3(.3,1.,4.))
		p.pace = 1.
		p.turn = sin(t)
		p.step = 11.*t
		p.chest = Vector3(9.6*wave,8.4*cos(t),5.4*sin(t))
		p.lift = -.18*wave
		p.mouth = minf(40.,68.*wave)
		p.glower = .97*wave
		for side: float in [1.,-1.]:
			var d := 2.52+13.*wave
			var angle := side*1.21*sin(.76*t)
			var h := lerpf(4.12,.805,wave)+.96*sin(3.*t)*(1.-wave)
			p.paw(side,Vector3(d*sin(angle),h,d*cos(angle)),Vector3(90.*wave,.0,.0),.78+.22*wave)
		king.dress(p)
		for half in king.halves:
			_wrist(half)
	kit.check(flips==0 and furthest>10.,"4,320 reaches to %.1f m with %d broken bases"%[furthest,flips])
	kit.check(tear<.0001 and worst<=.191,"cuff error %.5f, largest overlap in the paw without a spring %.3f m"%[tear,worst])
	var p: RefCounted = pose.new(31.12,2.3)
	p.bow = 1.
	p.loosen = 1.
	p.tall = .31
	p.crown_position = Vector3(-.36,3.1,4.6)
	p.tumble = Vector3(1.4,.36,-1.7)
	king.dress(p)
	kit.check((king.crown as Node3D).global_position.is_equal_approx(p.crown_position.rotated(Vector3.UP,p.yaw))
			and absf((king.crown as Node3D).global_basis.get_scale().y-1.)<.001,"a loose crown continues its own flight")
	king.queue_free()
	await kit.frames(3)
	await kit.finish()


func _wrist(half: RefCounted) -> void:
	var sleeve := half.sleeve as Node3D
	var cloth := sleeve.fabric as MeshInstance3D
	var coil := sleeve.spring as MeshInstance3D
	var end: Vector3 = (king.body as Node3D).to_global(sleeve.pin)
	tear = maxf(tear,cloth.to_global(sleeve.span).distance_to(end))
	if sleeve.basis.determinant()<.035 or not sleeve.basis.is_finite():
		flips += 1
	var paw: Vector3 = king.palm(half.side)
	if coil.visible:
		var arc: Vector4 = coil.get_instance_shader_parameter(&"ring")
		var knot := coil.to_global(Vector3(arc.x,arc.y,arc.z))
		tear = maxf(tear,knot.distance_to(paw))
		furthest = maxf(furthest,arc.x)
		if absf(coil.basis.determinant()-1.)>.0005:
			flips += 1
	else:
		worst = maxf(worst,paw.distance_to(end))
