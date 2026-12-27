class_name BossSlump
extends BossAct
## Run down. His head hangs on its spring and only the nose still blinks. One of the people has to press it.

const WAIT := 11.0

var _spot := Vector3.ZERO
var _spoke := 0.0


func begin() -> void:
	budget = 1.0
	weak = [&"head"]
	_spot = boss.map.clear_spot(Vector3(rig.position.x * 0.5, 0, minf(rig.position.z, -2.4)), 2.2)
	rig.mood = &"dizzy"
	rig.key_speed = 0.35
	rig.whirl = 0.6
	for mouse in boss.arena.mice:
		if mouse.is_here():
			look.burst(mouse.global_position, 0.6)
			mouse.leave()
	if boss.game and boss.game.tempo:
		boss.game.tempo.slow_motion(0.35, 0.4)
	rig.flinch(-rig.facing(), 1.4)
	moment(&"boss_slump", rig.head_middle(), 0.7)
	boss.say("low", true)


func tick(delta: float) -> bool:
	rig.position = rig.position.lerp(_spot, 1.0 - exp(-2.5 * delta))
	rig.twirl = lerp_angle(rig.twirl, 0.0, 1.0 - exp(-4.0 * delta))
	rig.yaw.goal = rig.yaw.at + angle_difference(rig.yaw.at, 0.0)
	var u := smoothstep(0.35, 0.95, age)
	rig.squash.goal = -0.24 * u + 0.025 * sin(age * 3.0)
	rig.lean.goal = Vector3(0, 0, 0.42 * u)
	var out := rig.facing()
	var hang := rig.position + out * 2.75 + Vector3(sin(age * 1.7) * 0.16, 0.42 + 0.06 * sin(age * 3.4), 0)
	if age > 0.4:
		rig.head_out.quick = 1.5
		rig.head_out.damp = 0.3
		rig.head_out.goal = hang - rig.socket()
		rig.head_hold = true
		rig.head_turn.goal = Vector3(0.2, 0, 0.12 * sin(age * 1.7))
	if age > 0.95:
		rig.head_part.set_solid(true)
	rig.look_at_point = rig.position + out * 9.0 + Vector3.UP * 2.0
	for i in 2:
		var k := 1.0 - 2.0 * i
		rig.hand(i, rig.position + Vector3(2.5 * k, 0.82, 1.2), Vector3(0.3 * k, -0.1, 1), Vector3.UP, 1.8, 0.4)
	look.stars_at(rig.head_middle() + Vector3.UP * 1.1, 1.0)
	_spoke -= delta
	if age > 0.9 and _spoke <= 0.0:
		_spoke = 2.6
		boss.shout.emit("Bonk the nose!", rig.nose_at() + Vector3.UP * 3.6, Color("ff7a7a"))
		moment(&"boss_beep", rig.nose_at(), 0.1)
	if age > WAIT and boss.skill > 0:
		boss.recover(0.22)
		rig.pull_face(&"laugh", 0.9)
		boss.say("awake", true)
		return true
	return false


func struck(_part: BossPart, by: Fighter, _move: StringName, _power: float, point: Vector3, way: Vector3) -> bool:
	if age < 0.6:
		return true
	if by == null or by.is_bot:
		look.clink(point)
		rig.flinch(way, 0.25)
		return true
	var end := BossDefeat.new()
	end.by = by
	boss.begin(end)
	return true


func stop() -> void:
	look.stars_off()
	rig.head_hold = false
