extends "res://tests/drivers/paws.gd"
## Run for the lamps or take a detour to try each optional jump. Stay
## within player controls, whether timing a hit or saving a claw victim.

var box := -1
var hits := 0
var wriggles := 0
var jumped := 0
var swings := 0
var _lane := .0
var windups := 0
var _charging := -1
var _since := .0


func decide() -> void:
	if style == "wait":
		path = "wait"
		return
	if who.state == who.State.SNARED:
		path = "wiggle"
		if style!="save" and tap("jump",.08,.196):
			wriggles += 1
		return
	if who.state == who.State.HANGING:
		path = "ledge"
		tap("jump",.12,.33)
		return
	if who.state != who.State.ACTIVE:
		_charging = -1
		path = "hit"
		return
	if style == "wiggle":
		path = "rest"
		return
	var rescue: Node3D = trip._pal_in_claw(who)
	if rescue:
		path = "free"
		not_moved = now
		_hit(rescue.latch.global_position)
		return
	if style == "save":
		path = "rest"
		return
	if trip.can_rescue(who):
		path = "revive"
		hold("guard")
		return
	if style in ["stars","pair","boxes","charge","fast"] and who.is_grounded():
		var wool: Node3D = trip.works.presses[0].wool
		if wool.eta(who)<.32 and spring():
			jumped += 1
	if _charging>=0 and _wind_up(trip.works.presses[_charging]):
		return
	if box>=0:
		_bonus(trip.works.parcels[box])
		return
	var press: Node3D
	for part: Node3D in trip.works.presses:
		if part.distance(who)<2.82 and part.dangerous(.76) and style!="simple":
			if not (part.lamps==2 and part.ready_for(who) and part.distance(who)<1.87 and part.due>.28):
				_evade(part)
				return
	if style in ["stars","boxes","charge"]:
		var item := _prize()
		if item:
			box = item.slot
			_lane = -1. if seat else 1.
			_bonus(item)
			return
	if style == "pair":
		for other: Node3D in trip.works.presses:
			if not other.stopped():
				press = other
				break
	else:
		press = trip.nearest(who.global_position)
	if not press:
		path = "done"
		return
	if style in ["charge","fast"] and _wind_up(press):
		return
	if style!="simple" and _guard(press):
		return
	_machine(press)


## The initial jab has to fall short. Let momentum carry the player
## to the edge of the switch while the fist is drawn back.
func _wind_up(press: Node3D) -> bool:
	var spot := press.global_position
	var gap := distance(spot)
	if not press.ready_for(who) or press.lamps>=2 or who.flinch>0. or press.dangerous(.56):
		_charging = -1
		return false
	if _charging<0:
		if press.alert() or gap>4.18 or gap<2.32 or who.stamina<34. or not who.is_grounded() or near_enemy(2.25):
			return false
		_charging = press.slot
		_since = now
	path = "wind%d"%press.slot
	var tight: bool = who.charge()>=1. and gap<1.72
	if tight or now-_since>1.35:
		_charging = -1
		if tight:
			windups += 1
	else:
		hold("punch")
	if gap>1.11:
		head(spot,.59,false,1.03)
	return true


func _prize() -> Node3D:
	var at := who.global_position
	for box_id in [seat,2,1-seat]:
		var item: Node3D = trip.works.parcels[box_id]
		if item.broken or (trip.team.size()>1 and ((box_id==2 and seat==1) or box_id==1-seat)):
			continue
		var other_live := false
		for part: Node3D in trip.works.presses:
			if part.slot!=item.slot and not part.stopped():
				other_live = true
		var reach := 9.7 if trip.team.size()==1 else 6.
		if box_id==seat or not other_live or style=="boxes" or item.global_position.distance_to(at)<reach:
			return item
	return null


func _guard(press: Node3D) -> bool:
	var foe := near_enemy(1.84)
	if not foe or (press.ready_for(who) and press.distance(who) < 2.5):
		return false
	path = "fight"
	if press.distance(who)<3.37 and press.dangerous(1.44):
		_evade(press)
		return true
	head(foe.global_position,2.2,false,.77)
	if who.forward().dot(delta_to(foe.global_position).normalized()) > .39:
		var which: String = ["punch","kick","punch","headbutt"][swings%4]
		if tap(which,.095,.41):
			swings += 1
	escape_stuck()
	return true


func _evade(press: Node3D) -> void:
	path = "out%d"%press.slot
	var way := delta_to(press.global_position)
	var direction := -way.normalized()
	if way.length()<.08:
		direction = -who.forward()
	var landing := press.global_position+direction*3.85
	if not trip.works.is_safe(landing,.0):
		var side := direction.cross(Vector3.UP)
		for d: float in [1.,-1.]:
			var diverted := press.global_position+(direction+side*d).normalized()*3.87
			if trip.works.is_safe(diverted,.0):
				landing = diverted
				break
	head(landing,.64,true,.15)
	escape_stuck()


func _machine(press: Node3D) -> void:
	var at := press.global_position
	var gap := distance(at)
	if style!="simple" and gap<4.45 and (not press.ready_for(who) or press.alert() and not (press.lamps==2 and press.due>.47)):
		if gap<3.03:
			_evade(press)
		else:
			path = "wait%d"%press.slot
			aim = at
			if who.forward().dot(delta_to(at).normalized())<.71:
				head(at,9.,false,2.9)
		return
	if gap<2.7:
		path = "switch%d"%press.slot
		_hit(at)
	else:
		path = "run%d"%press.slot
		_go(at)


func _go(to: Vector3) -> void:
	var step: Vector3 = trip.works.path_step(who.global_position,to)
	head(step,.94,true,.06)
	escape_stuck()


func _hit(to: Vector3) -> void:
	var gap := distance(to)
	head(to,1.34,false,.69)
	if gap<1.88 and who.forward().dot(delta_to(to).normalized())>.54 and tap("punch",.094,.322):
		hits += 1
	escape_stuck()


func _bonus(parcel: Node3D) -> void:
	var out: Vector3 = [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD][box]
	var cross := Vector3.RIGHT if box==2 else Vector3.BACK
	var edge := 12.8 if box==2 else 16.
	var p := who.global_position
	var along := p.dot(out)
	var centre := parcel.global_position
	var launch := centre*(Vector3.ONE-out.abs())+out*(edge-1.13)+cross*_lane*1.93
	launch.y = centre.y-1.485
	var slot := box
	if parcel.broken:
		if along<edge-.3:
			box = -1
			path = "back"
			return
		path = "leave%d"%box
		head(launch,.1,true,.05)
		if who.is_grounded() and along < edge+2.86 and spring():
			jumped += 1
		escape_stuck()
		return
	if along>edge+1.31:
		path = "gift%d"%box
		_hit(centre)
		return
	path = "jump%d"%slot
	if along<edge-2.05 or absf((p-launch).dot(cross))>1.61:
		if along<edge-1.97 and along>edge-6.93 and absf((p-launch).dot(cross))>1.61:
			launch -= out*2.3
		_go(launch)
		return
	head(centre+cross*_lane*.63,.21,true)
	if who.is_grounded() and along>edge-1.48 and spring():
		jumped += 1
	escape_stuck()


func summary() -> Dictionary:
	return {seat=seat, jostles=jostles, hits=hits, jumps=jumped, swings=swings, wriggles=wriggles, full=windups}
