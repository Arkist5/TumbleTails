class_name SnowGlobe
extends Playset
## A pond in a snow globe, on the table where the party was. The floor never
## moves: the room outside tips, and everything loose feels it.

const DIR := "res://adventure/globe/"
const EDGE := 14.4
const POSTS := 4
const POST_AT := 9.6
const BALLS := 7
## Room for six metres of yeti in a follow camera.
const STEP_BACK := 2.0

var flurry := Flurry.new()
var balls: Array[SnowBall] = []
var posts: Array[Vector3] = []
var clock := .0
var waits := true
var lean := Vector3.ZERO
var storm := .35
var room := Node3D.new()
var nose := StrikeTarget.new()
var hoop: MeshInstance3D
var stamp_mark: MeshInstance3D
var lane: MeshInstance3D
var arrows: MeshInstance3D
var flakes := MultiMeshInstance3D.new()
var bulk := StaticBody3D.new()
var _last: FlurryMove
var _since := .0


func _init() -> void:
	title = "The Big Shake"
	music = &"music_globe"
	ambience = &"amb_snowglobe"
	kill_height = -3.1


func build() -> void:
	light(Color("20143c"),Color("7a5a86"),Color("e6efff"),Color("ffae74"),Color("a9c4ff"),
			Vector3(-.50,.86,.48),1.72,.62,1.25)
	environment.sky.sky_material = Clockwork.wash(DIR+"parlour.gdshader")
	environment.fog_light_color = Color("6f7fc0")
	environment.fog_depth_begin = 34.
	environment.fog_depth_end = 150.
	environment.fog_density = .42
	environment.glow_intensity = .58
	sun.directional_shadow_max_distance = 50.
	_ice()
	_village()
	_parlour()
	add_child(flurry)
	flurry.build()
	nose.name = "Nose"
	add_child(nose)
	nose.size_disc(.62,1.7)
	open_nose(false)
	bulk.name = "Bulk"
	bulk.collision_layer = Layers.PROP
	bulk.collision_mask = 0
	drum(bulk,Vector3.UP*1.4,1.75,2.8)
	add_child(bulk)
	_signs()
	_snow()


func _ice() -> void:
	drum(solid,Vector3.DOWN*1.,EDGE,2.)
	var grain := NoiseTexture2D.new()
	var field := FastNoiseLite.new()
	field.seed = 25
	field.frequency = .011
	field.fractal_octaves = 4
	grain.noise = field
	grain.seamless = true
	grain.generate_mipmaps = true
	grain.width = 512
	grain.height = 512
	var ice := Clockwork.wash(DIR+"ice.gdshader")
	ice.set_shader_parameter(&"noise",grain)
	var pond := Trinkets.disc(self,Vector3.DOWN*.6,EDGE,1.2,ice,1.,128)
	pond.name = "Pond"


func _village() -> void:
	var toys := (load(DIR+"village.glb") as PackedScene).instantiate()
	var mesh := {}
	for piece: MeshInstance3D in toys.find_children("*","MeshInstance3D",true,false):
		mesh[String(piece.name)] = piece.mesh
	toys.free()
	var cloth := _cloth()
	for i in 8:
		Trinkets.mount(self,mesh.crust,Vector3.ZERO,cloth).rotation.y = i*PI/4.
	for i in POSTS:
		var at := Vector3.BACK.rotated(Vector3.UP,PI/4.+i*PI/2.)*POST_AT
		Trinkets.mount(self,mesh.post,at,cloth).rotation.y = i*1.9
		drum(solid,at+Vector3.UP*1.5,.5,3.)
		posts.append(at)
	# A snowy valley between the pond and the glass.
	var drift := Trinkets.paint(Color("dcebfa"),.92)
	var valley := Trinkets.disc(self,Vector3.DOWN*4.1,19.3,1.6,drift,.97,96)
	valley.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 22:
		var turn := i*TAU/22.+.11*sin(i*5.1)
		var at := Vector3.BACK.rotated(Vector3.UP,turn)*(17.3+.8*sin(i*2.7))
		var hut := i in [3,10,18]
		var piece := Trinkets.mount(self,mesh.cabin if hut else mesh.pine,at+Vector3.DOWN*3.35,cloth)
		piece.rotation.y = turn+PI if hut else i*1.3
		piece.scale = Vector3.ONE*(1.05 if hut else .82+.24*absf(sin(i*3.3)))
	for i in BALLS:
		var ball := SnowBall.new()
		ball.name = "Snowball%d"%i
		add_child(ball)
		ball.build(self,mesh.ball,cloth)
		balls.append(ball)
	var glass := Trinkets.bead(self,Vector3.UP*3.,Vector3.ONE*20.3,Clockwork.wash(DIR+"glass.gdshader"),72)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.name = "Glass"


static func _cloth() -> ShaderMaterial:
	var cloth := Clockwork.wash(PlushPuppet.WORKSHOP+"puppet.gdshader")
	cloth.set_shader_parameter(&"strands",load(PlushPuppet.NAP))
	return cloth


