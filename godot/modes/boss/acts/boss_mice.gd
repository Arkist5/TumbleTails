class_name BossMice
extends BossAct
## Whistles, the toybox opens and wind-up mice hop out.

var _count := 2
var _sent := 0


func begin() -> void:
	_count = [2, 3, 4][boss.skill]
	boss.arena.lid.goal = 0.75
	rig.pull_face(&"smug", 1.4)
	moment(&"boss_lid", Vector3(0, 3.5, -8.0), 0.3)
	moment(&"boss_whistle", rig.head_middle(), 0.1)
	boss.say("mice")


func tick(delta: float) -> bool:
	var out := Basis(Vector3.UP, rig.yaw.at)
	boss.glide(Vector3(0 if absf(rig.position.x) < 2.0 else rig.position.x, 0, Boss.HOME.z), 3.0, delta)
	rig.yaw.goal = rig.yaw.at + angle_difference(rig.yaw.at, 0.0)
	# Beckons them out with both hands.
	for i in 2:
		var k := 1.0 - 2.0 * i
		var wave := sin(age * 11.0)
		rig.hand(i, rig.position + out * Vector3(2.3 * k, 3.4 + 0.35 * wave, 0.6), out * Vector3(0.2 * k, 1, 0.3 * wave), out * Vector3(0, 0, 1), 3.4, 0.45)
	rig.squash.goal = 0.06 * sin(age * 11.0)
	if _sent < _count and age > 0.55 + _sent * 0.24:
		_send()
	if age > 0.9 + _count * 0.24:
		boss.arena.lid.goal = 0.0
		return true
	return false


func _send() -> void:
	_sent += 1
	for mouse in boss.arena.mice:
		if not mouse.is_here():
			var side := (_sent - (_count + 1) * 0.5) / maxf(_count - 1, 1)
			var from := Vector3(side * 6.4, 3.9, -7.9)
			mouse.hop_out(from, Vector3(side * 2.4, 4.2, 5.0 + randf()), [3.3, 4.2, 5.3][boss.skill])
			moment(&"boss_mouse", from, 0.15)
			return


func stop() -> void:
	boss.arena.lid.goal = 0.0


func stung() -> void:
	boss.stagger(2.6)
