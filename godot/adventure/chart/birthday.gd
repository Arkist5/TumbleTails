extends Node3D
## The cake made it home. A small, interruptible curtain call for a
## credited final chapter win. It runs on the stage clock so borrowing
## the screen for the reel also pauses the wish.

const Train = preload("res://adventure/chart/cake_train.gd")
const Guests = preload("res://adventure/chart/party_guests.gd")
const SERVE := Vector3(.294,.0,1.381)
const CAKE := SERVE+Vector3.UP*1.332
const CAKE_TOP := CAKE+Vector3.UP*.659
const RELIGHT := 3.243
const AGAIN := 4.214
const POSES := [&"portrait", &"astonished", &"proud", &"cheer", &"victory", &"antic"]

var gold := false
var table := Train.new()
var guests := Guests.new()
var star := PlushPuppet.new()
var clock := .0
var flames: Array[MeshInstance3D] = []
var wishes := 0
var since := -10.
var _actors: Array[Mascot] = []
var poses: Array[int] = []
var _sound: Sound
var _effects: Effects
var _from_right := false
var _warm := OmniLight3D.new()


func build(winners: Array[Mascot], all_done: bool, effects: Effects, sound: Sound) -> void:
	_sound = sound
	_effects = effects
	gold = all_done
	_actors = winners.duplicate()
	var art := Trinkets.new()
	art.load_models("res://adventure/chart/supper.glb")
	art.load_models(Bakery.ITEM)
	art.prop(self,&"bench",Vector3(.0,.0,-.449),.0,1.,false)
	art.prop(self,&"banquet",SERVE,.0,1.,false)
	art.prop(self,&"gateau",CAKE,.239,1.021,false)
	for side: float in [-1.,1.]:
		var point := SERVE+Vector3(side*1.314,1.281,-.015)
		var biscuit := art.prop(self,&"heart",point,-.09*side,.488,false)
		biscuit.rotation.x = -1.285
	for i in 5:
		var a := .221+(i-2)*TAU/12.
		var taper := CAKE_TOP + Vector3(sin(a),.0,cos(a))*.4-Vector3.UP*.037
		var height := .928+(2-absi(i-2))*.118
		var candle := art.prop(self,&"taper",taper,.61*i,1.,false)
		candle.scale.y = height
		var fire := art.prop(self,&"flame",taper+Vector3.UP*(.541*height),.0,1.,false)
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fire.set_instance_shader_parameter(&"glow",Color(1.,.801,.317,1.274))
		flames.append(fire)
	_warm.position = CAKE_TOP+Vector3.UP*.719
	_warm.light_color = Color("ff9922")
	_warm.light_specular = .0
	_warm.light_size = .219
	_warm.omni_range = 2.388
	add_child(_warm)
	table.position = SERVE
	add_child(table)
	table.build(art,gold)
	add_child(guests)
	guests.build(art,winners.size()==2,gold)
	add_child(star)
	star.sew(RoyalWish.DIR+"wish.glb",["wish"])
	step(.0)


func ready_to_blow() -> bool:
	return wishes==0 or since>=AGAIN


## Back at the party for photos. Resume each pose after a wish so both
## people can get a picture with the shark, including on a solo visit.
func line_up() -> void:
	for seat in _actors.size():
		poses.append(0)
		_hold(seat)


func pose(seat: int) -> bool:
	if wishes and since < 1.763:
		return false
	poses[seat] = (poses[seat] + 1) % POSES.size()
	_hold(seat)
	return true


func _hold(seat: int) -> void:
	var actor := _actors[seat]
	var move: StringName = POSES[poses[seat]]
	actor.face(.285 if not seat else .031)
	actor.act(move, -1 if not seat else 1)
	actor.look_at_camera(12.)


func wish(seat: int) -> void:
	if not ready_to_blow():
		return
	wishes += 1
	since = .0
	_from_right = seat==1
	for guest in _actors:
		var delta := to_global(CAKE_TOP)-guest.global_spot()
		guest.face(atan2(delta.x,delta.z))
		guest.look_at_spot(_warm.global_position,.97)
		guest.act(&"wish",1 if delta.x>.0 else -1)
	if _sound:
		_sound.ui("prepare",.46)


func step(dt: float) -> void:
	clock += dt
	var before := since
	if wishes>0:
		since += dt
		if before<.549 and since>=.549:
			_breathe()
		if before<1.177 and since>=1.177:
			_spring()
		if before<1.763 and since>=1.763:
			for seat in _actors.size():
				if poses:
					_hold(seat)
					continue
				var actor := _actors[seat]
				actor.face(.222 if actor==_actors[0] else -.134)
				actor.look_at_camera(1.976)
				actor.play(&"dance")
		# Keep the party alive on a screen someone leaves up for hours.
		since = minf(since,AGAIN+1.)
	var zoom := smoothstep(1.051,1.46,since)*(1.-smoothstep(2.6,3.8,since))
	table.run(dt,zoom,_effects)
	_wish_star(before)
	guests.turn(clock,since,star)
	var warm := .0
	for i in flames.size():
		warm += _flicker(i,before)
	_warm.light_energy = warm*.083


