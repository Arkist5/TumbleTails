class_name PrizeClaw
extends Node3D
## A working three-jaw prize picker. The rails are straight. The winch
## swings out a short way on the cable to reach either edge of the belt.
## Once the ring stops moving, ANY animal still inside can be the prize.

signal locked
signal snatched(who: Fighter)
signal released(who: Fighter, helper: Fighter, escaped: bool)
signal empty

enum Move { CRUISE, MARK, LOCK, DROP, CLOSE, LIFT, TRAVEL, OPEN, RETRACT }
const REACH := 1.32
const OFFSET := .314159
const MAX_X := 14.87
const TOP := 6.23
const HAND := Vector3(0.,2.32,-.075)
const OPEN := .29
const CLOSE := .54
const LIFT := .93

var slot := 0
var rail: Vector3
var hard := false
var action := Move.CRUISE
var trolley: MeshInstance3D
var winch: MeshInstance3D
var cord: MeshInstance3D
var bell: MeshInstance3D
var fingers: Array[MeshInstance3D] = []
var dial: MeshInstance3D
var latch := StrikeTarget.new()

var aim := Vector3.ZERO
var prize: Fighter
var progress := .0
var clock := 0.
var due := .0
var opening := 1.
var _swing := .0
var _span := 1.
var _time := 0.
var _cool := 0.
var _side := 1.
var _azimuth := 0.
var _lift := .0
var _x := .0
var _across := .0
var _from := Vector3.ZERO
var _exit := Vector3.ZERO
var _ready := Vector3.ZERO
var _mark: Fighter
var _touch := Vector3.ZERO
var _shake := 0.
var _window := 0.
var _held := 0.
var _snapped := false


func build(art: Trinkets, station: int) -> void:
	slot = station
	name = "Picker%d"%slot
	rail = Gantry.LINES[slot]
	trolley = art.prop(self,"carriage")
	winch = art.prop(trolley,"winch",Vector3(0.,.755,-.176))
	# Clear an entire foreground picker together. Close enough to grab
	# or rescue a prize, keep all three fingers in sight.
	cord = art.prop(self,"claw_cable")
	bell = art.prop(self,"claw",Vector3.ZERO,.0,1.,false)
	var path := ToyPress.DIR+"picker.gdshader"
	Trinkets.refinish(cord,path,{},{part=2})
	Trinkets.refinish(bell,path,{},{part=0})
	var paint := {}
	for i in 3:
		fingers.append(art.prop(bell,"claw_talon",Vector3.ZERO,.0,1.,false))
		Trinkets.refinish(fingers[i],path,paint,{part=1})
	dial = ToyPress.make_dial(self,REACH,true)
	latch.name = "Release"
	latch.size_disc(1.13,1.27)
	add_child(latch)
	latch.collision_layer = 0
	latch.pressed.connect(_help)
	reset(false)


func reset(difficult: bool) -> void:
	stop()
	clock = 0.
	hard = difficult
	_cool = .49 if slot==0 else 1.14
	_side = 1. if slot==0 else -1.
	_x = -2.4 if slot==0 else 8.7
	_across = 0.
	_swing = 0.
	_azimuth = PI*.33
	opening = .48
	_lift = _high()
	progress = 0.
	aim = Vector3(_x,rail.y-8.56,rail.z)
	_change(Move.CRUISE,1.)
	pose()


func stop() -> void:
	if prize:
		_let_go(null,true,true)
	_mark = null
	latch.enabled = false
	latch.collision_layer = 0
	_cool = INF
	_change(Move.RETRACT,.61)


func _change(next: Move, length: float) -> void:
	action = next
	_time = 0.
	_span = length
	due = length
	_from = Vector3(_x,_lift,_across)
	_swing = opening


func _high() -> float:
	return TOP + (rail.y-8.56)


func marking() -> bool:
	return action in [Move.MARK,Move.LOCK,Move.DROP] or action == Move.CLOSE and not _snapped


func _free(who: Fighter) -> bool:
	return who.state == Fighter.State.ACTIVE and not who.grip.holder and who.safe <= 0. and not who.hand.trap


func _closest(actors: Array[Fighter], close: bool) -> Fighter:
	var best := INF
	var nearest: Fighter
	for actor in actors:
		if not _free(actor):
			continue
		var foot := actor.driver.global_position
		var cost: float
		if close:
			var to := foot-aim
			if absf(to.y)>.76 or actor.roll>.108 or Vector2(to.x,to.z).length()>REACH:
				continue
			cost = to.length()
		else:
			if absf(foot.z-rail.z)>3.25 or absf(foot.x)>15.72 or not actor.is_grounded():
				continue
			cost = absf(foot.x-_x) + .4*absf(foot.z-rail.z) + (1.5 if actor.team else 0.)
		if cost < best:
			nearest = actor
			best = cost
	return nearest


