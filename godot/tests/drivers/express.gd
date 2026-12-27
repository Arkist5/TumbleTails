extends "res://tests/drivers/paws.gd"
## P1 is the conductor. P2 tries to stay a step ahead and clear the way.
## "wait" lets the roof fail underneath us. "rush" tests guard pursuit.

var buttons := 0
var swings := 0
var leaps := 0
var tries := 0
var _side := 0.0
var _try_again := 0.0


func decide() -> void:
	if style == "wait" or style == "apart" and seat == 1 and now < 23:
		path = "wait"
		return
	var pos := who.global_position
	var safe := style == "conductor"
	var coach: int = trip.train.car_at(pos.x)
	if safe:
		var roof := Vector3(trip.train.station(coach),.0,.0)
		var home := Vector3(lerpf(pos.x,roof.x,.36),.0,.0)
		if recover_toward(home):
			return
		if absf(pos.z) > 3.02 or absf(pos.z)>2.42 and absf(pos.x-roof.x)>4.07:
			turn_in(home)
			if who.grip.prey and who.grip.age>.38:
				hold("grab")
				if who.forward().z*pos.z > 1.15:
					tap("punch",.096,.4)
			return
	var run: bool = coach <= trip.tail and trip.fuse < 1.67
	if safe and trip.alert and pos.x < trip.train.station(trip.tail)+7.15:
		run = true
	var stamp: Node3D = null
	var foe: Node3D = trip.nearest(who)
	if style in ["stars","apart","walk","conductor"] and seat == 0:
		for item in trip.punches:
			if item.enabled:
				stamp = item
				break
	if who.grip.prey:
		path = "throw"
		if _side == 0.0:
			_side = -1.0 if pos.z < 0.0 else 1.0
		hold("grab")
		if safe:
			head(pos + Vector3(0,0,_side*1.8),6.4,false)
		else:
			head(Vector3(pos.x,0,_side*5.75),4.0,false)
		if who.grip.age > .44 and who.forward().z * _side > .81 and tap("punch", .11, .37):
			tries += 1
		return
	_side = 0.0
	var near := near_enemy(2.74)
	if safe and counter(near):
		return
	# Leave P1 on the back of the train as the link breaks. A second
	# player has to keep the first guard from knocking them off.
	if style == "stunt" and seat == 0 and coach == 0 and trip.tail == 0 and not near:
		path = "takeoff"
		var end: Vector3 = trip.train.cars[0].home + Vector3(4.19,0,0)
		if trip.fuse > .46:
			if distance(end) > .22:
				head(end,1.6,true,.12)
		else:
			head(end + Vector3.RIGHT * 6., .12)
			if who.is_grounded() and pos.x >= end.x - .4 and spring():
				leaps += 1
		return
	if run and coach < 5:
		path = "go"
		_walk(Vector3(trip.train.station(trip.tail+1),0,0))
		if near:
			swat(near)
	elif foe and foe.is_limp() and not foe.grip.holder and distance(foe.center()) < 3.05 and foe.center().y > -.46 and style != "simple" and (not safe or absf(foe.center().z)<3.38):
		path = "grab"
		head(foe.center(), 1.22, false, .46)
		hold("grab")
	elif stamp and absf(stamp.global_position.x - pos.x) < 12.1 and not near:
		path = "ticket"
		_strike(stamp.global_position)
	elif not trip.bell.ready_lamp and style == "rush" and pos.x < 28:
		path = "rush"
		_walk(trip.BUTTON)
	elif foe:
		path = "guard"
		if near:
			foe = near
		var at := foe.global_position
		if safe and (absf(at.z)>3.28 or at.y<-.5):
			if absf(pos.z)>1.78:
				turn_in(Vector3(pos.x,.0,.0))
			elif stamp:
				_strike(stamp.global_position)
			else:
				head(Vector3(at.x,0.,signf(at.z)*1.75),2.28,false,.55)
			return
		var go_left := absf(at.z) > 3.95 or at.y < -1
		if go_left:
			at.z = clampf(at.z, -2.86, 2.86)
			at.x = clampf(at.x, trip.train.station(trip.tail)-4.55,33.5)
		if stamp and pos.x + 2.4 < stamp.global_position.x and at.x - 2.1 > stamp.global_position.x:
			path = "stamp"
			_walk(stamp.global_position)
		elif distance(at) > 3.25:
			_walk(at)
		else:
			_fight(at)
	elif stamp and absf(pos.x - stamp.global_position.x) < 36:
		path = "detour"
		_strike(stamp.global_position)
	else:
		path = "bell"
		_strike(trip.BUTTON)
	if style != "walk":
		escape_stuck()


func _fight(at: Vector3) -> void:
	head(at, 1.6, style!="conductor", .94)
	var gap := distance(at)
	if gap < 2.08 and _try_again < now and who.forward().dot(delta_to(at).normalized()) > .37:
		var choice := ["punch","headbutt","kick","punch"][(swings + seat*2) % 4] as String
		if style=="conductor":
			choice = "kick" if swings%3==2 else "punch"
		if tap(choice, .092, .45):
			swings += 1
			_try_again = now + .42


func _walk(to: Vector3) -> void:
	var pos := who.global_position
	var target: Vector3 = trip.train.path_step(pos,to)
	var on: int = trip.train.car_at(pos.x)
	var dest: int = trip.train.car_at(to.x)
	var gap: float = 5.4 - absf(pos.x - trip.train.station(on))
	if on != dest and style != "walk" and gap < 2.1 and gap > .25 and signf(pos.x-trip.train.station(on)) == signf(to.x-pos.x) and who.is_grounded():
		if absf(pos.z) < 1.19 and style != "simple" and spring():
			leaps += 1
	head(target,.28, style != "walk")


func _strike(target: Vector3) -> void:
	if distance(target) > 3.45:
		_walk(target)
		return
	head(target, 1.46, false, .93)
	if distance(target) < 1.78 and who.forward().dot(delta_to(target).normalized()) > .46:
		if tap("punch", .08, .52):
			buttons += 1


func summary() -> Dictionary:
	var result := super.summary()
	var signals := 0
	var contacts := 0
	for bar in trip.signals:
		signals += bar.swings
		contacts += bar.hits
	result.merge({signals = signals, pad_hits = contacts, buttons = buttons, swings = swings, throws = tries, jumps = leaps, tickets = trip.tickets,
			guards = trip.lost, cars = trip.tail})
	return result
