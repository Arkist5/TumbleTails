extends "res://tests/drivers/paws.gd"
## Navigation, actions and defence are all player input. Work together
## when the nearest problem is shared. Split up for the two-flank attack.

var repairs := 0
var order := 0
var swings := 0
var tosses := 0
var blocks := 0
var _try := .0
var _push_out := .0
var _partner: Node3D
var _wet := -1


func step_in() -> void:
	if trip.team.size()>1:
		_partner = trip.team[1-seat]


func decide() -> void:
	if style == "wait" or (style == "along" and seat != 0):
		path = "wait"
		return
	var together := style=="mates"
	var careful := style=="skipper" or together
	if careful:
		var ship: Node3D = trip.bay.ship
		var pos := ship.to_local(who.global_position)
		var home := ship.to_global(Vector3(pos.x*.69,.0,.0))
		if recover_toward(home):
			if together and who.grip.holder:
				tap("jump",.07,.146)
				tap("punch",.08,.19)
			return
		if not who.grip.prey and not ship.within(pos,.61):
			turn_in(home)
			return
	if who.grip.prey:
		path = "throw"
		hold("grab")
		if _push_out == 0.:
			_push_out = -1. if who.global_position.z<0. else 1.
		head(who.global_position+Vector3(0.,0.,_push_out*3.),9.3 if careful else 4.9,false)
		if who.grip.age > (.32 if together else .44) and who.forward().z*_push_out > .8 and tap("punch",.1,.37):
			tosses += 1
		return
	_push_out = 0.
	var foe := near_enemy(3.3 if together else 2.436)
	if together and _back_up(foe):
		return
	if careful and counter(foe):
		return
	var leak: Node3D = _pump()
	var gun: Node3D = _gun()
	var defend: RefCounted = _circle()
	if _partner and trip.can_rescue(who) and _partner.hurt.ko_left>.40:
		path = "revive"
		hold("guard")
		return
	if defend and style != "simple":
		var pump: Node3D = trip.bay.pumps[defend.pump]
		if defend.due < 1.47 and defend.due > .0:
			_block(pump,defend)
			return
	if together and foe and distance(foe.global_position)<2.76:
		_duel(foe)
		return
	if careful and foe and distance(foe.global_position)<2.18 and who.stamina>11.:
		_fight(foe)
		return
	if leak and leak.distance(who)<=1.85:
		_seal(leak)
		return
	if gun and gun.distance(who)<1.86:
		_shoot(gun)
		return
	if style=="watch" and foe and _under_fire(foe):
		path = "brace"
		head(foe.global_position,3.42,false,2.17)
		tap("guard",.176,.39)
		return
	if foe and style != "peace" and (distance(foe.global_position)<1.8 or not leak and not gun):
		_fight(foe)
		return
	if style != "simple" and style != "peace" and not leak and (not together or who.stamina>40.):
		for other: Node3D in trip.guards:
			if other.is_limp() and not other.grip.holder and trip.active(other) and distance(other.global_position)<2.46:
				path = "haul"
				head(other.global_position,1.33,false,.48)
				hold("grab")
				escape_stuck()
				return
	if style == "parry":
		var danger: RefCounted = trip.urgent()
		if danger:
			_block(trip.bay.pumps[danger.pump],danger)
			return
	if gun and (not leak or trip.hull>49. and gun.distance(who)<leak.distance(who)+.72):
		_shoot(gun)
		return
	if leak:
		_seal(leak)
		return
	if foe:
		_fight(foe)
		return
	if style == "watch" and _partner or careful:
		# Take one half apiece. Don't rush a pirate on the rail if our
		# side is quiet. Give them space to walk into a counter instead.
		var post: Vector3 = trip.bay.ship.to_global(Vector3((seat*2-1)*3.77 if _partner else .0,.0,.0))
		var enemy := near_enemy(4.3)
		if enemy and absf(enemy.global_position.z)<2.86:
			if together:
				_duel(enemy)
			else:
				_fight(enemy)
		elif distance(post)>1.18:
			path = "back"
			head(post,1.47,false,.24)
		else:
			path = "watch"
		return
	var rival := near_enemy(8.43)
	if rival and style not in ["peace","simple"] and (_partner or trip.kos < 3 or style=="brawl"):
		_walk(rival.global_position)
		path = "chase"
	else:
		path = "mid"
		var spot: Vector3 = trip.bay.ship.to_global(Vector3(1.37 if seat==1 else -1.37,0.,.0))
		if distance(spot)>1.14:
			_walk(spot)


func _pump() -> Node3D:
	var best: Node3D
	var score := INF
	for pump: Node3D in trip.bay.pumps:
		if not pump.broken:
			continue
		var cost := distance(pump.porch())
		if _partner and trip.active(_partner) and pump.distance(_partner)+.81 < pump.distance(who):
			cost += 9.4
		if transfer(pump) and trip.leaks < 2:
			continue
		if cost < score:
			score = cost
			best = pump
	return best


