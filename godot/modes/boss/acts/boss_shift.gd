class_name BossShift
extends BossAct
## A phase is over: he is sent flying back to his toybox, something falls off him, and he gets worse.

const WIDE := 3.4

var _from := Vector3.ZERO
var _mark: BossMark
var _spot := Vector3(0, 0, -1.6)
var _tell := 1.2
var _neck := BossSpring.new(0.0, 1.9, 0.18)


func begin() -> void:
	tough = true
	_from = rig.position
	_neck.put(rig.long_neck)
	if boss.game and boss.game.tempo:
		boss.game.tempo.slow_motion(0.3, 0.5)
	rig.pull_face(&"hurt", 1.1)
	rig.flinch(-rig.facing(), 1.5)
	moment(&"boss_phase", rig.head_middle(), 1.0)
	look.burst(rig.head_middle(), 2.4)
	for mouse in boss.arena.mice:
		if mouse.is_here() and mouse.held_by() == null:
			look.burst(mouse.global_position, 0.6)
			mouse.leave()
	_drop(&"hat" if boss.phase == 1 else &"tusk_R")
	boss.phase += 1
	boss.hp = boss.full


func _drop(which: StringName) -> void:
	look.throw_piece(rig.piece(which), Vector3(randf_range(-3, 3), 8.5, 5.0), Vector3(7, 4, 9))
	rig.lose_piece(which)


func tick(delta: float) -> bool:
	match step:
		0:
			# Bouncing home like a dropped spinning top.
			var u := clampf(age / 0.95, 0.0, 1.0)
			rig.position = _from.lerp(Boss.HOME, smoothstep(0.0, 1.0, u)) + Vector3.UP * absf(sin(u * PI * 2.0)) * lerpf(2.2, 0.4, u)
			rig.twirl += delta * 15.0 * (1.0 - u)
			rig.whirl = 12.0
			if u >= 1.0:
				rig.position = Boss.HOME
				rig.squash.kick(-3.0)
				look.thump(Boss.HOME, 0.8)
				look.temper = 0.45 * (boss.phase - 1)
				moment(&"boss_steam", rig.head_middle(), 0.5)
				boss.say("mad" if boss.phase == 2 else "spring", true)
				next()
		1:
			# Boiling over.
			rig.mood = &"furious"
			rig.twirl = lerp_angle(rig.twirl, 0.0, 1.0 - exp(-8.0 * delta))
			rig.yaw.goal = rig.yaw.at + angle_difference(rig.yaw.at, 0.0)
			rig.look_at_point = Vector3(0, 1, 5)
			rig.squash.goal = 0.16 + 0.05 * sin(age * 50.0)
			rig.key_speed = 16.0
			if fmod(age, 0.06) < delta:
				var side := 1.0 if fmod(age, 0.12) < 0.06 else -1.0
				look.steam(rig.head_middle() + Vector3(side * 0.9, 0.3, 0), Vector3(side * 3.0, 1.6, 0))
			if boss.phase == 3:
				_neck.goal = 1.0
				if since > 0.45 and since - delta <= 0.45:
					_neck.kick(16.0)
					moment(&"boss_boing", rig.head_middle(), 0.4)
			if since > 0.95:
				_mark = look.mark()
				_mark.disc(_spot, WIDE)
				moment(&"boss_tell", rig.head_middle(), 0.2)
				next()
		2:
			var u := since / _tell
			_mark.fill = u
			rig.squash.goal = 0.14 * u
			rig.lean.goal = Vector3(0, 0, -0.3 * smoothstep(0.1, 0.8, u))
			for i in 2:
				var k := 1.0 - 2.0 * i
				rig.hand(i, rig.position + Vector3(1.1 * k + 0.05 * sin(age * 60.0 + i), 5.6 + 0.8 * u, 0.6), Vector3.UP, Vector3.BACK, 3.0, 0.5)
			if u >= 1.0:
				next()
		3:
			var u := clampf(since / 0.13, 0.0, 1.0)
			for i in 2:
				var k := 1.0 - 2.0 * i
				rig.hand_now(i, (rig.position + Vector3(1.1 * k, 6.4, 0.6)).lerp(_spot + Vector3(1.0 * k, 0.8, 0), u * u), Vector3.DOWN, Vector3.BACK, delta)
			rig.lean.goal = Vector3(0, 0, 0.35)
			if u >= 1.0:
				_mark.leave()
				look.thump(_spot, 1.9)
				moment(&"boss_slam", _spot, 1.0)
				for fighter in boss.crowd():
					var gap := flat(fighter.global_position - _spot)
					if gap.length() < WIDE and fighter.global_position.y < 1.5:
						boss.smack(fighter, 10.0, _spot + Vector3.UP * 0.5, gap, false)
				boss.ring(_spot, 9.5, 1.15, 4.8)
				next()
		4:
			rig.lean.goal = Vector3.ZERO
			rig.squash.goal = 0.0
			if since > 0.4:
				for i in 2:
					rig.rest_hand(i)
			if since > 0.9:
				return true
	_neck.step(delta)
	rig.long_neck = _neck.at
	return false


func stop() -> void:
	if _mark:
		_mark.leave()
	rig.position = Boss.HOME
	rig.long_neck = 1.0 if boss.phase == 3 else 0.0


func threatens(at: Vector3, _ahead: float) -> bool:
	return step < 4 and flat(at - _spot).length() < WIDE + 0.5
