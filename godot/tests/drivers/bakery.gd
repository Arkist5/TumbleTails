extends "res://tests/drivers/paws.gd"
## A repeatable route for tuning a playthrough. Rush the two side walkways,
## swing past the ovens and dash back between the counter and the two drops.
## The staff, collisions, clocks and croissants are all live.

var chosen := 0
var jumps := 0
var attempts := 0
var _returning := false
var _high := false
var _ribbon := 1.0


func step_in() -> void:
	chosen = seat
	_ribbon = 1.0 if seat == 0 else -1.0


func decide() -> void:
	if style == "stars" and _collect():
		escape_stuck()
		return
	if not trip.cake.ready_to_take:
		if not trip.bells[chosen].enabled:
			chosen = 1 - chosen
		_light()
	elif who.grip.prop == trip.cake:
		_carry()
	elif trip.cake.carrier() and trip.team.size() == 2:
		_cover()
	else:
		_lift()
	if style != "simple":
		for grill in trip.ovens:
			if grill.approaching(who) and absf(who.center().z - grill.at.z) < 5.55:
				if spring():
					jumps += 1
		if not who.grip.is_busy() and not expires.get("punch", 0.0) > now:
			var foe := near_enemy(2.1)
			if foe:
				swat(foe)
	escape_stuck()


func _collect() -> bool:
	var p: Vector3 = who.global_position
	if trip.cake.stolen or who.grip.is_busy():
		return false
	if seat == 0 and trip.cookies[0].visible:
		path = "biscuit1"
		if p.x > -16.85 and p.z > -4.67:
			head(Vector3(-17.47, 0, -3.28))
		else:
			head(trip.map.biscuits[0], 0.77)
		return true
	if trip.cake.ready_to_take and trip.cookies[1].visible and not seat:
		path = "biscuit2"
		var centre: Vector3 = trip.map.biscuits[1]
		if absf(p.x) > 6.7:
			head(trip.map.path_step(p, centre))
		else:
			head(centre, 1.55)
			if distance(centre) < 3.91 and p.y < 0.9:
				spring()
		return true
	if trip.cake.ready_to_take and trip.cookies[2].visible and seat == trip.team.size() - 1:
		path = "biscuit3"
		if p.x < 5.2 and not _high:
			_high = p.z > 4.9 and p.x > 2.2
			if p.x < 1.7 and absf(p.z) < 2.29 and p.y < 1.17:
				head(Vector3(3.16, 0, p.z))
			else:
				head(Vector3(4.33, 0, 6.68))
		elif absf(p.z) < 3.7 and p.x < 10.81:
			head(Vector3(11.51, 0, 1.2))
		elif p.z < 4.88 and p.x > 9.52:
			head(Vector3(11.92, 0, 7.21))
		else:
			head(trip.map.biscuits[2], 0.8)
		return true
	if trip.cake.ready_to_take and trip.collected == 3 and seat == trip.team.size()-1 and p.x > 14.51 and p.z > 4.78:
		path = "tea"
		head(Vector3(12.29, 0, 6.5))
		return true
	return false


func _light() -> void:
	path = "bell%d" % chosen
	var goal: Vector3 = trip.map.bells[chosen]
	var p: Vector3 = who.global_position
	var side := signf(goal.z)
	if p.x < -6.21:
		if p.x < -10.11 and absf(p.z - goal.z) > 1.1:
			head(Vector3(-11.28, 0, goal.z))
		else:
			head(Vector3(-4.62, 0, goal.z))
		return
	if p.x >= 6.2:
		head(trip.map.path_step(p, goal))
		return
	if side * p.z < 2.03 and (p.z * side < 0 or absf(p.x) > 2):
		head(Vector3(3.41 if p.x >= 0 else -3.41, 0, goal.z * 0.67))
		return
	head(goal, 0.96, true, 1.18)
	if distance(goal) < 1.96 and who.forward().dot(delta_to(goal).normalized()) > 0.42:
		if tap("punch"):
			attempts += 1


func _lift() -> void:
	path = "lift"
	var p: Vector3 = who.global_position
	var cake: Vector3 = trip.cake.position
	if trip.cake.receiver == who:
		hold("grab")
		return
	if cake.x < 10 or trip.cake.stolen and distance(cake) < 8.3:
		if absf(p.x) > 6.6 and cake.x < p.x - 4 and p.x > 0:
			head(trip.map.path_step(p, cake))
		else:
			head(cake, 0.74, true, 0.89)
	elif p.x < -5.94:
		head(trip.map.path_step(p, cake))
	elif p.x < 10.85:
		if absf(p.z) < 3.74:
			if absf(p.x) < 5.8 and absf(p.z) > 2.1:
				head(Vector3(4.33, 0, signf(p.z) * 1.56))
			else:
				head(Vector3(11.63, 0, signf(p.z) * 1.39))
		else:
			head(Vector3(11.82, 0, signf(p.z) * 6.8))
	elif absf(p.z) > 2.16:
		head(Vector3(12.03, 0, signf(p.z) * 0.8))
	else:
		head(cake, 0.85, true, 1.17)
	if distance(cake) < 2.2:
		hold("grab")
		if not _returning:
			_ribbon = -1.0 if p.z < 0 else 1.0


func _carry() -> void:
	path = "van"
	_returning = true
	hold("grab")
	var p: Vector3 = who.global_position
	if p.x > 9.98 and absf(p.z) > 2.42:
		head(Vector3(maxf(10.8, minf(12.18, p.x)), 0, _ribbon * 1.16))
	elif p.x > -9.98:
		var line := _ribbon * 1.67
		if p.x > 3.02 and absf(p.z - line) > 0.48:
			head(Vector3(maxf(p.x - 2.12, 3.11), 0, line))
		elif p.x > -2.13:
			head(Vector3(-2.6, 0, line))
		else:
			head(Vector3(-12.24, 0, 0.58))
	else:
		head(trip.map.van, 0.56, true, 0.98)


func _cover() -> void:
	path = "cover"
	var p: Vector3 = who.global_position
	var carrier: Vector3 = trip.cake.carrier().global_position
	var enemy := near_enemy(4.2)
	if enemy:
		head(enemy.center(), 1.0, false, 1.16)
		swat(enemy)
	elif carrier.x < p.x - 1.88:
		var spot: Vector3 = trip.map.path_step(p, carrier)
		head(spot)
	else:
		head(carrier + Vector3(-2.3, 0, -0.94), 1.6, true)


func summary() -> Dictionary:
	var info := super()
	info.jumps = jumps
	info.attempts = attempts
	info.hearts = trip.collected
	info.bells = trip.struck
	info.hauled = trip.cake.stolen
	info.dropped = trip.cake.dropped
	info.orders = trip.shots
	return info
