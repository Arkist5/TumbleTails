class_name BossSweep
extends BossAct
## One long arm across the table at knee height. Jump it, or stand nearer or further than the painted band.

const HALF := 1.0
const LOW := 0.62
const SPAN := 1.35

var i := 0
var radius := 5.0
var start := 0.0
var end := 0.0
var angle := 0.0
var speed := 0.0
var _middle := Vector3.ZERO
var _tell := 1.1
var _mark: BossMark
var _met: Array[Fighter] = []
var _back := 0
var _long := 1.0


func begin() -> void:
	var target := boss.pick_target()
	_middle = rig.position
	var gap := flat(target.global_position - _middle) if target else Vector3(0, 0, 5)
	radius = clampf(gap.length(), 3.3, 7.6)
	var aim := atan2(gap.x, gap.z)
	aim = clampf(aim, -1.2, 1.2)
	var low := aim
	var high := aim
	while low > aim - SPAN and low > -1.62 and _clear(low - 0.05):
		low -= 0.05
	while high < aim + SPAN and high < 1.62 and _clear(high + 0.05):
		high += 0.05
	if high - low < 1.1:
		# Something stands in the way of a good swing.
		boss.begin(BossSlam.new())
		return
	i = 0 if aim > 0.0 else 1
	if boss.phase == 1 and randf() < 0.35:
		i = 1 - i
	start = high if i == 0 else low
	end = low if i == 0 else high
	_back = 1 if boss.skill == 2 or boss.phase == 3 and boss.skill == 1 else 0
	_wind_up(boss.tell(1.1))


func _clear(a: float) -> bool:
	var at := _middle + Vector3(sin(a), 0, cos(a)) * radius
	return boss.map.block_near(at, 0.75) == &"" and (at.z > -6.3)


func _wind_up(seconds: float) -> void:
	_tell = seconds
	angle = start
	_met.clear()
	_long = maxf(0.5, absf(end - start) * radius / (11.5 * boss.pace))
	speed = (end - start) / _long
	_mark = look.mark()
	_mark.arc(_middle, radius + HALF, radius - HALF, start, end)
	moment(&"boss_tell", _at(start), 0.1)
	rig.squash.kick(-1.0)
	next(0)


func _at(a: float) -> Vector3:
	return _middle + Vector3(sin(a), 0, cos(a)) * radius + Vector3.UP * LOW


func _along(a: float) -> Vector3:
	return Vector3(cos(a), 0, -sin(a)) * signf(end - start)


func tick(delta: float) -> bool:
	match step:
		0:
			var u := since / _tell
			_mark.fill = u * 0.999
			var cock := start - signf(end - start) * 0.22 * smoothstep(0.35, 0.95, u)
			rig.hand(i, _at(cock) + Vector3.UP * 0.5 * (1.0 - smoothstep(0.1, 0.6, u)), _along(cock), Vector3.UP, 2.6, 0.6)
			rig.yaw.goal = start * 0.75
			rig.lean.goal = (_at(start) - _middle).normalized() * -0.16
			rig.squash.goal = -0.1 * smoothstep(0.3, 0.9, u)
			rig.look_at_point = _at(lerpf(start, end, smoothstep(0.0, 1.0, u)))
			if since >= _tell:
				moment(&"boss_sweep", _at(start), 0.3)
				angle = cock
				speed = (end - angle) / _long
				next()
		1:
			var before := angle
			var u := clampf(since / _long, 0.0, 1.0)
			angle += speed * lerpf(0.6, 1.35, smoothstep(0.0, 0.5, u)) * delta
			var over := (end - angle) * signf(speed) <= 0.0
			angle = end if over else angle
			rig.hand_now(i, _at(angle), _along(angle), Vector3.UP, delta)
			rig.yaw.goal = angle * 0.8
			rig.lean.goal = (_at(angle) - _middle).normalized() * 0.22
			rig.look_at_point = _at(angle)
			_mark.fill = 1.0
			_catch(before)
			if step == 1 and over:
				_mark.leave()
				if _back > 0:
					_back -= 1
					var was := start
					start = end
					end = was
					_wind_up(boss.tell(0.95))
				else:
					_flop()
		2:
			return _pant(delta)
	return false


