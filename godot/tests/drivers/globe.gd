extends "res://tests/drivers/paws.gd"
## Honest pad route for the snow globe. Roll, launch, hop, dodge, dig in and
## boop with the same stick and buttons as a player. Styles: full reads every
## sign, late reacts slowly, roll never parries, wait stands still.

var launches := 0
var jumps := 0
var parries := 0
var boops := 0
var _lag := .0
var _move: RefCounted
var _seen := .0
var _choice: Node3D
var _side := 1.


func step_in() -> void:
	_lag = {late=.34,full=.13}.get(style,.18)
	_side = 1. if seat==0 else -1.


func decide() -> void:
	path = "wait"
	if style=="wait" or trip.closing:
		return
	if who.state==who.State.SNARED:
		path = "wriggle"
		tap("jump",.06,.17)
		return
	if who.state!=who.State.ACTIVE:
		return
	var stage: Node3D = trip.stage
	var plan: RefCounted = trip.plan
	var m: RefCounted = plan.move
	var K: Dictionary = m.Kind
	var here := who.global_position.slide(Vector3.UP)
	if m!=_move:
		_move = m
		_seen = now+_lag
	var aware := now>=_seen
	if here.length()>12.2:
		path = "inland"
		head(Vector3.ZERO,.5)
		return
	if trip.can_rescue(who):
		path = "revive"
		hold("guard")
		return
	if aware and stage.lean.length()>.12 and here.length()>7.:
		path = "dig"
		hold("guard")
		return
	if m.kind in [K.LEAP,K.TIP] and plan.clock<m.due and aware:
		var out: Vector3 = here-m.goal
		if out.length()<3.3:
			path = "clear"
			var way := out.normalized() if out.length()>.2 else -(m.goal as Vector3).normalized()
			if (here+way*3.).length()>12.4:
				way = way.rotated(Vector3.UP,1.25)
			head(here+way*4.,.3)
			return
	if m.kind==K.LEAP and plan.clock>=m.due:
		var left: float = (here.distance_to(m.goal)-m.ring_at(plan.clock)-m.RING_DEPTH)/m.speed
		if left>.0 and left<.20 and who.is_grounded():
			jumps += int(tap("jump",.18,.5))
	if m.kind==K.SLIDE and aware and plan.clock<m.due+m.hold:
		var way := ((m.goal-m.start) as Vector3).normalized()
		var off: Vector3 = (here-m.start)-way*(here-m.start).dot(way)
		if off.length()<2.8:
			path = "aside"
			var step := off.normalized() if off.length()>.1 else Vector3.UP.cross(way)
			if (here+step*2.5).length()>12.6:
				step = -step
			head(here+step*3.,.3)
			return
	for ball: Node3D in stage.balls:
		if ball.state==ball.State.LOBBED and ball.mark.visible and ball.goal.distance_to(here)<2.:
			if style=="roll":
				path = "leave"
				head(here+(here-ball.goal).normalized()*3.,.3)
				return
			path = "parry"
			if ball.arriving()<.13:
				parries += int(tap("guard",.2,.5))
			return
	if plan.exposed():
		var nose: Vector3 = stage.flurry.snout().slide(Vector3.UP)
		var out: Vector3 = (nose-plan.here()).normalized()
		var stand := nose+out*.95+Vector3.UP.cross(out)*(.55*_side if trip.team.size()>1 else .0)
		path = "boop"
		if distance(stand)>.5:
			head(stand,.4)
			return
		head(nose,3.,false)
		if who.forward().dot(delta_to(nose).normalized())>.8:
			boops += int(tap("punch",.07,.3))
		return
	_roll(here,plan.here())


func _roll(here: Vector3, yeti: Vector3) -> void:
	if not is_instance_valid(_choice) or _choice.state!=_choice.State.FREE or _choice.hot>.0 or _choice.rider:
		_choice = null
		var best := INF
		for ball: Node3D in trip.stage.balls:
			if ball.state!=ball.State.FREE or ball.hot>.0 or ball.rider:
				continue
			var cost: float = here.distance_to(ball.position)-4.*ball.radius
			if ball.giant():
				cost -= 3.*((ball.position-here) as Vector3).slide(Vector3.UP).normalized().dot((yeti-ball.position).slide(Vector3.UP).normalized())
			for pal in trip.team:
				if pal!=who and pal.global_position.distance_to(ball.position)<2.4:
					cost += 6.
			if cost<best:
				best = cost
				_choice = ball
	if not _choice:
		return
	var at := _choice.position.slide(Vector3.UP)
	var aim := (yeti-at).normalized()
	var ripe: bool = _choice.giant()
	if not ripe:
		aim = (Vector3.UP.cross(at.normalized())*_side-at.normalized()*clampf((at.length()-6.5)*.4,-.8,1.2)).normalized()
	var to := at-here
	path = "launch" if ripe else "roll"
	var lined := to.normalized().dot(aim)
	if lined<.15:
		# Wide enough not to brush it away, then turn in.
		var turn := signf(Vector3.UP.cross(aim).dot(-to))
		head(at+(-aim*.75+Vector3.UP.cross(aim)*(turn if lined<-.3 else turn*.4)).normalized()*(_choice.radius+1.35),.25)
		escape_stuck()
		return
	if to.length()>_choice.radius+.7:
		head(at,.1)
		escape_stuck()
		return
	head(here+aim*4.,.3,not ripe)
	if ripe and who.forward().dot(aim)>.9 and to.normalized().dot(aim)>.75:
		launches += int(tap("punch",.07,.6))


func summary() -> Dictionary:
	return {seat=seat, launches=launches, jumps=jumps, parries=parries, boops=boops, jostles=jostles}
