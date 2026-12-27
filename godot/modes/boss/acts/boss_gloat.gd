class_name BossGloat
extends BossAct
## The people ran out of hearts. He is insufferable about it.


func begin() -> void:
	tough = true
	rig.mood = &"laugh"
	boss.say("won", true)


func tick(delta: float) -> bool:
	boss.glide(Boss.HOME, 3.0, delta)
	rig.yaw.goal = rig.yaw.at + angle_difference(rig.yaw.at, 0.0)
	rig.twirl = lerp_angle(rig.twirl, 0.0, 1.0 - exp(-6.0 * delta))
	rig.look_at_point = Vector3(0, 1, 6)
	var beat := absf(sin(age * 7.0))
	rig.position.y = 0.0
	rig.squash.goal = -0.1 + 0.2 * beat
	rig.lean.goal = Vector3(sin(age * 7.0) * 0.16, 0, -0.08)
	for i in 2:
		var k := 1.0 - 2.0 * i
		rig.hand(i, rig.position + Vector3((1.9 + 0.3 * beat) * k, 5.0 + 0.6 * sin(age * 7.0 + i * PI), 0.8), Vector3(0.2 * k, 1, 0), Vector3.BACK, 4.0, 0.45)
	return false