func _catch(before: float) -> void:
	var a := _at(before)
	var b := _at(angle)
	for fighter in boss.crowd():
		if _met.has(fighter):
			continue
		var at := fighter.global_position
		var near := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		if near.distance_to(Vector2(at.x, at.z)) < HALF + 0.12 and at.y < 0.6 and at.y > -0.5:
			if fighter.roll > 0.05 or not boss.can_be_hit(fighter):
				continue
			_met.append(fighter)
			boss.smack(fighter, 9.6, Vector3(near.x, 0.7, near.y), _along(angle) + (at - _middle).normalized() * 0.35)
			if step != 1:
				return
	for prop in boss.arena.props:
		if prop.global_position.distance_to(b) < 1.1 and Grip._who_holds(prop) == null:
			prop.linear_velocity = _along(angle) * 8.0 + Vector3.UP * 3.0


## Out of puff: the glove lies where it ended, palm down, and he hangs his head.
func _flop() -> void:
	next(2)
	var lie := boss.map.clear_spot(_at(end), 1.15)
	_middle = Vector3(lie.x, 0, lie.z)
	rig.mood = &"strain"
	rig.gloves[i].kick(_along(end) * 5.0)
	var parts: Array[StringName] = [&"glove_%d" % i]
	open(parts, 2.3)
	moment(&"boss_pant", rig.head_middle(), 0.1)


func _pant(delta: float) -> bool:
	var breath := sin(since * 9.0)
	rig.hand(i, _middle + Vector3.UP * (0.8 + 0.05 * breath), _along(end) if since < 0.2 else rig.knuckles[i], Vector3.UP, 3.0, 0.35)
	if since > 0.25:
		rig.glove_parts[i].set_solid(true)
	rig.squash.goal = -0.1 + 0.05 * breath
	rig.lean.goal = rig.facing() * 0.24
	rig.look_at_point = rig.glove_at(i)
	left -= delta
	if left <= 0.0 or budget <= 0.0:
		if budget <= 0.0:
			rig.pull_face(&"hurt", 0.7)
		rig.lean.kick(-rig.facing() * 1.6)
		moment(&"boss_pop", rig.glove_at(i), 0.2)
		return true
	return false


func parried(by: Fighter) -> void:
	_mark.leave()
	boss.shout.emit("Perfect block!", by.center() + Vector3.UP * 1.6, Boss.GOLD)
	rig.gloves[i].kick(-_along(angle) * 20.0 + Vector3.UP * 9.0)
	boss.hurt(by, 10.0, rig.glove_at(i), -_along(angle), false)
	if boss.act == self:
		boss.stagger(2.8)


func stop() -> void:
	if _mark:
		_mark.leave()


## Seconds until the glove is here, or INF. Friends jump by it.
func due(at: Vector3) -> float:
	if step > 1:
		return INF
	var gap := flat(at - _middle)
	if absf(gap.length() - radius) > HALF + 0.35:
		return INF
	var a := atan2(gap.x, gap.z)
	var ahead := (a - (angle if step == 1 else start)) / speed
	if ahead < 0.0 or (a - end) * signf(speed) > 0.1:
		return INF
	# It is wide, and by now at full speed.
	ahead = maxf(0.0, ahead / 1.25 - 1.0 / (absf(speed) * radius))
	return ahead + (_tell - since if step == 0 else 0.0)


func threatens(at: Vector3, _ahead: float) -> bool:
	# They jump it instead, unless there is plenty of time to walk out of the band.
	return step == 0 and since < _tell * 0.5 and due(at) < INF
