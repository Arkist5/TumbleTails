class_name BossCharge
extends BossAct
## Turns into a spinning top and shoots across the table. Something solid in the way is what you want.

const HALF := 1.75

var way := Vector3.BACK
var far := 6.0
var into := &"edge"
var _target: Fighter
var _tell := 1.1
var _mark: BossMark
var _met: Array[Fighter] = []
var _from := Vector3.ZERO
var _more := 1
var _speed := 0.0


func begin() -> void:
	_more = [1, 2, 3][boss.skill] - (1 if boss.phase == 3 and boss.skill > 0 else 0)
	_aim()


func _aim() -> void:
	next(0)
	_target = boss.pick_target()
	_tell = boss.tell(1.15)
	_from = rig.position
	way = flat(_target.global_position - _from).normalized() if _target else Vector3.BACK
	_measure()
	_mark = look.mark()
	_mark.lane(_from, way, far + 1.2, HALF)
	moment(&"boss_spin", rig.position + Vector3.UP, 0.15)


func _measure() -> void:
	var ahead := boss.map.way_ahead(_from, way, 1.4)
	far = maxf(ahead.far, 0.6)
	into = ahead.what


func tick(delta: float) -> bool:
	match step:
		0: _wind(delta)
		1: _go(delta)
		2: return _teeter(delta)
	return false


func _arms(reach: float, high: float) -> void:
	for i in 2:
		var k := 1.0 - 2.0 * i
		var out := Basis(Vector3.UP, rig.yaw.at + rig.twirl) * Vector3(k, 0, 0)
		rig.hand(i, rig.position + out * reach + Vector3.UP * high, out, Vector3.UP, 9.0, 0.6)


func _wind(delta: float) -> void:
	var u := since / _tell
	if since < _tell - boss.lock() and _target and boss.can_be_hit(_target):
		var wanted := flat(_target.global_position - _from)
		if wanted.length() > 0.8:
			var turn := way.signed_angle_to(wanted.normalized(), Vector3.UP)
			way = way.rotated(Vector3.UP, clampf(turn, -2.6 * boss.pace * delta, 2.6 * boss.pace * delta))
			_measure()
	_mark.lane(_from, way, far + 1.2, HALF)
	_mark.fill = u
	# Drawn back like a pull-back car, turning faster and faster.
	var back := smoothstep(0.35, 0.95, u) * 0.75
	rig.position = _from - way * back
	rig.twirl += delta * 17.0 * u * u
	rig.whirl = 4.0 + 30.0 * u
	rig.lean.goal = -way * 0.24 * smoothstep(0.3, 0.9, u)
	rig.squash.goal = -0.14 * smoothstep(0.2, 0.9, u)
	rig.look_at_point = _from + way * 6.0 + Vector3.UP
	rig.mood = &"cross" if boss.phase < 3 else &"furious"
	if u > 0.25:
		_arms(lerpf(1.9, 2.3, u), 1.7 - 0.5 * u)
	if since >= _tell:
		_met.clear()
		rig.body_part.set_solid(false)
		rig.key_part.set_solid(false)
		_speed = 4.0
		moment(&"boss_charge", rig.position, 0.4)
		next()


func _go(delta: float) -> void:
	_speed = move_toward(_speed, 14.0 * boss.pace, 60.0 * delta)
	rig.position += way * _speed * delta
	rig.twirl += delta * 21.0
	rig.lean.goal = way * 0.3
	rig.squash.goal = -0.04
	_arms(2.35, 1.0)
	if fmod(age, 0.05) < delta:
		look.bursts.one(Bursts.Kind.PUFF, Effects.DUST[randi() % 3], rig.position + Vector3(randf_range(-1, 1), 0.15, randf_range(-1, 1)), -way * 2.0 + Vector3.UP, 0.5, {size = 0.5, drag = 3.0, growth = 2.0})
	for fighter in boss.crowd():
		var gap := flat(fighter.global_position - rig.position)
		if gap.length() < HALF + 0.35 and fighter.global_position.y < 2.0 and not _met.has(fighter):
			if fighter.roll > 0.05:
				continue
			_met.append(fighter)
			# Aside rather than ahead, or he would run them over twice.
			var side := gap - way * gap.dot(way)
			if boss.smack(fighter, 11.0, rig.position + gap * 0.5 + Vector3.UP, side.normalized() + way * 0.6) and fighter.is_bot:
				pass
			if step != 1:
				return
	for prop in boss.arena.props:
		if flat(prop.global_position - rig.position).length() < 2.0 and Grip._who_holds(prop) == null:
			prop.linear_velocity = way * 9.0 + Vector3.UP * 4.0
	if (rig.position - _from).dot(way) >= far:
		_arrive()


