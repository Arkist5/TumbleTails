class_name DogGun
extends DeckStation
## A strike on a live breech fires at the most urgent threat on this
## side. Lead a swimming shark or a lobbed cannonball. A second shot
## cannot steal an interception the other player already has in flight.

signal discharged(at: Vector3, way: Vector3, who: Fighter)
signal stopped(attack: BayAttack, at: Vector3, who: Fighter)
signal splintered(at: Vector3)

const AXLE := Vector3(.0,1.126,.113)
const MUZZLE := Vector3(.0,.0,1.322)
const RELOAD := 3.45

var turret := Node3D.new()
var barrel: MeshInstance3D
var round_shot := PowderBall.new()
var delay := 0.
var aim: BayAttack
var rival: Dreadfin
var operator: Fighter
var _target: BayAttack
var _start := Vector3.ZERO
var _end := Vector3.ZERO
var _clock := 0.
var _tube := 2
var _range := 0.
var _loft := .0
var _flight := -1.
var _yaw := .0
var _pitch := .0
var _kick := .0
var _demand := Vector2.ZERO


func build(parent: Node3D, art: Trinkets, slot: int, at: Vector3, other: Dreadfin) -> void:
	name = "Gun%d" % slot
	install(slot,at,1.22)
	rival = other
	target.size_box(Vector3(1.31,1.293,1.47),Vector3(0.,.64,.0))
	add_child(turret)
	turret.name = "Carriage"
	art.prop(turret,&"cannon_carriage")
	barrel = art.prop(turret,&"cannon_barrel",AXLE)
	light_on(barrel,"powder light")
	parent.add_child(round_shot)
	round_shot.build(art,true)
	reset()


func reset() -> void:
	operator = null
	delay = .0
	_clock = .0
	_range = .0
	_kick = .0
	_flight = -1.
	_yaw = 0.
	_pitch = -.25
	_target = null
	aim = null
	round_shot.visible = false
	_muzzle()
	mark(Sign.NONE)
	light(Lamp.GOLD,.19)


func loaded() -> bool:
	return delay <= .0 and _flight < 0.


func _solution(attack: BayAttack) -> float:
	var here := to_global(AXLE)
	_tube = rival.tube(here.x)
	var until := .71
	for n in 3:
		_end = attack.predict(until) if attack else rival.gun(_tube)
		until = clampf(_end.distance_to(here)/32.13,.18,.837)
		if attack:
			until = clampf(until,.031,maxf(.031,attack.due-.026))
	_loft = clampf(here.distance_to(_end)*.113,.83,3.21)
	var relative := to_local(_end)-AXLE
	var yaw := clampf(atan2(relative.x,maxf(.1,relative.z)),-.732,.732)
	var pitch := -atan2(relative.y+4.*_loft,Vector2(relative.x,relative.z).length())
	_demand = Vector2(yaw,clampf(pitch,-.55,-.067))
	return until


func cover(threats: Array[BayAttack]) -> void:
	aim = null
	if not loaded():
		return
	for attack in threats:
		if attack.side == side and attack.incoming() and not attack.reserved and attack.due > .117:
			if not aim or attack.due < aim.due:
				aim = attack


func fire(who: Fighter) -> void:
	if not loaded():
		return
	operator = who
	if aim and (aim.reserved or not aim.incoming() or aim.due <= .093):
		aim = null
	_target = aim
	if aim:
		aim.reserved = true
	_range = _solution(aim)
	_flight = 0.
	delay = RELOAD
	_kick = 0.
	_muzzle()
	_start = barrel.to_global(MUZZLE)
	round_shot.fly(_start,barrel.global_basis.z,0.)
	discharged.emit(_start,barrel.global_basis.z,who)
	mark(Sign.NONE)
	aim = null


func _muzzle() -> void:
	turret.rotation.y = _yaw
	barrel.rotation.x = _pitch
	barrel.position = AXLE - barrel.basis.z*_kick


func _in_flight(dt: float) -> void:
	_flight += dt
	var u := minf(1.,_flight/_range)
	var caught := _target and _target.incoming()
	if caught:
		_end = _target.predict(maxf(.0,_range-_flight))
	elif not _target:
		_end = rival.gun(_tube)
	if u < 1.:
		var way := PowderBall.direction(_start,_end,u,_loft)
		round_shot.fly(PowderBall.point(_start,_end,u,_loft),way,_flight)
		return
	round_shot.visible = false
	_flight = -1.
	if caught:
		_target.repel()
		stopped.emit(_target,_end,operator)
	else:
		rival.struck()
		splintered.emit(_end)
	_target = null
	operator = null


func advance(dt: float) -> void:
	_clock += dt
	delay = maxf(.0,delay-dt)
	if _flight >= 0.:
		_in_flight(dt)
	var since := RELOAD - delay
	if loaded() and aim:
		mark(Sign.FIRE,0.,_clock)
		light(Lamp.GOLD,.981+.47*cos(_clock*8.63))
		_solution(aim)
	elif delay > 0.:
		mark(Sign.NONE)
		if since < .173:
			light(Lamp.GOLD,2.4*(1.-since/.173))
		else:
			light(Lamp.DARK,.12)
		if since > .71:
			_demand = Vector2(0.,-.153)
	else:
		mark(Sign.NONE)
		light(Lamp.GOLD,.14)
		_demand = Vector2(.0,-.228)
	_yaw = move_toward(_yaw,_demand.x,dt*3.5)
	_pitch = move_toward(_pitch,_demand.y,dt*2.64)
	_kick = (.069+ .149*sin(minf(PI,since*14.715))) * (1.-smoothstep(.18,.537,since))
	_muzzle()
