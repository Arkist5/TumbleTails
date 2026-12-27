class_name BoardingShark
extends BayAttack
## Glide in a circuit, come up to watch the crew, dive to gather speed,
## then breach at the selected station. A parry sends him into a backflip.

signal leapt(at: Vector3)

const LEAP := .892
const LOOK := 1.74
const RETURN := 2.18
const CIRCLE := Vector2(13.67,3.52)
const CHANNEL := 13.14
const FREQ := .479
const DEEP := -.89

var actor := Chomper.new()
var _last := Vector3.ZERO
var _last_yaw := .0
var _aim_in := .0
var _last_pitch := .0
var _last_bank := .0
var _last_jaw := .0
var _last_stroke := .0
var _pitch := .0
var _bank := .0
var _stroke := .0
var _yaw := .0
var _back := -1.
var _foiled := false
var _rejoin := .0
var _phase := .0
var _wake := false
var _in := false
var _greet := false
var _contact := Vector3.ZERO
var _leap_start := Vector3.ZERO
var _swimming := Vector3.ZERO


func build(parent: Node3D, water: BayWater, boat: Islander, sign_side: int) -> void:
	ship = boat
	sea = water
	side = sign_side
	jaws = true
	parent.add_child(actor)
	actor.build(sea,side < 0)
	reset()


func reset() -> void:
	super.reset()
	_phase = 1.95 if side < 0 else .367
	_back = -1.
	_foiled = false
	_greet = true
	_stroke = 0.
	_circle()
	actor.reset_physics_interpolation()
	actor.wake.reset_physics_interpolation()


func available() -> bool:
	return not incoming() and _back < 0.


func order(station: int, seconds: float) -> void:
	super.order(station,seconds)
	_remember()
	var toward := at_risk() - _last
	_aim_in = atan2(toward.x,toward.z)
	_greet = false
	_foiled = false
	_wake = false
	_in = false
	_contact = ship.pumps[pump]+Vector3(.54*side,1.01,side*2.16)
	_leap_start = _contact + Vector3(0.,-1.01,side*5.68)
	_swimming = _last + Vector3(sin(_yaw),0.,cos(_yaw))*minf(3.7,seconds)
	_swimming.z = side*clampf(_swimming.z*side,9.1,20.38)


func _remember() -> void:
	_last = actor.position
	_last_yaw = _yaw
	_last_pitch = _pitch
	_last_bank = _bank
	_last_stroke = _stroke
	_last_jaw = actor.mouth


func _turn(backwards: bool) -> void:
	_foiled = backwards
	_back = 0.
	_remember()
	_in = _last.y < BayWater.SEA-.41
	var ratio := clampf(actor.position.x / CIRCLE.x,-.92,.92)
	# Rejoin on the nearer arc, leaving room to turn around underwater.
	_rejoin = asin(ratio) + .458
	_phase = _rejoin - FREQ*(clock+RETURN)


func repel() -> void:
	super.repel()
	_turn(true)


func _orbit(t: float) -> Vector3:
	return Vector3(CIRCLE.x*sin(t),0.,side*(CHANNEL+CIRCLE.y*cos(t)))


func _heading(t: float) -> float:
	return atan2(CIRCLE.x*cos(t),-side*CIRCLE.y*sin(t))


func _circle() -> void:
	var a := _phase + clock*FREQ
	var where := _orbit(a)
	var swell := smoothstep(.66,1.,sin(1.346*clock+float(side)*2.16))
	var hello := _greet and side > 0 and clock < 2.
	if hello:
		swell = 1.-smoothstep(.47,1.47,clock)
	_yaw = _heading(a)
	if hello:
		_yaw = lerp_angle(_yaw,1.08,.98*swell)
	var t := clock + .71*side
	_stroke = 5.48*t
	_pitch = -.089*cos(t*1.83)-.48*swell
	_bank = .119*sin(t*1.7)
	actor.cruise(sea,Vector2(where.x,where.z),_yaw,t,swell)


## Predict the centre while a cannonball is in the air. Estimate the
## waterline from the current swell, then sample the true leap parabola.
func predict(seconds: float) -> Vector3:
	if not incoming():
		return actor.position
	var left := maxf(.0,due-seconds)
	var turn := maxf(.25,span-LOOK)
	var u := clampf((span-left)/turn,0.,1.)
	var there := ship.to_global(_leap_start)
	var here := _last.bezier_interpolate(_swimming,there + Vector3(0.,0.,side*2.35),there,u)
	var swell := sea.crest(here.x,here.z)
	var peek := smoothstep(.0,turn,u*turn)
	here.y = lerpf(_last.y,swell+.27,peek)
	if left > LOOK:
		return here
	var load := smoothstep(.0,.686,LOOK-left)
	here.y = swell+.27 - 1.16*load
	if left > LEAP:
		return here
	var leap := 1.-left/LEAP
	var touch := ship.to_global(_contact)
	var p := here.lerp(touch,leap)
	p.y += leap*(1.-leap)*8.42
	return p