## Leftovers from the party, as seen by somebody the size of a crumb.
func _parlour() -> void:
	room.name = "Parlour"
	add_child(room)
	var wood := Trinkets.paint(Color("6b3440"),.45)
	Trinkets.disc(room,Vector3.DOWN*7.4,20.8,5.,wood,.95,72)
	Trinkets.ring(room,Vector3.DOWN*5.,20.2,.45,Trinkets.paint(Color("e9b04c"),.28,.8),96)
	Trinkets.disc(room,Vector3.DOWN*10.4,135.,1.,Clockwork.wash(DIR+"cloth.gdshader"),1.,72)
	var supper := Trinkets.new()
	supper.load_models("res://adventure/chart/supper.glb")
	supper.load_models(Bakery.ITEM)
	var cake := Vector3(-33.,-9.9,-47.)
	supper.prop(room,&"gateau",cake,.3,21.,false)
	for i in 3:
		var at := cake+Vector3((i-1)*5.6,13.4,1.5*absf(i-1))
		supper.prop(room,&"taper",at,.0,13.,false)
		var fire := supper.prop(room,&"flame",at+Vector3.UP*7.1,.0,12.,false)
		fire.set_instance_shader_parameter(&"glow",Color(1.,.80,.32,1.2))
	var gifts := [
		[Vector3(36.,-3.4,-44.),Vector3(19.,13.,17.),"3f7fd0","ffd15c",.3],[Vector3(51.,-5.4,-22.),Vector3(13.,9.,13.),"e2574f","fff0d8",-.4],
		[Vector3(-54.,-4.4,-6.),Vector3(14.,11.,16.),"3aa88b","ffd15c",.5],[Vector3(38.,-4.9,38.),Vector3(16.,10.,14.),"8b5fd0","ff9c8e",-.2],
		[Vector3(-34.,-5.9,44.),Vector3(12.,8.,12.),"f0a53c","e2574f",.7],[Vector3(2.,-5.1,-68.),Vector3(21.,10.,14.),"d65b8f","fff0d8",.1],
	]
	for gift: Array in gifts:
		var pack := root(room,gift[0],"Gift")
		pack.rotation.y = gift[4]
		var size: Vector3 = gift[1]
		Trinkets.box(pack,Vector3.ZERO,size,Trinkets.paint(Color(gift[2]),.6),false)
		var bow := Trinkets.paint(Color(gift[3]),.4)
		Trinkets.box(pack,Vector3.ZERO,Vector3(size.x*.16,size.y*1.02,size.z*1.02),bow,false)
		Trinkets.box(pack,Vector3.ZERO,Vector3(size.x*1.02,size.y*1.02,size.z*.16),bow,false)
		for side: float in [-1.,1.]:
			var loop := Trinkets.ring(pack,Vector3(side*size.x*.15,size.y*.60,.0),size.x*.12,size.x*.035,bow,28)
			loop.rotation = Vector3(PI*.5,.0,side*.4)


func _signs() -> void:
	hoop = Trinkets.ring(self,Vector3.ZERO,1.,.2,Clockwork.wash("res://adventure/throne/song.gdshader"),192)
	(hoop.mesh as TorusMesh).ring_segments = 12
	hoop.custom_aabb = AABB(Vector3(-30.,-1.,-30.),Vector3(60.,3.,60.))
	hoop.set_instance_shader_parameter(&"warn",1.)
	stamp_mark = RoyalInsignia.seal(self,RoyalInsignia.Shape.MITT,Vector2.ONE*6.)
	lane = _sign(0,Vector2(6.,32.),16.)
	arrows = _sign(1,Vector2(30.,30.),.0)
	clear_signs()


func _sign(kind: int, size: Vector2, ahead: float) -> MeshInstance3D:
	var sheet := PlaneMesh.new()
	sheet.size = size
	sheet.center_offset = Vector3.BACK*ahead
	var ink := Clockwork.wash(DIR+"lane.gdshader")
	ink.set_shader_parameter(&"design",kind)
	return Trinkets.mount(self,sheet,Vector3.UP*.05,ink,false)


func _snow() -> void:
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*2.
	flock.mesh = quad
	flock.instance_count = 900
	var dice := RandomNumberGenerator.new()
	dice.seed = 1225
	for i in 900:
		flock.set_instance_transform(i,Transform3D.IDENTITY)
		flock.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),i/900.))
	flakes.name = "Snowfall"
	flakes.multimesh = flock
	flakes.material_override = Clockwork.wash(DIR+"snowfall.gdshader")
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flakes.custom_aabb = AABB(Vector3(-21.,-5.,-21.),Vector3(42.,30.,42.))
	add_child(flakes)