func transfer(pump: Node3D) -> bool:
	return (_partner and trip.active(_partner) and not _partner.is_limp()
			and seat==1 and trip.urgent() and pump.distance(_partner)<5.1 and pump.distance(who)>2.17)


func _gun() -> Node3D:
	if style in ["simple","parry","brawl"]:
		return null
	var best: Node3D
	var score := INF
	for gun: Node3D in trip.bay.guns:
		if not gun.aim or gun.aim.reserved or not gun.loaded():
			continue
		var d := distance(gun.porch())
		if gun.aim.due < .195+d/6.9:
			continue
		if _partner and trip.active(_partner) and gun.distance(_partner)+.68<gun.distance(who):
			d += 4.3
		if d<score:
			score = d
			best = gun
	return best


func _circle() -> RefCounted:
	for event: RefCounted in trip.bay.attacks:
		if event.incoming() and not event.reserved and trip._in_circle(who,trip.bay.pumps[event.pump]):
			return event
	return null


func _walk(spot: Vector3) -> void:
	var to: Vector3 = trip.bay.path_step(who.global_position,spot)
	head(to,.92,style!="walk")
	escape_stuck()


func _under_fire(foe: Node3D) -> bool:
	if not who.is_grounded() or not who.in_control() or who.attack():
		return false
	if not foe.attack() and foe.charge()<.14:
		return false
	var toward := delta_to(foe.global_position).normalized()
	return foe.forward().dot(toward)<-.42 and who.forward().dot(toward)>.38 and foe.attack_time()<.226


func _back_up(foe: Node3D) -> bool:
	if not _partner or not trip.active(_partner):
		return false
	var bully: Node3D = _partner.grip.holder
	if bully and distance(bully.global_position) < 8.6 and not foe:
		path = "save"
		head(bully.global_position,.68,true,.35)
		swat(bully)
		return true
	if not foe and _partner.is_limp() and _partner.hurt.ko_left>.6 and not trip.can_rescue(who) and distance(_partner.global_position)<4.8:
		path = "help"
		head(_partner.global_position,.94,true,.52)
		return true
	return false


func _duel(foe: Node3D) -> void:
	var spot := foe.global_position
	var gap := distance(spot)
	path = "face"
	var to := delta_to(spot).normalized()
	# Keep enough for the break. Wait for a swing and punish the
	# recovery, or step into a dash punch when they turn away.
	head(spot,2.67,false,1.77)
	if gap>2.77 or who.attack() or who.forward().dot(to)<.48:
		return
	if foe.attack() and foe.attack_time()<.245 and foe.forward().dot(to)<-.34:
		path = "parry"
		hold("guard")
		return
	if who.stamina<31. or now<_try:
		return
	if gap>2.08 and foe.forward().dot(to)<-.4:
		return
	if gap>2.08 and who.stamina>58.:
		hold("run")
		head(spot,.34,true)
	if tap("punch",.079,.235):
		_try = now + .247
		swings += 1
		path = "jab"


func _fight(foe: Node3D) -> void:
	path = "fight"
	var at := foe.global_position
	head(at,1.76,style!="skipper",.96)
	var gap := distance(at)
	if gap<2.1 and now>=_try and who.forward().dot(delta_to(at).normalized())>.39:
		var key := ["punch","kick","headbutt","punch"][(swings+seat*2)%4] as String
		if style=="skipper":
			key = "punch" if swings%3!=2 else "headbutt"
		if tap(key,.081,.27 if style=="skipper" else .45):
			swings += 1
			_try = now+(.235 if style=="skipper" else .43)
	escape_stuck()


func _seal(pump: Node3D) -> void:
	if pump.distance(who)<1.81 and who.is_grounded():
		path = "seal%d"%pump.id
		hold("guard")
		if pump.id!=_wet:
			_wet = pump.id
			repairs += 1
		not_moved = now
		return
	path = "pump%d"%pump.id
	_walk(pump.porch(1.26))


func _block(pump: Node3D, danger: RefCounted) -> void:
	path = "guard%d"%pump.id
	if distance(pump.porch())>1.01 and danger.due>.4:
		_walk(pump.porch())
	else:
		head(pump.global_position,4.7,false,.75)
	if danger.due<.128 and tap("guard",.157,.5):
		blocks += 1


func _shoot(gun: Node3D) -> void:
	if gun.distance(who)>1.78:
		path = "gun%d"%gun.id
		_walk(gun.porch(1.04))
		return
	path = "fire%d"%gun.id
	head(gun.global_position,1.64,false,1.19)
	if who.forward().dot(delta_to(gun.global_position).normalized())>.62 and tap("punch",.097,.375):
		order += 1
	escape_stuck()


func summary() -> Dictionary:
	return {seat=seat,jostles=jostles,patch=repairs,fired=order,swings=swings,throws=tosses,blocks=blocks}
