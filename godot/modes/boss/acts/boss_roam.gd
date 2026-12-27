class_name BossRoam
extends BossAct
## Catching his breath between attacks: slides about, follows somebody with his eyes, now and then mocks them.

var _target: Fighter
var _long := 0.8
var _mock := false


func begin() -> void:
	_target = boss.pick_target()
	_long = [1.5, 0.95, 0.5][boss.skill] * randf_range(0.8, 1.2)
	_mock = boss.phase < 3 and boss.openings > 0 and randf() < 0.3
	if _mock:
		_long = maxf(_long, 1.35)
		rig.pull_face(&"laugh", 1.1)
		boss.say("slow" if randf() < 0.4 else "laugh")


func tick(delta: float) -> bool:
	if _target:
		rig.look_at_point = _target.center()
		rig.face(_target.global_position)
		boss.glide(boss.post(_target), 3.6 * boss.pace, delta)
	if _mock:
		# Holding his belly.
		rig.squash.goal = 0.05 * sin(age * 26.0)
		rig.lean.goal = -rig.facing() * 0.13
		for i in 2:
			var k := 1.0 - 2.0 * i
			var out := Basis(Vector3.UP, rig.yaw.at)
			rig.hand(i, rig.position + out * Vector3(1.05 * k, 2.0 + 0.1 * sin(age * 26.0), 1.75), out * Vector3(-0.8 * k, 0, -0.5), out * Vector3(0.3 * k, 0.2, 1), 3.0, 0.5)
	return age > _long
