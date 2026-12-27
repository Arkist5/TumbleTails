class_name BossDizzy
extends BossAct
## Seeing stars. He turns his back without noticing, and there is the key.

var seconds := 4.0
## Which way he bounced off something.
var from := Vector3.ZERO
var _yaw := PI
var _spot := Vector3.ZERO


func begin() -> void:
	rig.mood = &"dizzy"
	rig.whirl = 1.2
	rig.key_speed = -2.5
	_spot = boss.map.clear_spot(rig.position + from * 1.2, 2.4)
	_yaw = _best_back()
	var parts: Array[StringName] = [&"key"]
	open(parts, seconds, 0.34)
	moment(&"boss_dizzy", rig.head_middle(), 0.2)
	boss.say("dizzy")


## His back to the camera if there is room to stand behind it, or else as near to that as there is.
func _best_back() -> float:
	for off: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.2, -2.2]:
		var back := Vector3(sin(off), 0, cos(off))
		var stand := _spot + back * 2.9
		if boss.map.is_floor(stand + back * 0.6 + Vector3.UP * 0.2) and boss.map.block_near(stand, 0.75) == &"" and boss.map.block_near(_spot + back * 2.0, 0.9) == &"":
			return off + PI
	return PI


func tick(delta: float) -> bool:
	if step == 0:
		var turn := age * 4.2
		var sway := Vector3(cos(turn), 0, sin(turn))
		rig.position = rig.position.lerp(_spot, 1.0 - exp(-3.0 * delta))
		rig.twirl = lerp_angle(rig.twirl, 0.0, 1.0 - exp(-4.0 * delta))
		rig.yaw.goal = rig.yaw.at + angle_difference(rig.yaw.at, _yaw)
		rig.lean.goal = sway * 0.17
		rig.head_out.goal = Vector3(cos(turn + 0.9), 0.1, sin(turn + 0.9)) * 0.5
		rig.squash.goal = -0.05 + 0.03 * sin(turn * 2.0)
		rig.look_at_point = rig.position + rig.facing() * 5.0 + Vector3.UP * 4.0
		for i in 2:
			var k := 1.0 - 2.0 * i
			var out := Basis(Vector3.UP, rig.yaw.at + rig.twirl)
			rig.hand(i, rig.position + out * Vector3(2.2 * k, 0.95, 0.5) + sway * 0.35, Vector3.DOWN + out * Vector3(0.2 * k, 0, 0.2), out * Vector3(0, 0, 1), 1.8, 0.35)
		look.stars_at(rig.head_middle() + Vector3.UP * 1.15, left)
		left -= delta
		if left <= 0.0 or budget <= 0.0:
			close()
			next()
			look.stars_off()
			rig.mood = &"cross" if boss.phase == 1 else &"furious"
			rig.squash.kick(2.0)
			moment(&"boss_shake", rig.head_middle(), 0.2)
	else:
		# Shakes his head clear, and everybody off his back.
		rig.head_out.goal = Vector3.ZERO
		rig.lean.goal = Vector3.ZERO
		rig.head_turn.kick(Vector3(0, sin(age * 42.0) * 26.0 * delta * 10.0, 0))
		if since > 0.4 and step == 1:
			next()
			boss.shoo(rig.position, 3.3, 6.5)
			look.wave(rig.position, 3.3, 0.3)
			rig.squash.kick(-2.0)
			rig.yaw.speed += 14.0
		if step == 2:
			rig.yaw.goal = rig.yaw.at + angle_difference(rig.yaw.at, 0.0)
			return since > 0.45
	return false


func stop() -> void:
	look.stars_off()
	rig.head_out.goal = Vector3.ZERO


func stung() -> void:
	left += 0.8
