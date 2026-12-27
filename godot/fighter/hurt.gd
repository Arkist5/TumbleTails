class_name Hurt
extends RefCounted
## Taking hits: rocking, being launched, knockouts, lying there and getting up.

const NAP_FADE := 1.0 / 9.0
const MASH_STEP := 0.07
## Longest an animal may stay limp after its knockout ends while still flying or sliding.
const OVERDUE := 1.4

var gather := 0.0
var ko_left := 0.0
var ko_total := 0.0
## Set by the attacker for the second punch, which carries more.
var combo := false
## 1 on starting to get up, gone two seconds later. Only for show.
var groggy := 0.0

var _f: Fighter
var _naps := 0.0
var _mashed := 0.0
var _loose_for := 0.0
var _flick := Vector2i.ZERO
var _thud := 0.0
var _speed := Vector3.ZERO
var _rise_left := 0.0
var _rise_total := 1.0


func _init(fighter: Fighter) -> void:
	_f = fighter


func reset() -> void:
	gather = 0.0
	ko_left = 0.0
	_naps = 0.0
	_rise_left = 0.0
	groggy = 0.0


func run_clocks(dt: float) -> void:
	if gather > 0.0:
		gather = maxf(0.0, gather - 3.2 * dt)
	if _naps > 0.0:
		_naps = maxf(0.0, _naps - NAP_FADE * dt)
	if _thud > 0.0:
		_thud = maxf(0.0, _thud - dt)
	if groggy > 0.0:
		groggy = maxf(0.0, groggy - dt * 0.5)


func take(by: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3, ranged := false) -> bool:
	if _f.state == Fighter.State.OUT or _f.state == Fighter.State.RECOVERING or _f.safe > 0.0 or _f.is_ally(by):
		return false
	if by and _f.roll > 0.12:
		return false
	var way := Vector3(direction.x, 0, direction.z)
	way = way.normalized() if way.length_squared() > 1e-4 else -_f.forward()
	if by and _f.strikes.defend(by, way, power, point, ranged):
		return false
	if by:
		_f.note_hit(by)
	var limp := _f.is_limp()
	if _f.grace > 0.0 and not limp:
		power = minf(power, 5.0)
	elif not limp:
		gather += power
	var down := not limp and _f.grace <= 0.0 and (gather >= Tuning.KO_GATHER or power >= Tuning.KO_POWER)
	var part := _f.body.nearest_part(point)
	Bus.hit.emit(_f, by, move, power, point, direction)
	var foot := move == &"kick" or move == &"dropkick"
	var transfer := 0.73 if move == &"punch" and not down and not combo else minf(1.0, 11.4 / maxf(power, 0.1))
	var shove := power * 0.61 * transfer
	var up := (1.53 if foot else 1.15) + minf(power, 12.4) * 0.177 + maxf(0.0, direction.y) * shove
	if down:
		var seconds := _ko_seconds(maxf(power, gather * 0.86), part == Ragdoll.HEAD)
		gather = 0.0
		_free_from_paws()
		_launch(way, power, shove, up, point, part)
		knock_out(seconds, by)
	elif limp or (_f.state == Fighter.State.HELD and _f.grip.lifted):
		if power >= Tuning.KO_POWER or not limp:
			_free_from_paws()
		_bat(way, power, shove, up, point, part)
	else:
		_free_from_paws()
		_rock(way, power, shove, up, point, part)
	return true


func _ko_seconds(power: float, head: bool) -> float:
	var share := clampf((power - 9.0) / 6.5, 0.0, 1.0)
	var seconds := lerpf(Tuning.KO_SHORT, Tuning.KO_LONG, share) + (0.25 if head else 0.0)
	return clampf(seconds * (1.0 - 0.2 * minf(2.0, _naps)), Tuning.KO_SHORT, Tuning.KO_LONG)


func _free_from_paws() -> void:
	if _f.grip.holder:
		_f.grip.holder.grip.let_go()
	_f.grip.let_go()
	_f.ledge.drop()


