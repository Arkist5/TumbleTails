class_name StampWorks
extends Playset
## Four lanes of toy machinery. Each boss has its own drive train, so
## pushing the switches also opens a quieter route to the next threat.

const DIR := "res://adventure/factory/"
const RISE := FactoryFloor.RISE
const STATIONS := FactoryFloor.PRESSES
const PRIZES := FactoryFloor.BONUSES

var floor_plan := FactoryFloor.new()
var loft := Clockwork.new()
var diagram: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "works.json"))
var belts: Array[ToyBelt] = []
var presses: Array[ToyPress] = []
var parcels: Array[PrizeParcel] = []
var claws: Array[PrizeClaw] = []
var _actors: Array[Fighter] = []
var clock := 0.
var hard := false
var turning := false
var _tread: Dictionary[String, ShaderMaterial] = {}


func _init() -> void:
	title = Trail.STOPS[3].title
	music = &"music_factory"
	ambience = &"amb_works"
	kill_height = -6.8


func build() -> void:
	light(Color("826a9a"),Color("ffd69a"),Color("ffeed5"),Color("ffbc81"),Color("d5dbff"),
			Vector3(-.54,.77,.42),2.31,.52,.86)
	rim.look_at_from_position(Vector3(.32,.48,-.83),Vector3.ZERO)
	environment.fog_depth_begin = 32.
	environment.fog_depth_end = 82.
	environment.fog_light_color = Color("937b96")
	environment.glow_intensity = .55
	sun.directional_shadow_max_distance = 66.
	loft.name = "Workshop"
	add_child(loft)
	loft.build(DIR + "loft",Clockwork.wash(DIR + "loft.gdshader"),Clockwork.wash(DIR + "beams.gdshader"))
	art.load_models(DIR + "works.glb")
	art.load_models(DIR + "stamps.glb")
	_floor()
	for slot in STATIONS.size():
		var press := ToyPress.new()
		add_child(press)
		press.build(art,slot,STATIONS[slot],[.48,-.48,.0][slot])
		presses.append(press)
		var parcel := PrizeParcel.new()
		add_child(parcel)
		parcel.build(art,diagram,slot,PRIZES[slot],[.13,-.13,.0][slot])
		parcels.append(parcel)
	Gantry.new().build(self,presses)
	for line in Gantry.LINES.size():
		var claw := PrizeClaw.new()
		add_child(claw)
		claw.build(art,line)
		claws.append(claw)


func _floor() -> void:
	for id: String in diagram.belt:
		var material := Clockwork.wash(DIR + "chain.gdshader")
		material.set_shader_parameter(&"path_m",diagram.belt[id].path_m)
		_tread[id] = material
	for x: float in FactoryFloor.RAMP_X:
		_tile(Vector3(x,RISE,-9.6), x == 0.)
		_tile(Vector3(x,0.,3.2), x != 0.)
		_belt(2 if x == 0. else (1 if x > 0. else 0),1.89 if x == 0. else 1.67,
				Vector3(x,RISE*.5,-3.2),PI*.5,RISE)
	for side in [-1,1]:
		var station := 0 if side < 0 else 1
		var turn := PI if side < 0 else 0.
		_belt(station,2.41,Vector3(side*9.6,0.,9.6),turn,0.,true)
		_belt(station,2.96,Vector3(side*6.4,0.,3.2),turn)
		_belt(2,2.65,Vector3(side*6.4,RISE,-9.6),PI-turn)
	_tile(Vector3(0.,0.,9.6))
	for prize: Vector3 in PRIZES:
		_tile(prize)


func _tile(at: Vector3, anvil := false) -> void:
	art.prop(self,&"press" if anvil else &"deck",at)
	block(solid, at + Vector3.DOWN*.53, Vector3(6.4,1.06,6.4))


func _belt(station: int, pace: float, at: Vector3, turn: float, rise := .0, wide := false) -> void:
	var belt := ToyBelt.new()
	add_child(belt)
	belt.build(art,diagram,station,pace,at,turn,rise,wide,_tread["belt_long" if wide else "belt_short"])
	belts.append(belt)


func begin_round() -> void:
	clock = 0.
	turning = true
	loft.pose(clock)
	if parent_match:
		_actors = parent_match.fighters
		hard = parent_match.setup.level >= 2
	for press in presses:
		press.reset(hard)
	for parcel in parcels:
		parcel.reset()
	for claw in claws:
		claw.reset(hard)
	for belt in belts:
		belt.reset()
	reset_physics_interpolation()


func end_round() -> void:
	turning = false
	for press in presses:
		press.stop()
	for claw in claws:
		claw.stop()


func _physics_process(dt: float) -> void:
	if parent_match and parent_match.replay and parent_match.replay.is_on():
		return
	clock += dt
	loft.pose(clock)
	for parcel in parcels:
		parcel.advance(dt)
	var running := turning and (not parent_match or parent_match.phase == Match.Phase.FIGHT)
	for press in presses:
		if running or press.stroke == ToyPress.Stroke.STOP:
			press.advance(dt,_actors)
	for claw in claws:
		if running or not turning:
			claw.advance(dt,_actors)
	var boar := presses[ToyPress.Maker.BOAR]
	var flare := boar.revs()
	var rush := smoothstep(.0,.51,boar.surge)
	for belt in belts:
		var linked := hard or belt.owner_press == ToyPress.Maker.BOAR
		belt.advance(dt,running and presses[belt.owner_press].stroke != ToyPress.Stroke.STOP,1.43 if hard else 1.,
				flare if linked else 0.,rush if linked else 0.)


func spawn_points() -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for i in crew_size():
		var at := Vector3((i*2-1)*1.16 if crew_size() > 1 else .0,.09,10.87)
		result.append(stand(at,at+Vector3.FORWARD))
	for p in [Vector3(-14.56,.12,.76),Vector3(14.56,.12,.76),Vector3(1.91,RISE+.12,-7.3)]:
		result.append(stand(p,Vector3(0.,0.,10.)))
	return result


func focus() -> AABB:
	return AABB(Vector3(-16.,0.,-12.8),Vector3(32.,6.4,25.6))


func ground(at: Vector3) -> float:
	return FactoryFloor.height(at)


func is_safe(at: Vector3, ahead := 1.) -> bool:
	if FactoryFloor.height(at,.52) == -INF:
		return false
	for press in presses:
		if press.dangerous(ahead) and (press.position-at).length_squared() < 5.95:
			return false
	return true


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return floor_plan.step(from,to)