func _predict(who: Fighter) -> Vector3:
	var point := who.driver.global_position + who.velocity().limit_length(5.86) * (.39 if hard else .285)
	point.z = clampf(point.z,rail.z-2.18,rail.z+2.18)
	point.x = clampf(point.x,-MAX_X,MAX_X)
	if slot==1:
		# No target over an empty shaft. The shuttle can carry you out
		# there later, once the fingers have closed.
		var lane := roundf(point.x/12.8)*12.8
		point.x = clampf(point.x,lane-2.56,lane+2.56)
	point.y = FactoryFloor.height(point)
	return point


func _patrol(dt: float, actors: Array[Fighter]) -> void:
	var candidate := _closest(actors,false)
	var x := MAX_X*_side
	if candidate:
		aim = _predict(candidate)
		x = aim.x
	elif absf(_x-x)<.14:
		_side = -_side
	_x = move_toward(_x,x,dt * ((9.7 if hard else 7.64) if candidate else 2.65))
	opening = move_toward(opening,.42+.081*sin(clock*1.6),dt*1.6)
	_lift = move_toward(_lift,_high()+.106*sin(clock*1.78),dt*1.1)
	_across = move_toward(_across,.23*sin(clock+slot),dt*2.2)
	_azimuth += dt*.38
	if _cool<=0. and candidate and absf(aim.x-_x)<.99:
		_mark = candidate
		_change(Move.MARK,.31 if hard else .47)
		locked.emit()


func _catch(who: Fighter) -> void:
	_held = 0.
	_shake = 0.
	progress = 0.
	_touch = who.driver.global_position
	prize = who
	prize.snare()
	_mark_captive(who.seat + 1 if who.team == 0 else 0)
	latch.collision_layer = Layers.TARGET
	latch.enabled = true
	snatched.emit(who)


func _mark_captive(seat: int) -> void:
	bell.set_instance_shader_parameter(&"warn",float(seat))
	cord.set_instance_shader_parameter(&"warn",float(seat))
	for finger in fingers:
		finger.set_instance_shader_parameter(&"warn",float(seat))


## The animal can turn in the cage. Rotate the nearest space between
## fingers toward that player's view, without spinning them a full turn.
func present(yaw: float) -> void:
	var arc := TAU / 3.
	_window = yaw + PI/3.
	_window += arc*roundf((_azimuth-_window)/arc)


func _carry(dt: float) -> void:
	if prize.state != Fighter.State.SNARED:
		_let_go(null,true,true)
		return
	_held += dt
	_shake = maxf(.0,_shake-dt*4.4)
	prize.safe = .2
	if prize.is_tapped(Fighter.JUMP):
		progress += .195 if hard else .255
		_shake = 1.
	if prize.is_held(Fighter.JUMP):
		progress += dt*(.253 if hard else .375)
	progress = minf(1.,progress)
	# Feed the weight into the cage over a quarter second, never teleport
	# the skeleton to the bell. Keep a gap between the three toes for a tail.
	var next := _ready - HAND.rotated(Vector3.UP,prize.facing)
	next.x += .071*sin(_held*35.)*_shake
	var feet := _touch.lerp(next,smoothstep(0.,.274,_held))
	var previous := prize.driver.global_position
	prize.driver.flow = (feet-previous)/maxf(dt,.00001)
	prize.driver.global_position = feet
	prize.facing = lerp_angle(prize.facing,_azimuth-OFFSET,1.-exp(-dt*9.2))
	if progress>=1.:
		_let_go(null,true)


func _help(who: Fighter, _move: StringName, _power: float, _point: Vector3, _way: Vector3) -> void:
	if prize and who != prize and prize.is_ally(who):
		_let_go(who,true)


func _let_go(helper: Fighter, escaped: bool, quiet := false) -> void:
	var who := prize
	prize = null
	_mark_captive(0)
	latch.enabled = false
	latch.collision_layer = 0
	if who and who.state == Fighter.State.SNARED:
		if escaped:
			var flow := who.driver.flow.limit_length(2.1)
			flow.y = 1.7
			who.regain(.23,flow + who.stick() * 2.6)
			who.safe = .51
		else:
			who.hurt.tumble(.62)
			who.body.fling(Vector3.DOWN*3.36,Vector3(1.47,.94,.0))
			who.safe = .15
	_shake = 0.
	_change(Move.OPEN,OPEN)
	if not quiet and who:
		released.emit(who,helper,escaped)