## Still on their feet: the struck part gives way and springs back.
func _rock(way: Vector3, power: float, shove: float, up: float, point: Vector3, part: int) -> void:
	if _f.state != Fighter.State.ACTIVE:
		_f.regain(0.2, _f.velocity())
	_f.strikes.cancel()
	_f.driver.leave_ground()
	var flow := _f.driver.flow
	_f.driver.flow = Vector3(flow.x * 0.64, 0, flow.z * 0.64) + way * shove
	_f.driver.flow.y = maxf(up, flow.y * 0.35 + up)
	_f.flinch = 0.23
	var body := _f.body
	var give := clampf(power / 8.0, 0.35, 1.0)
	for i in Ragdoll.COUNT:
		var near := i == part or Ragdoll.PARENT[i] == part or Ragdoll.PARENT[part] == i
		var loose := give * (0.93 if i == part else 0.78 if near else 0.55)
		body.slack[i] = maxf(body.slack[i], minf(loose, 0.5) if i == Ragdoll.HIPS else loose)
	body.strike(part, point, way * minf(9.0, power * 1.05) + Vector3.UP * power * 0.12)
	_f.skin.set_mood(&"hurt", 0.6)


## Already limp: more speed, more spin, no longer nap.
func _bat(way: Vector3, power: float, shove: float, up: float, point: Vector3, part: int) -> void:
	var body := _f.body
	var speed := body.mean_velocity() * 0.5 + way * shove * 0.8
	speed.y = maxf(speed.y, up)
	body.fling(speed, _spin(way, shove, up, point, 1.0) * 0.6)
	body.strike(part, point, way * minf(6.0, power * 0.5))


func _launch(way: Vector3, power: float, shove: float, up: float, point: Vector3, part: int) -> void:
	var speed := _f.velocity()
	var heavy := clampf(power / 11.0, 0.55, 1.35)
	var fling := Vector3(speed.x, 0, speed.z) * 0.64 + way * (shove * 0.92 + heavy * heavy * 0.9)
	fling.y = maxf(up, speed.y * 0.35 + up)
	_f.body.fling(fling, _spin(way, shove, up, point, 3.4))
	_f.body.strike(part, point, way * minf(8.0, power * 0.65) + Vector3.UP * minf(3.0, power * 0.2))


## A head shot whips the body back over its heels, a low kick takes the legs away.
func _spin(way: Vector3, shove: float, up: float, point: Vector3, gain: float) -> Vector3:
	var middle := _f.body.mass_center()
	var push := way * shove + Vector3.UP * up * 0.35
	var spin := (point - middle).limit_length(0.75).cross(push) * gain
	var over := Vector3(way.z, 0, -way.x)
	var sign_ := -1.0 if point.y < middle.y - 0.15 else 1.0
	var tip := spin.dot(over)
	if tip * sign_ < 5.2:
		spin += over * (5.2 * sign_ - tip)
	return spin.limit_length(10.5)


## The answer to a perfect block: thrown back off balance, but never out cold.
func bounce(by: Fighter, way: Vector3, power: float) -> void:
	_f.note_hit(by)
	_free_from_paws()
	_f.go_loose()
	var fling := way * power * 0.55 + Vector3.UP * 4.4
	_f.body.fling(fling, Vector3(way.z, 0, -way.x) * 5.5)
	tumble(0.55)
	_f.skin.set_mood(&"scared", 0.8)


func thrown(by: Fighter, speed: Vector3, spin: Vector3, seconds: float) -> void:
	_f.note_hit(by)
	if not _f.is_limp():
		_f.go_loose()
	_f.body.fling(speed, spin)
	if _f.state == Fighter.State.KNOCKED_OUT:
		ko_left = maxf(ko_left, 0.8)
		if _f.skin.mood == &"dizzy":
			_f.skin.set_mood(&"dizzy", ko_left)
	elif seconds > 0.0 and _f.grace <= 0.0:
		knock_out(seconds, by)
	else:
		tumble(0.45)


## Limp for at least this long and until the landing, but not out.
func tumble(seconds: float) -> void:
	_f.strikes.cancel()
	if not _f.body.limp:
		_f.go_loose()
	_f.state = Fighter.State.TUMBLING
	ko_left = seconds
	_loose_for = 0.0


func knock_out(seconds: float, by: Fighter) -> void:
	_f.strikes.cancel()
	if not _f.body.limp:
		var kept := _f.velocity()
		var struck := _f.body.bodies[Ragdoll.HIPS].linear_velocity
		_f.go_loose()
		if struck.distance_to(kept) < 0.5:
			_f.body.push(kept - struck, 1.0)
	_f.state = Fighter.State.KNOCKED_OUT
	_naps = minf(3.0, _naps + 1.0)
	ko_left = seconds
	ko_total = seconds
	_mashed = 0.0
	_loose_for = 0.0
	_f.skin.set_mood(&"dizzy", seconds)
	Bus.knocked_out.emit(_f, by, seconds)


