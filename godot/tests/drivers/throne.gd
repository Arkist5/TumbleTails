extends "res://tests/drivers/paws.gd"
## Honest pad routes. Read the signs and try a tap, charged punch,
## dropkick or well-timed guard. The pilot never calls a game action.

var strikes := 0
var jumped := 0
var caught := 0
var urge := .0
var _dash := Vector3.ZERO
var _dash_until := .0
var _charge := -INF
var _last: RefCounted
var _wait := .0
var _offset := .0
var _saw := .0
var _step := 0
var _right := 1.
var _waits := false
var _observe := .0
var _steer := Vector2.ZERO


func step_in() -> void:
	_waits = style in ["read","late"]
	_right = 1. if seat>0 else -1.
	if _waits:
		_offset = randf_range(.0,7.3)+seat*2.17


func decide() -> void:
	# One additional pass approximates infrequent stick corrections and
	# an extra reaction delay. It cannot read the controller every frame.
	if style=="late" and now<_observe:
		next = _steer
		return
	_offer()
	_steer = next
	_observe = now+.094


func _offer() -> void:
	if style in ["wait","dummy"] or trip.closing:
		path = "wait"
		return
	if who.state==who.State.HANGING:
		path = "ledge"
		tap("jump",.13,.33)
		return
	if who.state!=who.State.ACTIVE:
		path = "bonk"
		_charge = -INF
		return
	var plan: RefCounted = trip.plan
	var m: RefCounted = plan.cue
	var d: Node3D = trip.stage.court
	var here := who.global_position.slide(Vector3.UP)
	if m!=_last:
		_last = m
		_step += 1
		_saw = now
		# Deliberately react to prompts late and vary the timing
		# between players. A sensitivity test, not a human benchmark.
		if _waits:
			_wait = (.439 if style=="late" else .352)+.119*sin(_step*5.741+_offset)
		_dash_until = .0
	if not d.present(here,1.47) and here.length()>=4.2:
		_go(here.normalized()*(3.41 if here.length()<10.45 else 7.241),"leave")
		return
	if trip.can_rescue(who) and style!="race":
		path = "revive"
		hold("guard")
		return
	if style=="spread" and now<2.46:
		_go(Vector3(_right*9.73,0.,5.82),"split")
		return
	var K: Dictionary = m.Kind
	var till: float = m.due-plan.clock
	var cautious := style!="simple"
	if m.kind==K.BOW:
		var centre := m.goal as Vector3
		var away := centre.normalized()
		var across := Vector3.UP.cross(away)
		var offset := .0 if trip.team.size()==1 else .54*_right
		var line := centre + Vector3.UP*.98
		var point := centre+away*1.43+across*offset
		if _waits and till>-.14-_wait:
			if _route(_rest(),"read",.64):
				return
			_face(centre)
			return
		if style=="charge" and till>.271:
			point += away*1.44
		if till>-.074:
			if _route(point,"line",.239):
				return
			_face(centre)
			if style=="charge" and till<.418 and _charge<now-1.5:
				_charge = now
				tap("punch",.681,1.15)
			return
		if style=="charge" and now-_charge<.811:
			path = "haymaker"
			head(centre,.0,false)
			return
		if style=="kick" and until_kick(till,centre):
			return
		if distance(line)>2.12:
			_route(point,"heart",.061)
			return
		path = "hit"
		_face(centre,.46 if distance(centre)<1.45 else 1.)
		if plan.exposed() and who.forward().dot(delta_to(line).normalized())>.59:
			if tap("punch",.073,.329+.456*_wait if _waits else .386):
				strikes += 1
		return
	if not cautious:
		_route(Vector3(1.38*_right,.0,6.16),"straight",.46)
		return
	var hop: float = trip._hop(who)
	if hop > -.07 and hop<(.32 if not _waits else .593-_wait) and who.is_grounded() and style!="guard":
		if spring():
			jumped += 1
			urge = now+.61
	if urge>now:
		path = "jump"
		return
	if _dash_until>now and distance(_dash)>.192:
		head(_dash,.61,true,.093)
		path = "dodge"
		return
	if m.kind==K.SLAM and till>.0:
		var g := m.goal as Vector3
		if distance(g)<2.6:
			if now-_saw<_wait+.128 and _waits:
				_face(Vector3.ZERO)
				return
			if style=="guard":
				_guard(till)
				return
			_evade(g,till)
			return
	if m.kind==K.SHOWER:
		var wish: Node3D = trip.hits.incoming(who,2.)
		if wish:
			var left: float = wish.arriving(wish.age)
			if _waits:
				_face(Vector3.ZERO)
				path = "catch"
				var reaction := _wait+.062*sin((wish.index+seat)*2.448+_offset)
				if left<.47-reaction and tap("guard",.287,.569):
					caught += 1
				return
			if style in ["guard","full","stars","charge","race","kick"]:
				_guard(left)
			else:
				_evade(wish.target,left)
			return
	if m.kind in [K.SWEEP,K.ROAR] and hop<.635 and hop>-.01:
		if style=="guard":
			_guard(hop)
		else:
			path = "poise"
		return
	if m.kind==K.TEAR and now-_saw<.415:
		_face(Vector3.ZERO)
		path = "watch"
		return
	var best := _rest()
	if not _route(best,"home",.414):
		_face(Vector3.ZERO)
		path = "watch"


