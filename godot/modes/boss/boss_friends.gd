class_name BossFriends
extends RefCounted
## What bots do in Boss Bash: hop what sweeps, step out of what falls, help whoever is down, throw
## mice, and join in at a soft spot a little later than a person would.

## How often they get out of the way by level, and how long they look at an opening first.
const WITS: Array[float] = [0.75, 0.86, 0.95]
## Eyes and paws need this long.
const LATE: Array[float] = [0.24, 0.18, 0.14]
const SLOW: Array[float] = [1.1, 0.75, 0.45]

var boss: Boss
var mode: BossMode
var _seen := {}
var _opened := -1
var _open_at := 0.0
var _time := 0.0
var _jump_left := {}
var _flee: Dictionary[Fighter, Vector3] = {}


func _init(of: Boss, in_mode: BossMode) -> void:
	boss = of
	mode = in_mode


func wish(me: Fighter) -> Dictionary:
	var at := me.global_position
	var act := boss.act
	if act is BossSweep and act.threatens(at, 0.0) and _awake(me, act):
		return {spot = _refuge(at), run = true, near = 0.3}
	var hurt := _somebody_down(me)
	if hurt:
		return {spot = hurt.center(), run = true, near = 0.9}
	if me.holding() is RigidBody3D:
		var way := BossAct.flat(boss.rig.position - at)
		if way.length() < 6.5:
			return {spot = at, near = 5.0, press = &"grab", toward = way.normalized()}
		return {spot = boss.rig.position, near = 6.0}
	if act and not act.weak.is_empty() and act.age > 0.0:
		if _opened != boss.openings:
			_opened = boss.openings
			_open_at = _time
		if _time - _open_at > (SLOW[boss.skill] + 0.25 * (me.seat % 3) if me.is_bot else 0.3):
			var how := act.hit_from(at, me.seat)
			if boss.map.is_floor(how.spot + Vector3.UP * 0.2):
				return {spot = how.spot, near = 0.45, run = true, press = [&"punch", &"punch", &"kick"].pick_random(), toward = how.toward}
	for mouse in boss.arena.mice:
		if mouse.state == BossMouse.State.RUN and mouse.global_position.distance_to(at) < 3.0:
			var gap := BossAct.flat(mouse.global_position - at)
			return {spot = mouse.global_position, near = 0.95, press = &"kick", toward = gap.normalized()}
	return {spot = _waiting_place(me), near = 0.9, run = false}


## Does this one notice this blow at all? Decided once for each.
func _awake(me: Fighter, act: BossAct) -> bool:
	var key := [me, act.get_instance_id(), act.step == 0]
	if not _seen.has(key):
		if _seen.size() > 60:
			_seen.clear()
		_seen[key] = randf() < WITS[boss.skill]
	return _seen[key]


func _somebody_down(me: Fighter) -> Fighter:
	for other in boss.crowd():
		if other != me and not other.is_bot and other.state == Fighter.State.KNOCKED_OUT and other.hurt.ko_left > 0.7 and other.center().distance_to(me.center()) < 7.0:
			if not boss.threatens(other.center(), 0.0):
				return other
	return null


func _refuge(at: Vector3) -> Vector3:
	var best := at
	var least := INF
	for ring_: float in [1.6, 2.8, 4.2]:
		for i in 12:
			var spot := at + Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0)) * ring_
			spot.y = 0.0
			if not boss.map.is_floor(spot + Vector3.UP * 0.2) or boss.threatens(spot) or boss.map.keep_in(spot, 0.8).distance_to(spot) > 0.1:
				continue
			var cost := ring_ + randf() * 0.4
			if cost < least:
				least = cost
				best = spot
	return best


## In a loose half circle around him, everybody on their own side.
func _waiting_place(me: Fighter) -> Vector3:
	var turn := (me.seat - (mode.game.fighters.size() - 1) * 0.5) * 0.62 + sin(_time * 0.4 + me.seat * 2.0) * 0.3
	var spot := boss.rig.position + Vector3(sin(turn), 0, cos(turn)) * (5.4 + 0.8 * sin(_time * 0.7 + me.seat))
	return boss.map.clear_spot(spot, 1.0)


## After the bots have thought and before anybody moves: hop, or put up a paw, in the last moment.
func tick(delta: float) -> void:
	_time += delta
	for bot in mode.game.bots:
		var me := bot.me
		if me.is_limp():
			_flee.erase(me)
			continue
		_step_aside(me)
		if _jump_left.get(me, 0.0) > 0.0:
			_jump_left[me] -= delta
			me.intent.jump = true
			continue
		if not me.is_grounded():
			continue
		if _due(me) and _awake(me, boss.act if boss.act else BossAct.new()):
			_jump_left[me] = 0.25


## The mark has stopped: out of it, by the shortest way.
func _step_aside(me: Fighter) -> void:
	var act := boss.act
	var at := me.global_position
	if act == null or act.locked() < LATE[boss.skill] or not act.threatens(at, 0.0) or not _awake(me, act):
		_flee.erase(me)
		return
	if not _flee.has(me):
		_flee[me] = _refuge(at)
	var way := BossAct.flat(_flee[me] - at)
	if way.length() > 0.1:
		way = way.normalized()
		me.intent.move = Vector2(way.x, way.z)
		me.intent.run = true
		me.intent.guard = false


func _due(me: Fighter) -> bool:
	if boss.act is BossSweep:
		var due := (boss.act as BossSweep).due(me.global_position)
		if due > 0.05 and due < 0.2:
			return true
	for wave in boss.rings():
		var reach: float = wave.radius * wave.age / wave.life
		var far: float = BossAct.flat(me.global_position - wave.at).length()
		var ahead: float = (far - reach) / (wave.radius / wave.life)
		if far < wave.radius and ahead > 0.03 and ahead < 0.16:
			return true
	return false
