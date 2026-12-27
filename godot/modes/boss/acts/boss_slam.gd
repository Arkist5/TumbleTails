class_name BossSlam
extends BossAct
## Lifts a fist over somebody and drops it. It sticks in the table: beat the button, or stand on it
## so it stays there longer.

const WIDE := 1.4
const DROP := 0.13
const REACH := 3.3
const STUCK := 2.7
const HELD := 2.6

var i := 0
var spot := Vector3.ZERO
var _target: Fighter
var _tell := 1.0
var _mark: BossMark
var _from := Vector3.ZERO
var _tug := 0.0
var _held := 0.0
var _told := false
## More fists to come before one sticks.
var _more := 0


func begin() -> void:
	if boss.phase == 3 or boss.skill == 2 and boss.openings > 1:
		_more = 1 if boss.skill < 2 or boss.phase < 3 else 2
	_aim(-1)


func _aim(hand: int) -> void:
	_target = boss.pick_target()
	spot = flat(_target.global_position) if _target else Vector3(0, 0, 0)
	spot = boss.map.keep_in(spot, 0.6)
	i = hand if hand >= 0 else (0 if (spot - rig.position).dot(rig.facing().cross(Vector3.UP)) < 0.0 else 1)
	_tell = boss.tell(1.05)
	spot.y = boss.floor_at(_target.global_position if _target else spot)
	_mark = look.mark()
	_mark.disc(spot, WIDE)
	rig.squash.kick(-1.2)
	moment(&"boss_tell", rig.glove_at(i), 0.1)
	next(0)


func tick(delta: float) -> bool:
	match step:
		0: _raise(delta)
		1: _drop(delta)
		2: _stick(delta)
		3: return _let_go(delta)
	return false


func _raise(delta: float) -> void:
	var u := since / _tell
	if since < _tell - boss.lock() and _target and boss.can_be_hit(_target):
		var goal := _target.global_position + flat(_target.velocity()) * 0.1
		if boss.map.is_floor(goal + Vector3.UP * 0.2):
			spot = spot.move_toward(Vector3(goal.x, boss.floor_at(goal), goal.z), 5.6 * boss.pace * delta)
			spot.y = boss.floor_at(goal)
		_mark.disc_to(spot)
	_mark.fill = u
	var locked := smoothstep(_tell - boss.lock(), _tell, since)
	var up := lerpf(2.6, 4.3, smoothstep(0.0, 0.55, u)) + locked * 0.9
	var shake := Vector3(sin(age * 71.0), 0, cos(age * 57.0)) * 0.07 * locked
	# Drawn back a little toward himself first, so the whole arm says where it is going.
	var back := (rig.position - spot).normalized() * lerpf(1.6, 0.0, smoothstep(0.0, 0.8, u))
	rig.hand(i, spot + Vector3.UP * up + back + shake, Vector3.DOWN, Vector3.BACK, 3.2, 0.55)
	rig.look_at_point = spot
	rig.face(spot)
	rig.lean.goal = -rig.facing() * 0.2 * smoothstep(0.1, 0.7, u)
	rig.squash.goal = 0.12 * smoothstep(0.2, 0.9, u)
	boss.glide(boss.post(_target), 2.0, delta)
	if since >= _tell:
		_from = rig.glove_at(i)
		boss.halt()
		rig.lean.goal = rig.facing() * 0.3
		rig.squash.goal = -0.1
		next()


func _drop(delta: float) -> void:
	var u := clampf(since / DROP, 0.0, 1.0)
	var end := spot + Vector3.UP * 0.8
	rig.hand_now(i, _from.lerp(end, u * u), Vector3.DOWN, Vector3.BACK, delta)
	if u >= 1.0:
		_land()


func _land() -> void:
	_mark.leave()
	rig.gloves[i].speed = Vector3.ZERO
	next()
	rig.squash.kick(-2.4)
	rig.lean.kick(rig.facing() * 0.9)
	look.thump(spot, 1.0)
	if boss.game and boss.game.tempo:
		boss.game.tempo.hit_stop(0.05)
	moment(&"boss_slam", spot, 0.75)
	_tug = 0.5
	for fighter in boss.crowd():
		var gap := fighter.global_position - spot
		var high := gap.y
		gap.y = 0.0
		if gap.length() < WIDE + 0.1 and high > -0.6 and high < 1.5:
			if not boss.smack(fighter, 10.6, spot + Vector3.UP * 0.9, gap if gap.length() > 0.1 else rig.facing()) and gap.length() < 1.1 and not fighter.is_limp():
				# Rolled through it, and must not end up inside the glove.
				fighter.driver.flow += (gap.normalized() if gap.length() > 0.05 else Vector3.BACK) * 6.0
	if step != 2:
		return
	boss.ring(spot, REACH, 0.42, 4.6)
	var quick := _more > 0
	rig.mood = &"strain" if not quick else rig.mood
	if quick:
		left = 0.3
	else:
		var parts: Array[StringName] = [&"glove_%d" % i]
		open(parts, STUCK)


