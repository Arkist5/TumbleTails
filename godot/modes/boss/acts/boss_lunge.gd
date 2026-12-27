class_name BossLunge
extends BossAct
## Jack-in-the-box: winds himself down, and his head comes out on its spring. His tusk sticks in the
## table, and there is his nose.

const WIDE := 1.5
const FLY := 0.17

var spot := Vector3.ZERO
var _target: Fighter
var _tell := 1.15
var _mark: BossMark
var _from := Vector3.ZERO
var _way := Vector3.BACK
var _tug := 0.5
var _more := 0
var _click := 0.0


func begin() -> void:
	_more = 1 if boss.skill == 2 else 0
	_aim()


func _aim() -> void:
	next(0)
	_target = boss.pick_target()
	spot = boss.map.keep_in(flat(_target.global_position) if _target else Vector3.ZERO, 0.7)
	spot.y = boss.floor_at(_target.global_position if _target else spot)
	_tell = boss.tell(1.15)
	_mark = look.mark()
	_mark.disc(spot, WIDE)
	rig.key_speed = 14.0
	moment(&"boss_crank", rig.position + Vector3.UP * 2.0, 0.15)


func _rest_place() -> Vector3:
	return spot - _way * 0.55 + Vector3.UP * 0.42


func tick(delta: float) -> bool:
	match step:
		0:
			var u := since / _tell
			if since < _tell - boss.lock() and _target and boss.can_be_hit(_target):
				var goal := _target.global_position + flat(_target.velocity()) * 0.1
				if boss.map.is_floor(goal + Vector3.UP * 0.2):
					spot = spot.move_toward(goal, 5.6 * boss.pace * delta)
					spot.y = boss.floor_at(goal)
				_mark.disc_to(spot)
			_mark.fill = u
			_click -= delta
			if _click <= 0.0:
				_click = lerpf(0.2, 0.08, u)
				rig.squash.kick(-0.7)
			# Down, down, down into himself, shaking.
			rig.squash.goal = -0.42 * smoothstep(0.0, 0.85, u)
			rig.head_out.goal = Vector3.DOWN * 0.9 * smoothstep(0.0, 0.85, u) + Vector3(sin(age * 60.0), 0, cos(age * 47.0)) * 0.05 * u
			rig.look_at_point = spot + Vector3.UP * 0.5
			rig.face(spot)
			rig.mood = &"strain"
			boss.glide(boss.post(_target), 1.6, delta)
			if since >= _tell:
				_way = flat(spot - rig.position).normalized()
				_from = rig.socket() + rig.head_out.at
				rig.squash.goal = 0.12
				rig.squash.kick(6.0)
				rig.key_speed = -30.0
				rig.head_hold = true
				rig.mood = &"furious"
				boss.halt()
				moment(&"boss_boing", rig.position + Vector3.UP * 3.0, 0.4)
				next()
		1:
			var u := clampf(since / FLY, 0.0, 1.0)
			var at := _from.lerp(_rest_place(), u) + Vector3.UP * 1.6 * sin(u * PI)
			_put_head(at, lerpf(0.5, 0.12, u), delta)
			if u >= 1.0:
				_land()
		2:
			_stuck(delta)
		3:
			rig.head_hold = false
			rig.head_out.goal = Vector3.ZERO
			rig.head_out.quick = 1.9
			rig.head_out.damp = 0.16
			if _more > 0 and since > 0.35:
				_more -= 1
				_aim()
				return false
			return since > 0.9
	return false


func _put_head(at: Vector3, bow: float, delta: float) -> void:
	var off := at - rig.socket()
	rig.head_out.speed = (off - rig.head_out.at) / maxf(delta, 0.001) * 0.2
	rig.head_out.at = off
	rig.head_out.goal = off
	_aim_head(bow)


func _aim_head(bow: float) -> void:
	rig.head_hold = true
	rig.head_turn.goal = Vector3(bow, angle_difference(rig.yaw.at + rig.twirl, atan2(_way.x, _way.z)), 0.0)


func _land() -> void:
	next()
	_mark.leave()
	look.thump(spot, 1.05)
	if boss.game and boss.game.tempo:
		boss.game.tempo.hit_stop(0.06)
	moment(&"boss_bite", spot, 0.7)
	for fighter in boss.crowd():
		var gap := fighter.global_position - spot
		var high := gap.y
		gap.y = 0.0
		if gap.length() < WIDE + 0.1 and high > -0.6 and high < 1.6:
			if not boss.smack(fighter, 10.8, spot + Vector3.UP * 0.8, gap if gap.length() > 0.1 else _way) and gap.length() < 1.2 and not fighter.is_limp():
				fighter.driver.flow += (gap.normalized() if gap.length() > 0.05 else _way) * 6.0
	if step != 2 or boss.act != self:
		return
	boss.ring(spot, 3.2, 0.4, 4.6)
	if _more > 0:
		left = 0.3
		return
	var parts: Array[StringName] = [&"head"]
	open(parts, 3.1, 0.27)
	rig.mood = &"amazed"


func _stuck(delta: float) -> void:
	if since > 0.1:
		rig.head_part.set_solid(true)
	rig.head_out.quick = 5.0
	rig.head_out.damp = 0.3
	rig.head_out.goal = _rest_place() - rig.socket()
	_aim_head(0.12)
	rig.squash.goal = 0.0
	rig.look_at_point = spot + _way * 6.0 + Vector3.UP * 0.5
	if since > 0.7:
		rig.mood = &"strain"
	_tug -= delta
	if _tug <= 0.0 and _more == 0:
		_tug = 0.5
		rig.head_turn.kick(Vector3(-2.0, randf_range(-5, 5), randf_range(-6, 6)))
		rig.head_out.kick(-_way * 5.0)
		rig.lean.kick(-_way * 1.2)
		moment(&"boss_tug", spot, 0.1)
	# Pushing at the table with both hands.
	for i in 2:
		var k := 1.0 - 2.0 * i
		var side := _way.cross(Vector3.UP) * -k
		rig.hand(i, rig.position + _way * 2.2 + side * 1.9 + Vector3.UP * 0.9, Vector3.DOWN, -_way, 3.0, 0.4)
	left -= delta
	if left <= 0.0 or _more == 0 and budget <= 0.0:
		close()
		rig.head_part.set_solid(false)
		for i in 2:
			rig.rest_hand(i)
		if budget <= 0.0 and _more == 0:
			rig.pull_face(&"hurt", 0.9)
		rig.mood = &"furious"
		look.burst(spot, 1.0)
		moment(&"boss_pop", spot, 0.35)
		next()


func parried(by: Fighter) -> void:
	_mark.leave()
	boss.shout.emit("Perfect block!", by.center() + Vector3.UP * 1.6, Boss.GOLD)
	boss.hurt(by, 12.0, rig.nose_at(), -_way, false)
	if boss.act == self:
		boss.stagger(3.0)


func stung() -> void:
	if step == 0:
		boss.stagger(3.0)


func stop() -> void:
	if _mark:
		_mark.leave()
	rig.head_hold = false


func locked() -> float:
	return since - _tell + boss.lock() if step == 0 else since + boss.lock() if step == 1 else -1.0


func threatens(at: Vector3, _ahead: float) -> bool:
	return step < 2 and Vector2(at.x - spot.x, at.z - spot.z).length() < WIDE + 0.45
