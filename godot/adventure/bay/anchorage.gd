class_name Anchorage
extends Playset
## The Islander has one real, rideable deck. No camera bob. The horizon,
## distant islands and attacking ship stay steady when a cannon hits.

var sea := BayWater.new()
var ship := Islander.new()
var sharks: Array[BoardingShark] = []
var rivals: Array[Dreadfin] = []
var attacks: Array[BayAttack] = []
var guns: Array[DogGun] = []
var pumps: Array[BilgePump] = []
var clock := 0.0
var storm := 0.0
var flooding := 0.0
var lean := 0.0
var _list := 0.0
var _down := 0.0
var _impact := Vector3.ZERO
var _wave := Vector3.ZERO
var _after := -1.0
var _prev := -1.0
var _adrift := false
var _berth := Transform3D.IDENTITY


func _init() -> void:
	title = Trail.STOPS[2].title
	music = &"music_bay"
	ambience = &"amb_rigging"
	kill_height = BayWater.SEA


func build() -> void:
	light(Color("3686c6"),Color("ffd6a5"),Color("fff2da"),Color("ffd7a6"),Color("c9e2ff"),
			Vector3(-.58,.95,.52),2.26,.53,.66)
	environment.fog_depth_begin = 35.
	environment.fog_depth_end = 140.
	add_child(sea)
	sea.build()
	add_child(ship)
	ship.build(art)
	art.load_models(BayWater.DIR+"privateer.glb")
	for direction in [-1,1]:
		var other := Dreadfin.new()
		add_child(other)
		other.build(art,sea,direction)
		rivals.append(other)
		var volley := Broadside.new()
		volley.build(self,sea,ship,art,other)
		attacks.append(volley)
		var visitor := BoardingShark.new()
		visitor.build(self,sea,ship,direction)
		sharks.append(visitor)
		attacks.append(visitor)
	for slot in ship.guns.size():
		var gun := DogGun.new()
		ship.add_child(gun)
		gun.build(self,art,slot,ship.guns[slot],rivals[slot/2])
		guns.append(gun)
	for slot in ship.pumps.size():
		var pump := BilgePump.new()
		ship.add_child(pump)
		pump.build(art,slot,ship.pumps[slot])
		pumps.append(pump)
	pose(0.,0.,0.,0.)
	_berth = ship.global_transform


func begin_round() -> void:
	sea.clear()
	clock = 0.
	storm = 0.
	flooding = 0.
	lean = 0.
	_after = -1.
	_adrift = false
	_list = 0.
	_down = 0.
	_impact = Vector3.ZERO
	_wave = Vector3.ZERO
	pose(0.,0.,0.,0.)
	for attack in attacks:
		attack.reset()
	for rival in rivals:
		rival.reset(sea)
	for pump in pumps:
		pump.reset()
	for gun in guns:
		gun.reset()
	ship.reset_physics_interpolation()


func end_round() -> void:
	_after = 0.
	# The last sliver can be less than a tenth of a percent. Use the
	# same verdict as the scorekeeper so a rescued boat sails away.
	_adrift = parent_match.lost if parent_match else flooding >= 1.
	for other in rivals:
		other.away = not _adrift


func shove(hit: Vector3, force: float) -> void:
	_impact += Vector3(hit.z*.032,-.53,-hit.x*.011) * force


func _physics_process(dt: float) -> void:
	if parent_match and parent_match.replay and parent_match.replay.is_on():
		return
	clock += dt
	if _after >= 0.:
		_after += dt
		if not _adrift:
			storm = move_toward(storm,0.,dt*.68)
			flooding = move_toward(flooding,0.,dt*.4)
			lean = move_toward(lean,0.,dt)
	_down = lerpf(_down,flooding,1.-exp(-dt*2.3))
	_list = lerpf(_list,lean,1.-exp(-dt*1.73))
	_impact -= (_wave * 29. + _impact * 4.21)*dt
	_wave += _impact*dt
	var plunge := smoothstep(.0,3.1,_after)*2.85 if _adrift else 0.
	pose(clock,storm,_down+plunge,smoothstep(.835,1.69,clock),dt)
	for gun in guns:
		gun.cover(attacks)
		gun.advance(dt)
	for attack in attacks:
		attack.advance(dt)
	for pump in pumps:
		pump.advance(dt,storm)


func pose(at: float, squall: float, flood: float, reef: float, dt := .0) -> void:
	sea.paint_at(at,squall)
	ship.pose(sea,flood*1.06,_list*.061,_wave,reef)
	for other in rivals:
		other.sail(sea,dt)
	_light(squall)


func _process(_dt: float) -> void:
	# A sunny interception looks odd under the last round's storm.
	# Use a recorded channel for the matching key and fill lights.
	if parent_match and parent_match.replay and parent_match.replay.is_on():
		_light(sea.rain_on_tape())


func _light(squall: float) -> void:
	if _prev != squall:
		_prev = squall
		var amber := sin(PI*squall)
		sun.light_color = Color("fff2da").lerp(Color("c5e4ff"),squall).lerp(Color("ffba71"),amber*.75)
		sun.light_energy = 2.26 - .81*squall
		rim.light_color = Color("ffd7a6").lerp(Color("b2dcff"),squall)
		rim.light_energy = .66 + .41*squall
		environment.fog_light_color = Color("ffd6a5").lerp(Color("7e9ccf"),squall)
		environment.ambient_light_color = Color("c9e2ff").lerp(Color("a2bdea"),squall)


func spawn_points() -> Array[Transform3D]:
	# Match asks for starting places before begin_round raises the
	# sunken ship. An opening below sea level silently marks everyone
	# out before the entrance can drop them onto the restored deck.
	# A return during play must still follow the current waves.
	var deck := _berth if _after >= 0. else ship.global_transform
	var points: Array[Transform3D] = []
	for i in crew_size():
		var start := Vector3((i*2-1)*1.11 if crew_size() > 1 else .0,.11,1.11)
		points.append(stand(deck * start,deck * (start+Vector3.FORWARD)))
	for i in [Vector3(-9.85,.73,-1.8),Vector3(10.42,.94,1.6),
			Vector3(8.37,.26,-2.1),Vector3(-8.2,.21,1.25)]:
		points.append(stand(deck * (i as Vector3),Vector3.ZERO))
	return points


func focus() -> AABB:
	return AABB(Vector3(ship.stern,ship.position.y-.24,-5.85),Vector3(ship.bow-ship.stern,4.15,11.7))


func ground(at: Vector3) -> float:
	var point := ship.level(at)
	return ship.to_global(point).y if ship.within(point) else -INF


func is_safe(at: Vector3, _ahead := 1.) -> bool:
	return ship.within(ship.to_local(at),.54)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	# Pick a tangent to the first mast between us and our destination.
	var a := ship.to_local(from)
	var b := ship.to_local(to)
	var toward := Vector2(b.x-a.x,b.z-a.z)
	var distance := toward.length()
	if distance < .5:
		return to
	var dir := toward / distance
	var side := Vector2(-dir.y,dir.x)
	var result := to
	for obstacle in ship.obstructions:
		var v := Vector2(obstacle.x-a.x,obstacle.z-a.z)
		var along := v.dot(dir)
		var across := v.dot(side)
		var width := obstacle.y + .60
		if along <= 0. or along >= distance or absf(across) > width:
			continue
		var tangent := side * ((-1. if across > 0. else 1.) * (width+.47))
		var dest := Vector3(obstacle.x+tangent.x,0.,obstacle.z+tangent.y)
		dest.y = ship.section(dest.x).z
		result = ship.to_global(dest)
		distance = along
	return result
