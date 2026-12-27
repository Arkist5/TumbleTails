class_name BossEnter
extends BossAct
## Before the first bell: something knocks inside the toybox, looks out from under the lid, and hops out.

const INSIDE := Vector3(0, -1.7, -9.25)

var _neck := BossSpring.new(-1.0, 2.6, 0.35)
var _knocks := 0


func begin() -> void:
	tough = true
	rig.stand(INSIDE, 0.0)
	rig.long_neck = -1.0
	_solid(false)
	_tuck()
	for spring in rig.gloves:
		spring.put(spring.goal)
	rig.mood = &"cross"


func _solid(on: bool) -> void:
	rig.body_part.set_solid(on)
	rig.key_part.set_solid(on)


## Everything he has drawn in close, or it would show through the front of the box.
func _tuck() -> void:
	for i in 2:
		var k := 1.0 - 2.0 * i
		rig.hand(i, rig.position + Vector3(1.2 * k, 2.0, 0.1), Vector3.DOWN, Vector3.BACK, 8.0, 0.8)


func tick(delta: float) -> bool:
	var lid := boss.arena.lid
	if step < 2:
		_tuck()
	match step:
		0:
			rig.visible = false
			if _knocks < 2 and age > 0.25 + _knocks * 0.28:
				_knocks += 1
				lid.kick(3.2)
				moment(&"boss_knock", Vector3(0, 3.6, -7.4), 0.2)
			if age > 0.8:
				rig.visible = true
				lid.goal = 0.36
				_neck.goal = 0.55
				next()
		1:
			# Two eyes under the lid: left, right, and a grin.
			rig.look_at_point = Vector3(-6 if since < 0.4 else 6, 1, 2)
			if since > 0.75:
				_neck.goal = -1.3
				lid.goal = 0.2
			if since > 0.98:
				lid.goal = 1.0
				lid.kick(9.0)
				moment(&"boss_lid", Vector3(0, 3.6, -7.6), 0.5)
				moment(&"boss_enter", Vector3(0, 3.6, -7.6), 0.3)
				next()
		2:
			var u := clampf(since / 0.62, 0.0, 1.0)
			_neck.goal = 0.0
			rig.position = INSIDE.lerp(Boss.HOME, u) + Vector3.UP * 5.6 * sin(u * PI) * lerpf(1.0, 0.8, u)
			rig.twirl = -TAU * (1.0 - smoothstep(0.0, 1.0, u))
			rig.look_at_point = Vector3(0, 0, 4)
			for i in 2:
				var k := 1.0 - 2.0 * i
				rig.hand(i, rig.position + Vector3(2.4 * k, 3.9, 0.4), Vector3(0.4 * k, 1, 0), Vector3.BACK, 6.0, 0.6)
			if u >= 1.0:
				rig.position = Boss.HOME
				rig.squash.kick(-6.0)
				look.thump(Boss.HOME, 1.6)
				look.wave(Boss.HOME, 5.0, 0.5)
				lid.goal = 0.0
				moment(&"boss_land", Boss.HOME, 0.9)
				for i in 2:
					rig.rest_hand(i)
				next()
		3:
			rig.look_at_point = Vector3(0, 1, 5)
			rig.mood = &"laugh" if since > 0.25 else &"cross"
			rig.lean.goal = Vector3(0, 0, -0.14) if since > 0.25 else Vector3.ZERO
			if since > 0.25 and since - delta <= 0.25:
				boss.say("hello", true)
			if since > 1.25 and boss.awake:
				return true
	_neck.step(delta)
	rig.long_neck = _neck.at
	return false


func stop() -> void:
	rig.visible = true
	rig.position = Boss.HOME
	rig.twirl = 0.0
	rig.long_neck = 0.0
	boss.arena.lid.goal = 0.0
	_solid(true)