func _arrive() -> void:
	_mark.leave()
	rig.body_part.set_solid(true)
	rig.key_part.set_solid(true)
	_more -= 1
	if into == &"edge":
		next()
		rig.squash.kick(-0.6)
		rig.pull_face(&"amazed", 1.2)
		moment(&"boss_teeter", rig.position, 0.15)
		return
	var at := rig.position + way * 1.3 + Vector3.UP * 1.2
	look.thump(at, 1.5)
	look.burst(at, 2.0)
	rig.squash.kick(-5.0)
	rig.lean.kick(-way * 3.0)
	rig.flinch(-way, 0.8)
	if boss.game and boss.game.tempo:
		boss.game.tempo.hit_stop(0.09)
	moment(&"boss_crash", at, 1.0)
	boss.shout.emit("Crash!", at + Vector3.UP * 2.6, Color.WHITE)
	boss.hurt(null, 3.0, at, -way, false)
	var dizzy := BossDizzy.new()
	dizzy.seconds = 5.2
	dizzy.from = -way
	boss.begin(dizzy)


## Right on the brink, waving both arms.
func _teeter(delta: float) -> bool:
	var u := since / 1.15
	rig.lean.goal = way * 0.42 * sin(minf(u, 1.0) * PI) * (1.0 + 0.25 * sin(since * 21.0))
	rig.twirl = lerp_angle(rig.twirl, 0.0, 1.0 - exp(-6.0 * delta))
	rig.whirl = 6.0
	rig.yaw.goal = rig.yaw.at + angle_difference(rig.yaw.at, atan2(way.x, way.z))
	rig.look_at_point = rig.position + way * 4.0 + Vector3.DOWN * 5.0
	for i in 2:
		var k := 1.0 - 2.0 * i
		var out := Basis(Vector3.UP, rig.yaw.at)
		var a := since * 15.0 * k
		rig.hand(i, rig.position + out * Vector3(2.3 * k, 2.6 + sin(a) * 1.1, cos(a) * 1.1), out * Vector3(k, 0.3, 0), Vector3.UP, 5.0, 0.5)
	rig.position = rig.position.lerp(boss.map.keep_in(rig.position, 2.3), 1.0 - exp(-1.6 * delta * smoothstep(0.5, 1.0, u) * 4.0))
	if u < 1.0:
		return false
	rig.position.y = 0.0
	if _more > 0:
		_aim()
		return false
	var dizzy := BossDizzy.new()
	dizzy.seconds = 3.1
	boss.begin(dizzy)
	return false


func stung() -> void:
	if step == 0:
		boss.stagger(3.6)


func parried(by: Fighter) -> void:
	_mark.leave()
	boss.shout.emit("Perfect block!", by.center() + Vector3.UP * 1.6, Boss.GOLD)
	boss.hurt(by, 12.0, by.center(), -way, false)
	if boss.act == self:
		boss.stagger(4.6)


func stop() -> void:
	if _mark:
		_mark.leave()
	rig.position.y = 0.0


func locked() -> float:
	return since - _tell + boss.lock() if step == 0 else since + boss.lock() if step == 1 else -1.0


func threatens(at: Vector3, _ahead: float) -> bool:
	if step > 1:
		return false
	var a := Vector2(_from.x, _from.z)
	var b := a + Vector2(way.x, way.z) * (far + 1.0)
	return Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), a, b).distance_to(Vector2(at.x, at.z)) < HALF + 0.8