func _guard(left: float) -> void:
	path = "guard"
	_face(Vector3.ZERO)
	if left<.128:
		if tap("guard",.177,.445):
			caught += 1


func _rest() -> Vector3:
	var d: Node3D = trip.stage.court
	var p := who.global_position.slide(Vector3.UP)
	var lane: int = d.nearest_lane(p)
	var front: Vector3 = d.drawers[lane].out
	var pair := .17 if trip.team.size()>1 else .0
	if style=="spread":
		lane = d.nearest_lane(Vector3(_right*1.3,.0,1.44))
		front = d.drawers[lane].out
	return front.rotated(Vector3.UP,pair*_right)*6.86


func _face(at: Vector3, walk := .0) -> void:
	aim = at
	var way := delta_to(at).normalized()
	var gain := maxf(walk,.31) if who.forward().dot(way)<.93 else walk
	next = Vector2(way.x,way.z)*gain


func _evade(spot: Vector3, left: float) -> void:
	var here := who.global_position.slide(Vector3.UP)
	var d: Node3D = trip.stage.court
	var grade := -INF
	for i in 16:
		var dir := Vector3.BACK.rotated(Vector3.UP,TAU*i/16.)
		var option := here+2.89*dir
		if not d.safe(option,.97,.67) or not d.safe(here+dir*1.43,.76,.6):
			continue
		var score := minf(3.,option.distance_to(spot))-.281*absf(option.length()-6.81)+.14*dir.x*_right
		for friend in trip.team:
			if friend!=who:
				score -= .52*maxf(.0,2.02-option.distance_to(friend.global_position))
		if score>grade:
			grade = score
			_dash = option
	_dash_until = now+clampf(left+.108,.283,.617)
	head(_dash,.511)
	path = "dodge"


func _go(to: Vector3, label: String) -> void:
	head(to,.53,true,.0)
	path = label
	escape_stuck()


func _route(to: Vector3, label: String, margin: float) -> bool:
	if distance(to)<margin:
		return false
	var point: Vector3 = trip.stage.path_step(who.global_position,to)
	head(point,.681,true,margin*.62 if to==point else .0)
	path = label
	escape_stuck()
	return true


func until_kick(till: float, centre: Vector3) -> bool:
	if till<-.94:
		return false
	path = "kick"
	head(centre,.4,false)
	if who.is_grounded():
		tap("jump",.123,1.22)
	elif till<-.18:
		tap("kick",.096,.847)
	return true


func summary() -> Dictionary:
	return {seat=seat, jostles=jostles, strikes=strikes, jumps=jumped, catches=caught}