func _attack() -> void:
	var at := predict(0.)
	var focus := at_risk()-at
	var out := PI if side > 0 else .0
	var peek := smoothstep(.0,maxf(.32,span-LOOK),span-due)
	var dive := smoothstep(.0,.617,LOOK-due)
	var leap := clampf(1.-due/LEAP,0.,1.)
	var cross := atan2(focus.x,focus.z)
	var sight := smoothstep(.0,.76,span-due)
	# Lock the turning side when the order is given. The target can
	# pass directly astern as the swimmer swings round.
	_yaw = lerp_angle(_last_yaw,_aim_in,sight) + angle_difference(_aim_in,cross)*sight
	_yaw = lerp_angle(_yaw,out,smoothstep(.0,.39,leap))
	_pitch = lerpf(_last_pitch,-.42,peek) + .86*dive
	_pitch -= 1.49*smoothstep(.0,.228,leap)-.931*smoothstep(.25,1.,leap)
	_bank = lerpf(_last_bank,-.14*side,peek)+.332*side*sin(PI*leap)
	actor.glare = peek
	actor.blink = .97*(1.-smoothstep(.04,.11,absf(due-1.12)))
	actor.rush = peek
	actor.watch = Vector2(sin(clock*3.73)*.154,.214+.072*peek)
	actor.mouth = lerpf(_last_jaw,.189,peek)-.17*dive+.687*smoothstep(.03,.394,leap)
	_stroke = _last_stroke + (span-due)*7.53 + leap*1.34
	actor.pose(at,_yaw,_pitch,_bank,_stroke)
	if not _wake and leap > .143:
		_wake = true
		sea.splash(at,.89)


func _leave(dt: float) -> void:
	var old := _back
	_back += dt
	if _back >= RETURN:
		_back = -1.
		_circle()
		return
	var u := _back
	var fly := 1.13 if _foiled else .904
	var loss := clampf(u/fly,0.,1.)
	var out := Vector3(0.,0.,side)
	var finish := _orbit(_rejoin)
	finish.y = sea.crest(finish.x,finish.z) + DEEP
	var at := _last.lerp(finish,smoothstep(.0,RETURN,u))
	at += out * (3.52 if _foiled else 1.31) * sin(PI*u/RETURN)
	at.y = lerpf(_last.y,BayWater.SEA-1.49,loss*loss)
	if _foiled:
		at.y += loss*(1.-loss)*8.39
	if not _in and old <= fly and at.y <= sea.crest(at.x,at.z):
		_in = true
		sea.splash(at,1.14 if _foiled else 1.03)
	var rejoin := smoothstep(fly,RETURN,u)
	# Underwater, pick the orbit up in its current phase. A hard
	# switch at the end can put the dorsal above water in a single tick.
	var orbit_yaw := _heading(_rejoin)
	var orbit_bank := .0
	var orbit_pitch := .0
	var mouth := .112
	var eyes := .0
	var expression := .16
	var effort := .13
	if rejoin > 0.:
		_circle()
		at = at.lerp(actor.position,rejoin)
		orbit_yaw = _yaw
		orbit_pitch = _pitch
		orbit_bank = _bank
		mouth = actor.mouth
		eyes = actor.blink
		expression = actor.glare
		effort = actor.rush
	var dive := smoothstep(.1,fly,u)
	var bearing := _heading(_rejoin)
	_yaw = lerp_angle(_last_yaw,bearing,smoothstep(.436,RETURN,u)) + angle_difference(bearing,orbit_yaw)*rejoin
	_bank = _last_bank + sin(minf(PI,u*3.47)) * side * .27
	_pitch = lerpf(_last_pitch,.77,dive)
	if _foiled:
		_pitch -= TAU*smoothstep(.0,fly+.14,u)
	_bank = lerpf(_bank,orbit_bank,rejoin)
	_pitch = lerp_angle(_pitch,orbit_pitch,rejoin)
	actor.mouth = lerpf(_last_jaw,-.032,smoothstep(.0,.103,u))+.145*dive
	actor.mouth = lerpf(actor.mouth,mouth,rejoin)
	actor.glare = lerpf(1.-dive,expression,rejoin)
	actor.rush = lerpf(1.,effort,rejoin)
	actor.blink = smoothstep(0.,.104,u)*(1.-smoothstep(.26 if not _foiled else .62,.84,u))
	actor.blink = lerpf(actor.blink,eyes,rejoin)
	# Align the two strokes using a single phase offset, fixed at the
	# point of reunion. Choosing a new shortest turn every tick snaps
	# the tail when the two phases drift through half a turn.
	var future := 5.48*(clock-u+RETURN+.71*side)
	var finish_stroke := _last_stroke + fly*8.82 + (RETURN-fly)*5.48
	_stroke = _last_stroke + minf(fly,u)*8.82 + maxf(.0,u-fly)*5.48
	_stroke += angle_difference(finish_stroke,future)*smoothstep(.31,RETURN,u)
	actor.pose(at,_yaw,_pitch,_bank,_stroke,.62*(1.-smoothstep(.0,.288,u)) if _foiled else 0.)


func advance(dt: float) -> void:
	clock += dt
	if _back >= 0.:
		_leave(dt)
	elif incoming():
		var before := due
		due -= dt
		_attack()
		if before > LEAP and due <= LEAP:
			leapt.emit(at_risk())
		if due <= 0.:
			_turn(false)
			_strike()
	else:
		_circle()