func _flicker(index: int, before: float) -> float:
	var fire := flames[index]
	var t := clock+index*2.17
	var order := 4-index if _from_right else index
	var out := .649+order*.061
	var light := RELIGHT+.092*(4-order)
	var early := 1.-smoothstep(out-.095,out,since)
	var late := smoothstep(light,light+.13,since)
	var size := early+late*(1.+.49*sin(PI*clampf((since-light)/.317,.0,1.)))
	var bend := .684*sin(PI*clampf((since-out+.183)/.231,.0,1.))
	fire.visible = size>.025
	if fire.visible:
		fire.scale = Vector3(1.,.994+.156*sin(t*12.43)+.066*cos(t*15.36),.957)*size
		fire.rotation = Vector3(.119*cos(t*7.86)+bend*.616,.48*sin(t*4.6),.129*sin(t*9.33)+bend*(1. if _from_right else -1.))
	if _effects and before<out and since>=out:
		var way := -1. if _from_right else 1.
		for n in 4:
			var gust := Vector3(way*(.516+.128*n),.62+.122*n,.594)
			_effects.bursts.one(Bursts.Kind.PUFF,Color(.922,.866,.844,.643),
					fire.global_position,gust,.468+.063*n,{size=.034,growth=3.57,drag=1.17,delay=n*.042})
	if before<light and since>=light:
		if _effects:
			_effects.bursts.spray(Bursts.Kind.STAR,Effects.GOLD,4,fire.global_position,Vector3.UP,.559,.283,.464,
					{size=.098,spin=6.43,gravity=2.42})
		if _sound:
			_sound.ui("wick",.327,[1.782,1.498,1.335,1.122,1.][order])
	return size*(1.+.128*sin(t*11.132))


func _breathe() -> void:
	if _sound:
		_sound.ui("blow",.55)
	if not _effects:
		return
	for actor in _actors:
		var start := actor.global_spot()+Vector3.UP*1.146
		var way := _warm.global_position-start
		for i in 6:
			var along := way*.474+Vector3.UP*.038*sin(i*4.56)
			_effects.bursts.one(Bursts.Kind.PUFF,Color(1.,.97,.911,.313),start+along,
					way*2.871,.274,{size=.057+i*.006,growth=1.714,delay=.031*i})


func _spring() -> void:
	for actor in _actors:
		actor.look_at_spot(guests.shark.global_position+Vector3.UP,.587)
		actor.act(&"cheer")
	if _effects:
		_effects.confetti(to_global(Vector3(.0,4.439,.3)),96,3.56)
		_effects.bursts.spray(Bursts.Kind.STAR,Effects.GOLD,23,guests.shark.global_position,Vector3.UP,2.589,1.224,.78,
				{size=.154,spin=8.57,gravity=6.714})
	if _sound:
		_sound.ui("surprise",.629)


## One of Bobbin's shooting stars visits the table and lights the five
## wicks on its way past, starting at the far end of the row.
func _wish_star(before: float) -> void:
	var lift := smoothstep(1.414,1.897,since)
	var pass_by := clampf((since-RELIGHT)/.372,.0,1.)
	var fall := smoothstep(2.924,3.228,since)
	var gone := smoothstep(3.526,3.783,since)
	star.visible = lift>.005 and gone<.994
	if not star.visible:
		return
	var side := -1. if _from_right else 1.
	var rock := sin((since-1.919)*6.154)
	var crest := 1.126+.072*rock + .143*sin(PI*lift)
	var aim := .361*(1.-pass_by*2.)
	star.position = CAKE_TOP+Vector3(.092+side*lerpf(.105*rock,aim,fall),
			.536+lift*(lerpf(crest,.851+.052*sin(PI*pass_by),fall)-.536)+.282*gone,.314+.107*fall)
	var size := lift*(.274+.038*sin(PI*lift))*(1.-gone)*(1.-.39*fall)
	star.scale = Vector3.ONE*size
	star.rotation = Vector3(-.043+.216*fall,.257-side*(TAU*(1.-lift)+.079*rock),
			side*(.299*rock-.341*fall+gone*3.56))
	if since>=1.821 and before<1.821 or since>=3.122 and before<3.122:
		for actor in _actors:
			actor.look_at_spot(star.global_position,1.348 if since<3. else .62)
	if _effects and since>=3.61 and before<3.61:
		_effects.bursts.spray(Bursts.Kind.STAR,Effects.GOLD,12,star.global_position,Vector3.UP,1.146,1.73,.643,
				{size=.106,spin=6.43,gravity=5.62})