func _stick(delta: float) -> void:
	var part := rig.glove_parts[i]
	if since > 0.1:
		part.set_solid(true)
	rig.look_at_point = rig.glove_at(i)
	rig.lean.goal = Vector3.ZERO
	rig.squash.goal = 0.0
	if _more > 0:
		if since > left:
			_more -= 1
			part.set_solid(false)
			rig.rest_hand(i)
			_aim(1 - i)
		return
	var on_top := false
	var by_person := false
	for fighter in boss.crowd():
		var gap := fighter.global_position - rig.glove_at(i)
		if gap.y > 0.55 and Vector2(gap.x, gap.z).length() < 1.0 and not fighter.is_limp():
			on_top = true
			by_person = by_person or not fighter.is_bot
	if on_top and _held < HELD:
		_held += delta
		left += delta * 0.85
		if by_person and not _told and _held > 0.3:
			_told = true
			boss.say("stuck")
			boss.shout.emit("Hold him down!", rig.glove_at(i) + Vector3.UP * 3.6, Color("9df07a"))
	_tug -= delta
	if _tug <= 0.0:
		_tug = 0.34 if on_top else 0.52
		rig.lean.kick(-rig.facing() * 0.9)
		rig.squash.kick(1.3)
		rig.gloves[i].kick(Vector3(randf_range(-2, 2), 3.2, randf_range(-1, 1)))
		look.burst(spot, 0.3)
		moment(&"boss_tug", spot, 0.1)
	rig.hand(i, spot + Vector3.UP * 0.8, Vector3.DOWN, Vector3.BACK, 6.0, 0.3)
	left -= delta
	if left <= 0.0 or budget <= 0.0:
		_pop(budget <= 0.0)


func _pop(sore: bool) -> void:
	close()
	next()
	rig.glove_parts[i].set_solid(false)
	for fighter in boss.crowd():
		var gap := fighter.global_position - rig.glove_at(i)
		if gap.y > 0.4 and Vector2(gap.x, gap.z).length() < 1.2 and not fighter.is_limp():
			fighter.driver.leave_ground()
			fighter.driver.flow = flat(spot - rig.position).normalized() * 3.0 + Vector3.UP * 7.5
	look.burst(spot, 1.0)
	rig.lean.kick(-rig.facing() * 2.4)
	rig.squash.kick(2.0)
	moment(&"boss_pop", spot, 0.35)
	if sore:
		boss.say("button")
		rig.pull_face(&"hurt", 0.8)


## He pulled too hard: nearly over backwards, then blows on his sore knuckles.
func _let_go(_delta: float) -> bool:
	var out := rig.facing()
	var side := out.cross(Vector3.UP) * (1.0 if i == 1 else -1.0)
	if since < 0.35:
		rig.hand(i, rig.position + side * 2.6 - out * 0.8 + Vector3.UP * 4.6, Vector3.UP, -out, 2.6, 0.35)
	else:
		rig.hand(i, rig.position + side * 0.7 + out * 2.2 + Vector3.UP * (3.6 + 0.1 * sin(age * 40.0)), Vector3.UP, out, 3.2, 0.5)
		rig.look_at_point = rig.glove_at(i)
	return since > (1.0 if boss.skill < 2 else 0.7)


func parried(by: Fighter) -> void:
	_mark.leave()
	boss.shout.emit("Perfect block!", by.center() + Vector3.UP * 1.6, Boss.GOLD)
	boss.hurt(by, 10.0, rig.glove_at(i), Vector3.UP, false)
	# That blow may already have ended the phase.
	if boss.act == self:
		boss.stagger(2.8)


func stop() -> void:
	if _mark:
		_mark.leave()


func locked() -> float:
	return since - _tell + boss.lock() if step == 0 else since + boss.lock() if step == 1 else -1.0


func threatens(at: Vector3, _ahead: float) -> bool:
	if step < 2:
		return Vector2(at.x - spot.x, at.z - spot.z).length() < WIDE + 0.45
	return false
