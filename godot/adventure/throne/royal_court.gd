class_name RoyalCourt
extends Playset
## A palace in the evening sky. Radial paths always lead back to the
## fixed spool under King Bobbin, even after the outside ring falls away.

const DIR := "res://adventure/throne/"
const SILKS := ["diadem","islander","letters","parcels","royal_court","shuttle","skyhaven","spindle",
		"strand_amber","strand_iris","strand_jade","strand_rose"]

var court := RosetteDeck.new()
var king := KingBobbin.new()
var signs := RoyalInsignia.new()
var wishes: Array[RoyalWish] = []
var jewel := StrikeTarget.new()
var _gleam := ShaderMaterial.new()
var waits := true
var crouch := .0
var dip := .0
var finale := -1.
var bearing := .0
var _little: RoyalMove
var _hello := .0
var celeste := Clockwork.new()
var clock := 0.
var _breeze: Array[MeshInstance3D] = []


func _init() -> void:
	title = Trail.STOPS[4].title
	music = &"music_bobbin"
	ambience = &"amb_pendulum"
	kill_height = -7.5


func build() -> void:
	light(Color("191946"),Color("ff9b82"),Color("ffe5c9"),Color("ffa977"),Color("e7dfff"),
			Vector3(-.52,.81,.55),2.02,.49,1.05)
	environment.sky.sky_material = Clockwork.wash(DIR+"moon.gdshader")
	environment.fog_light_color = Color("8268bc")
	environment.fog_depth_begin = 32.
	environment.fog_depth_end = 76.
	environment.fog_density = .78
	environment.glow_intensity = .59
	environment.adjustment_saturation = 1.12
	rim.look_at_from_position(Vector3(.241,.31,-.96),Vector3.ZERO)
	sun.directional_shadow_max_distance = 49.
	celeste.name = "Celeste"
	add_child(celeste)
	celeste.build(DIR+"celeste",Clockwork.wash(DIR+"celeste.gdshader"))
	for key: String in SILKS:
		var part := celeste.parts[StringName(key)]
		part.extra_cull_margin = .69
		part.set_instance_shader_parameter(&"grow",0.)
		_breeze.append(part)
	court.name = "Rosette"
	add_child(court)
	court.build()
	add_child(king)
	king.build()
	# The partner approaching from behind the king sees the shape of
	# the open heart through his coat. Never wash over a nearby punch.
	_gleam.shader = load("res://front/effects/silhouette.gdshader")
	_gleam.render_priority = 2
	_gleam.set_shader_parameter(&"gap",2.07)
	_gleam.set_shader_parameter(&"tint",Color("36ffdf"))
	king.gem.material_overlay = _gleam
	add_child(signs)
	signs.build()
	var ribbons := RoyalWish.weave()
	for i in 5:
		var wish := RoyalWish.new()
		wish.name = "Wish%d"%i
		add_child(wish)
		wish.build(ribbons)
		wishes.append(wish)
	jewel.name = "Heart"
	add_child(jewel)
	# The crown pitches under a dropkick. A boot that reaches the
	# top edge of the stone can hit it, but never stand on it.
	jewel.size_disc(.714,1.958,Vector3.UP*.207)
	socket(false)
	drum(solid,Vector3.UP*1.55,RosetteDeck.BLOCK,3.1)


func begin_round() -> void:
	clock = 0.
	court.reset()
	hide_marks()
	socket(false)
	waits = true
	crouch = .0
	dip = .0
	finale = -1.
	bearing = .0
	_little = null
	_hello = .0
	_greet()
	_sky()
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if parent_match and parent_match.replay and parent_match.replay.is_on():
		return
	clock += dt
	_sky()
	court.advance(dt)
	if waits:
		_greet()
	elif _little:
		_hello += dt
		king.dress(_little.peek(_hello,clock))


func wave(move: RoyalMove) -> void:
	_little = move
	_hello = .0


func _greet() -> void:
	var p := RoyalPose.new(clock)
	var watch := 1.-smoothstep(.61,1.37,clock)
	p.tease = watch
	p.gaze.x = 2.14*cos(clock*2.35)
	p.nod = Vector3(-14.*watch,.0,-7.5*watch)
	p.smile = smoothstep(.86,1.16,clock)*(1.-smoothstep(2.17,2.59,clock))
	p.mouth = 29.*p.smile
	p.salute = p.smile*.71
	p.lift = p.smile*(.11+.107*sin(clock*17.57))
	p.glower = smoothstep(2.32,3.01,clock)
	king.dress(p)


func hide_marks() -> void:
	signs.clear()
	for star in wishes:
		star.rest_star()


func socket(open: bool) -> void:
	if open:
		jewel.position = king.heart()
	if jewel.enabled!=open:
		_gleam.set_shader_parameter(&"strength",1.17 if open else .0)
	jewel.enabled = open
	jewel.collision_layer = Layers.TARGET if open else 0


func perform(move: RoyalMove, t: float, hit := .0, flash := .0) -> void:
	waits = false
	var p := move.picture(t,clock)
	crouch = p.bow
	dip = crouch
	# Begin looking up during the wind-up before the head rises.
	if move.kind==RoyalMove.Kind.RISE:
		dip = 1.-smoothstep(.101,move.due+.484*move.tail,t)
	elif move.kind==RoyalMove.Kind.TEAR:
		dip = 1.-smoothstep(.0,move.due*.317,t)
	if move.kind==RoyalMove.Kind.UNRAVEL:
		finale = t
		bearing = move.facing
	p.hit = maxf(p.hit, hit)
	p.flash = maxf(p.flash, flash)
	king.dress(p)
	signs.show_move(move,t,court.holes)
	socket(move.window(t))


func _sky() -> void:
	celeste.pose(clock)
	for part in _breeze:
		part.set_instance_shader_parameter(&"grow",clock)


func spawn_points() -> Array[Transform3D]:
	var points: Array[Transform3D] = []
	for i in crew_size():
		var x := 0. if crew_size()==1 else (2*i-1)*1.86
		points.append(stand(Vector3(x,.078,11.42),Vector3.ZERO))
	return points


func focus() -> AABB:
	return AABB(Vector3(-16.,0.,-16.),Vector3(32.,8.36,32.))


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	return court.safe(at,ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return court.step_to(from,to)
