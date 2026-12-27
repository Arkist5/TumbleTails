class_name BossDefeat
extends BossAct
## The nose goes in, everything he has wound up comes out at once. Round the table like a balloon,
## into the toybox, lid shut. Then it opens again.

const LAPS := 2.7
const BOX := Vector3(0, -1.6, -8.9)

var by: Fighter
var _from := Vector3.ZERO
var _turn := 0.0
var _neck := BossSpring.new(0.0, 2.0, 0.16)
var _puff := 0.0
var _sung := false


func begin() -> void:
	tough = true
	boss.done = true
	_from = rig.position
	_neck.put(rig.long_neck)
	rig.body_part.set_solid(false)
	rig.key_part.set_solid(false)
	if boss.game and boss.game.tempo:
		boss.game.tempo.slow_motion(0.2, 0.9)
	look.bonk(rig.nose_at(), -rig.facing(), 2.0)
	look.burst(rig.nose_at(), 2.5)
	rig.mood = &"amazed"
	rig.head_out.goal = Vector3.ZERO
	rig.head_out.quick = 1.6
	rig.head_out.damp = 0.12
	rig.head_out.kick(-rig.facing() * 14.0 + Vector3.UP * 10.0)
	rig.squash.kick(4.0)
	moment(&"boss_nose", rig.nose_at(), 1.0)
	boss.say("nose", true)
	boss.nosed.emit(by)


func _path(t: float) -> Vector3:
	var a := t * TAU * 1.75 + 0.4
	return Vector3(sin(a) * 5.4, 0.5 + 1.1 * absf(sin(t * 17.0)), cos(a) * 3.4 - 0.5)


func tick(delta: float) -> bool:
	match step:
		0:
			# A long second in which he looks at his own nose.
			rig.look_at_point = rig.position + rig.facing() * 3.0 + Vector3.UP * 3.0
			rig.key_speed = -45.0
			rig.squash.goal = 0.1 + 0.06 * sin(age * 55.0)
			if since > 0.85:
				boss.arena.lid.goal = 1.0
				moment(&"boss_whizz", rig.position + Vector3.UP * 2.0, 0.6)
				next()
		1:
			var u := since / LAPS
			_turn = minf(_turn + delta * 40.0, 24.0)
			rig.twirl += _turn * delta
			rig.whirl = 40.0
			var blend := smoothstep(0.0, 0.18, u)
			rig.position = _from.lerp(_path(u), blend)
			var ahead := flat(_path(u + 0.02) - _path(u)).normalized()
			rig.lean.goal = ahead * 0.55 + Vector3(sin(age * 31.0), 0, cos(age * 27.0)) * 0.16
			for i in 2:
				var k := 1.0 - 2.0 * i
				var out := Basis(Vector3.UP, rig.yaw.at + rig.twirl) * Vector3(k, 0, 0)
				rig.hand(i, rig.position + out * 3.1 + Vector3.UP * (2.6 + 0.8 * sin(age * 23.0 + i)), out, Vector3.UP, 5.0, 0.4)
			_puff -= delta
			if _puff <= 0.0:
				_puff = 0.03
				look.steam(rig.position + Vector3.UP * 1.6, -ahead * 5.0 + Vector3.UP * 1.5)
				look.bursts.one(Bursts.Kind.STAR, Effects.GOLD[randi() % Effects.GOLD.size()], rig.position + Vector3.UP * 2.0, Vector3(randf_range(-4, 4), 5, randf_range(-4, 4)), 0.8, {size = 0.24, gravity = 9.0, spin = 8.0})
			if u >= 1.0:
				_from = rig.position
				next()
		2:
			var u := clampf(since / 0.7, 0.0, 1.0)
			rig.position = _from.lerp(BOX, u) + Vector3.UP * 6.4 * sin(u * PI)
			rig.twirl += _turn * delta
			rig.lean.goal = Vector3(0, 0, -0.5)
			for i in 2:
				rig.hand(i, rig.position + Vector3(0.9 - 1.8 * i, 5.8, 0), Vector3.UP, Vector3.BACK, 6.0, 0.5)
			if u >= 1.0:
				rig.visible = false
				boss.arena.lid.goal = 0.0
				boss.arena.lid.quick = 5.0
				next()
		3:
			if since > 0.12 and since - delta <= 0.12:
				look.thump(Vector3(0, 3.6, -7.6), 1.3)
				moment(&"boss_lid", Vector3(0, 3.6, -7.6), 1.0)
			# He rummages about in there.
			if since > 0.45 and since < 0.95 and fmod(since, 0.17) < delta:
				boss.arena.lid.kick(2.4)
				moment(&"boss_knock", Vector3(0, 3.6, -7.4), 0.15)
			if since > 1.15:
				_ta_da()
				next()
		4:
			_peek()
			if since > 1.0 and since - delta <= 1.0:
				boss.say("again", true)
			if since > 1.9 and not _sung:
				_sung = true
				boss.beaten.emit(by)
	_neck.step(delta)
	rig.long_neck = _neck.at
	return false


func _ta_da() -> void:
	boss.arena.lid.quick = 2.6
	boss.arena.lid.goal = 1.0
	boss.arena.lid.kick(16.0)
	look.glory = 1.0
	look.temper = 0.0
	look.confetti(Vector3(0, 3.8, -7.8), 170, 6.0, 12.0)
	rig.stand(BOX, 0.0)
	rig.lose_piece("hat")
	rig.lose_piece("tusk_R")
	rig.visible = true
	rig.body_part.set_solid(false)
	rig.key_part.set_solid(false)
	_neck.put(-1.0)
	_neck.goal = 2.3
	_neck.kick(12.0)
	moment(&"boss_down", Vector3(0, 4.0, -7.6), 0.8)


## Two gloves on the edge of the box and a silly face in between. No hard feelings.
func _peek() -> void:
	rig.mood = &"dizzy" if since < 1.0 else &"happy"
	rig.look_at_point = by.center() if is_instance_valid(by) and by.state != Fighter.State.OUT else Vector3(0, 0, 4)
	rig.head_out.goal = Vector3(sin(since * 3.6) * 0.45, 0, 0)
	rig.head_turn.goal.z = sin(since * 3.6) * 0.2
	var wave := sin(since * 9.0) if since > 1.0 else 0.0
	rig.hand(0, Vector3(2.0, 3.85, -7.35), Vector3(0, -0.7, 1), Vector3.UP, 3.0, 0.4)
	if since > 1.0:
		rig.hand(1, Vector3(-2.7 + 0.45 * wave, 5.9, -7.4), Vector3(0.3 * wave, 1, 0), Vector3.BACK, 3.0, 0.4)
	else:
		rig.hand(1, Vector3(-2.0, 3.85, -7.35), Vector3(0, -0.7, 1), Vector3.UP, 3.0, 0.4)
	if since < 2.2 and fmod(since, 0.4) < 0.017:
		look.confetti(Vector3(0, 4.0, -7.8), 16, 6.0, 10.0)