func begin_round() -> void:
	clock = .0
	waits = true
	lean = Vector3.ZERO
	storm = .35
	_last = null
	open_nose(false)
	clear_signs()
	for i in balls.size():
		balls[i].vanish(.0)
		if i<4:
			var at := Vector3.BACK.rotated(Vector3.UP,.55+i*TAU/4.)*6.4
			balls[i].position = at
			balls[i].radius = .62
			balls[i].settle()
			balls[i].reset_physics_interpolation()
	_greet()
	_sky()
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if parent_match and parent_match.replay and parent_match.replay.is_on():
		return
	clock += dt
	if waits:
		_greet()
	elif _last and _last.kind==FlurryMove.Kind.SURRENDER and parent_match and parent_match.phase!=Match.Phase.FIGHT:
		_since += dt
		flurry.dress(_last.picture(_last.length-.01+_since,clock))
	_sky()


func _greet() -> void:
	flurry.dress(FlurryMove.new(FlurryMove.Kind.GREET,0,false,Vector3.ZERO,Vector3.BACK,.0).picture(.0,clock))
	bulk.position = Vector3.ZERO


func _sky() -> void:
	flakes.set_instance_shader_parameter(&"grow",clock)
	flakes.set_instance_shader_parameter(&"ring",Vector4(lean.x,1.+storm*1.5,lean.z,storm))
	var tip := Vector3(-lean.z,.0,lean.x)*.21
	room.rotation = tip
	environment.sky_rotation = tip


func clear_signs() -> void:
	hoop.hide()
	stamp_mark.hide()
	lane.hide()
	arrows.hide()


func open_nose(on: bool) -> void:
	nose.enabled = on
	nose.collision_layer = Layers.TARGET if on else 0


func perform(plan: FlurryPlan, hit: float) -> void:
	waits = false
	var move := plan.move
	var t := plan.clock
	_last = move
	_since = .0
	flurry.dress(move.picture(t,clock),hit)
	var ground := move.spot(t)
	# Never a hidden wall under a yeti who is in the air, or an animal caught inside one.
	var there := ground.y<.6 and move.kind!=FlurryMove.Kind.SLIDE
	bulk.position = ground.slide(Vector3.UP)
	bulk.collision_layer = Layers.PROP if there else 0
	open_nose(plan.exposed())
	if nose.enabled:
		nose.global_position = flurry.snout()
	lean = move.tilt(t)
	_show(move,t)


func _show(move: FlurryMove, t: float) -> void:
	var fill := t/move.due
	clear_signs()
	match move.kind:
		FlurryMove.Kind.LEAP:
			stamp_mark.position = move.goal+Vector3.UP*.06
			RoyalInsignia.stamp(stamp_mark,Vector4(move.FLAT,.0,.0,.0),0,fill,smoothstep(.0,.25,t-move.due))
			var reach := move.ring_at(t)
			hoop.visible = t>=move.due and reach<move.RING_TO
			hoop.position = move.goal
			hoop.set_instance_shader_parameter(&"grow",reach)
			hoop.set_instance_shader_parameter(&"heat",smoothstep(move.RING_FROM,move.RING_FROM+.6,reach))
		FlurryMove.Kind.TIP:
			stamp_mark.position = move.goal+Vector3.UP*.06
			RoyalInsignia.stamp(stamp_mark,Vector4(move.FLAT,.0,.0,.0),0,fill,smoothstep(.0,.25,t-move.due))
			arrows.visible = t<move.due+.5
			arrows.rotation.y = atan2(move.goal.x,move.goal.z)
			arrows.set_instance_shader_parameter(&"heat",fill)
			arrows.set_instance_shader_parameter(&"grow",clampf((t-move.due)/.5,.0,1.))
		FlurryMove.Kind.SLIDE:
			lane.visible = t<move.due+move.hold
			lane.position = move.start+Vector3.UP*.05
			lane.rotation.y = move.yaw
			lane.set_instance_shader_parameter(&"ring",Vector4(move.BELLY,move.start.distance_to(move.goal)+2.,.0,.0))
			lane.set_instance_shader_parameter(&"heat",fill)
			lane.set_instance_shader_parameter(&"grow",clampf((t-move.due)/move.hold,.0,1.))


## Which way a follow camera should drift to keep the yeti in the picture,
## -1 to 1. Quiet while he's already in front, or right on top of somebody.
func turn_for(who: Fighter, yaw: float) -> float:
	var way := (flurry.position-who.center()).slide(Vector3.UP)
	var off := angle_difference(yaw,atan2(-way.x,-way.z))
	return clampf(off*1.4,-1.,1.)*smoothstep(.30,.75,absf(off))*smoothstep(2.4,5.,way.length())


func spawn_points() -> Array[Transform3D]:
	var list: Array[Transform3D] = []
	for i in crew_size():
		list.append(stand(Vector3(.0 if crew_size()==1 else (2*i-1)*1.8,.05,9.6),Vector3.ZERO))
	return list


func focus() -> AABB:
	return AABB(Vector3(-14.,.0,-14.),Vector3(28.,7.,28.))


func is_safe(at: Vector3, _ahead := 1.) -> bool:
	return at.slide(Vector3.UP).length()<EDGE-.55


func path_step(_from: Vector3, to: Vector3) -> Vector3:
	return to.slide(Vector3.UP).limit_length(EDGE-1.)