func lie(dt: float) -> void:
	var hips := _f.body.bodies[Ragdoll.HIPS]
	_f.driver.global_position = hips.global_position + Vector3.DOWN * 0.5
	_listen_for_thud(hips.linear_velocity)
	ko_left -= dt
	if _f.state == Fighter.State.KNOCKED_OUT:
		_mash()
		if ko_left > 0.0:
			return
		if _f.skin.mood == &"dizzy":
			_f.skin.set_mood(&"calm")
		Bus.woke.emit(_f)
		_f.state = Fighter.State.TUMBLING
		_loose_for = 0.0
	elif ko_left > 0.0 and not _caught_self():
		return
	if _f.grip.holder:
		_f.grip.wake_in_arms()
		return
	_loose_for += dt
	if _caught_self():
		_f.regain(0.18, _f.body.mean_velocity())
		_f.grace = maxf(_f.grace, 0.4)
	elif _is_settled():
		_get_up()
	elif _loose_for > OVERDUE:
		if _f.driver.look(hips.global_position, hips.global_position + Vector3.DOWN * 0.9):
			_get_up()
		else:
			_f.regain(0.3, _f.body.mean_velocity())


## Flying but awake: any attack, grab or block takes over in the air.
func _caught_self() -> bool:
	if _f.state != Fighter.State.TUMBLING or _f.grip.holder or _f.hand.trap or not _f.is_tapped(Fighter.PUNCH | Fighter.KICK | Fighter.GRAB | Fighter.GUARD):
		return false
	var hips := _f.body.bodies[Ragdoll.HIPS].global_position
	return _f.driver.look(hips, hips + Vector3.DOWN * 0.9).is_empty()


func _is_settled() -> bool:
	if _f.body.mean_velocity().length_squared() > 9.0:
		return false
	var hips := _f.body.bodies[Ragdoll.HIPS].global_position
	return not _f.driver.look(hips, hips + Vector3.DOWN * 0.65).is_empty()


func _mash() -> void:
	var move := _f.intent.move
	var flick := Vector2i(roundi(move.x), roundi(move.y))
	var fresh := _f.tapped != 0 or (flick != _flick and flick != Vector2i.ZERO)
	_flick = flick
	if not fresh:
		return
	var cut := minf(MASH_STEP, Tuning.KO_MASH_CUT * ko_total - _mashed)
	if cut <= 0.0:
		return
	_mashed += cut
	ko_left -= cut
	# A sleepy kick, so every press shows.
	var body := _f.body
	var limb := Ragdoll.ARM_L + randi() % 8
	body.strike(limb, body.bodies[limb].global_position, Vector3(randf_range(-1, 1), 1.4, randf_range(-1, 1)) * 1.6)


func _listen_for_thud(speed: Vector3) -> void:
	if _thud <= 0.0 and speed.y - _speed.y > 2.6 and _speed.y < -2.6:
		_thud = 0.35
		Bus.landed.emit(_f, -_speed.y)
	_speed = speed


## Get up the way a body naturally rolls to its feet: onward from the belly, toward the toes from the back.
func _get_up() -> void:
	var body := _f.body
	var chest := body.bodies[Ragdoll.CHEST].global_transform
	var spine := chest.origin - body.bodies[Ragdoll.HIPS].global_position
	var face_down := body.chest_forward().y < 0.0
	var yaw := _f.facing
	if Vector2(spine.x, spine.z).length() > 0.08:
		yaw = atan2(spine.x, spine.z) if face_down else atan2(-spine.x, -spine.z)
	groggy = 1.0
	_rise_total = _f.start_rising(face_down, yaw)
	_rise_left = _rise_total
	_f.grace = _rise_total + Tuning.KO_GRACE
	# The get-up clip supplies the recovering expression. Don't mask a toy
	# or a mode that has its own reaction.
	if _f.skin.mood == &"hurt":
		_f.skin.set_mood(&"calm")


func rise(dt: float) -> void:
	_rise_left -= dt
	var share := 1.0 - _rise_left / _rise_total
	var move := _f.stick()
	if share > 0.4 and move.length() > 0.05:
		_f.turn_toward(atan2(move.x, move.z), dt * smoothstep(0.4, 0.8, share))
	var speed := Tuning.WALK * smoothstep(0.45, 1.0, share)
	var flow := _f.driver.flow
	var close := 1.0 - exp(-(Tuning.RATE_WALK if _f.driver.grounded else Tuning.RATE_AIR) * dt)
	_f.driver.flow.x += (move.x * speed - flow.x) * close
	_f.driver.flow.z += (move.z * speed - flow.z) * close
	if _rise_left <= 0.0 or (share > 0.6 and _f.tapped):
		_f.state = Fighter.State.ACTIVE