func _route() -> void:
	# The south line delivers to another belt. The north line hovers
	# over a gear shaft. Wriggle free early or steer back in the air.
	var side := 1. if aim.x>=0. else -1.
	var x := 6.4*side
	if slot==0:
		x = 13.7*side if absf(aim.x)>5.28 else 8.7*side
		if absf(x-aim.x)<3.35:
			x = 4.64*side
	_exit = Vector3(x,_high(),.0)
	_change(Move.TRAVEL,maxf(.92,absf(aim.x-x)/6.65))


func advance(dt: float, actors: Array[Fighter]) -> void:
	if action == Move.CRUISE and _cool == INF:
		return
	clock += dt
	_cool -= dt
	_time += dt
	due = maxf(.0,_span-_time)
	var t := 1.-due/_span
	var ease := smoothstep(.0,1.,t)
	match action:
		Move.CRUISE:
			_patrol(dt,actors)
		Move.MARK:
			if _free(_mark):
				var want := _predict(_mark)
				if want.is_finite() and aim.distance_to(want)<3.44:
					aim = want
			_x = move_toward(_x,aim.x,dt*10.)
			_across = move_toward(_across,aim.z-rail.z,dt*7.2)
			opening = lerpf(_swing,1.,ease)
			_azimuth = lerp_angle(_azimuth,_mark.facing+OFFSET,1.-exp(-dt*8.))
			if due <= .0:
				_change(Move.LOCK,.146 if hard else .24)
		Move.LOCK:
			_x = lerpf(_from.x,aim.x,ease)
			_across = lerpf(_from.z,aim.z-rail.z,ease)
			_lift = _high() + .13*ease
			if due<=0.:
				_change(Move.DROP,.304 if hard else .39)
		Move.DROP:
			_lift = lerpf(_from.y,aim.y+HAND.y,ease)
			if due<=0.:
				_snapped = false
				_change(Move.CLOSE,CLOSE)
		Move.CLOSE:
			opening = 1.-smoothstep(.0,.41,t)
			if not _snapped and _time >= .079:
				_snapped = true
				var found := _closest(actors,true)
				if found:
					_catch(found)
				else:
					empty.emit()
			if due<=0.:
				if prize:
					_change(Move.LIFT,LIFT)
				else:
					_change(Move.RETRACT,.74)
		Move.LIFT:
			_lift = lerpf(_from.y,_high(),ease)
			_azimuth += .10*dt
			if due<=0.:
				_route()
		Move.TRAVEL:
			_x = lerpf(_from.x,_exit.x,ease)
			_across = lerpf(_from.z,_exit.z,ease)
			_lift = _high()+.117*sin(t*PI)
			_azimuth += dt*.55
			if due<=0.:
				_let_go(null,false)
		Move.OPEN:
			opening = lerpf(_swing,1.,smoothstep(.0,.7,t))
			if due<=0.:
				_change(Move.RETRACT,.71)
		Move.RETRACT:
			opening = lerpf(_swing,.49,ease)
			_across = lerpf(_from.z,.0,ease)
			_lift = lerpf(_from.y,_high(),ease)
			if due<=0.:
				_mark = null
				if _cool!=INF:
					_cool = 1.14 if hard else 2.2
				_change(Move.CRUISE,1.)
	if prize:
		_azimuth = rotate_toward(_azimuth,_window,dt*2.96)
	pose()
	if prize:
		_carry(dt)


func pose() -> void:
	trolley.position = Vector3(_x,rail.y,rail.z)
	_ready = Vector3(_x,_lift,rail.z+_across)
	bell.position = _ready
	bell.rotation.y = _azimuth + _shake*.058*sin(_held*24.)
	var pivot := _ready+Vector3.UP*.49
	var cable := trolley.position-pivot
	cord.position = pivot
	var spool := Basis(Quaternion(Vector3.UP,cable.normalized()))
	spool.y *= cable.length()
	cord.basis = spool
	winch.rotation.x = (cable.length()-1.82)/.263
	for i in fingers.size():
		var azimuth := Basis(Vector3.UP,TAU*i/3.)
		fingers[i].position = azimuth * Vector3(.0,-.30,.72)
		fingers[i].basis = azimuth * Basis(Vector3.RIGHT, deg_to_rad(-30.*opening))
	dial.visible = marking()
	if dial.visible:
		var phase := 1.-due/_span
		var heat := .48*phase if action == Move.MARK else .48+.18*phase if action == Move.LOCK else .66+.34*phase if action == Move.DROP else 1.
		dial.position = aim + Vector3.UP*.071
		dial.rotation.x = atan(FactoryFloor.RISE/6.4) if slot==1 else 0.
		dial.set_instance_shader_parameter(&"heat",heat)
	if prize:
		latch.position = _ready-Vector3.UP*1.45
