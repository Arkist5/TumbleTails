class_name PawBall
extends RigidBody3D
## The ball. It decides itself what a blow does to it, so every attack has its own shot and a
## good player can aim. Heavy to look at, quick to answer.

signal kicked(by: Fighter, move: StringName, speed: float)
signal saved(by: Fighter)
signal denied(shooter: Fighter)

const RADIUS := 0.78
const MASS := 9.0
## A layer only the ball meets: the net round the pitch that keeps it in play.
const CAGE := 32
const FASTEST := 25.0
## What a blow does: speed for each unit of its power, and lift.
const SHOTS := {
	&"punch": [1.5, 1.7], &"kick": [1.72, 3.1], &"headbutt": [1.02, 7.2], &"dash": [1.16, 2.2],
	&"dropkick": [1.36, 3.7], &"haymaker": [1.95, 3.6],
}
## Faster than this it bowls animals over.
const HURTS_FROM := 9.5
## How strongly a person's shot is drawn toward the goal it only just misses.
const HELP := 0.5
## A blow finds the ball when its near side is this close, for people and for bots. It is a big soft thing;
## a kick that looks good must never pass it by.
const REACH := 1.32
const REACH_BOT := 1.08

var park: Node3D
## Who touched it last, who touched it last for each side, and when.
var last_by: Fighter
var last_of: Array[Fighter] = [null, null]
var last_at: Array[float] = [-9.0, -9.0]
var last_blow := -9.0
## In the net: it slows down and nobody can score with it again.
var netted := false
## Waiting above the pitch.
var held := false
var now := 0.0
var look: PawBallLook

var _was := Vector3.ZERO
var _struck_by: Fighter
var _quiet := 0.0
var _rests: Dictionary[Fighter, float] = {}
var _material := PhysicsMaterial.new()


func _init() -> void:
	mass = MASS
	gravity_scale = 0.86
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.DRIVER | Layers.BODY | Layers.PROP | CAGE
	contact_monitor = true
	max_contacts_reported = 8
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0.16
	angular_damp = 0.5
	_material.friction = 0.55
	_material.bounce = 0.66
	physics_material_override = _material
	var shape := SphereShape3D.new()
	shape.radius = RADIUS
	var holder := CollisionShape3D.new()
	holder.shape = shape
	add_child(holder)
	# It is far too big to carry, and it knocks animals over by its own rules.
	add_to_group(&"no_grab")
	add_to_group(&"hang")
	look = PawBallLook.new()
	look.ball = self


func _ready() -> void:
	add_child(look)


## Put it somewhere, at rest and forgotten by everybody.
func place(at: Vector3, speed := Vector3.ZERO) -> void:
	netted = false
	last_by = null
	last_of = [null, null]
	last_at = [-9.0, -9.0]
	_rests.clear()
	_material.bounce = 0.66
	var there := Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), at)
	global_transform = there
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, there)
	linear_velocity = speed
	angular_velocity = Vector3.ZERO
	_was = speed
	reset_physics_interpolation()
	look.settle()


## Hangs in the air until it is let go.
func hold(on: bool) -> void:
	held = on
	freeze = on
	collision_layer = 0 if on else Layers.PROP
	look.shown = not on
	if on:
		linear_velocity = Vector3.ZERO


func catch_in_net() -> void:
	netted = true
	_material.bounce = 0.05


func note(by: Fighter) -> void:
	last_by = by
	if by.team >= 0:
		last_of[by.team] = by
		last_at[by.team] = now


## Strikes calls this once it has pushed us. Its push is the same for every loose thing; ours is not.
func struck(by: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	if held or netted or _struck_by == by and now - last_blow < 0.3:
		return
	_struck_by = by
	var shot: Array = SHOTS.get(move, SHOTS.punch)
	var stick := by.stick()
	var aim := stick.normalized() if stick.length() > 0.35 else direction
	var away := _flat(global_position - by.center()).normalized()
	# Where you point, a little where you stand. Never back through yourself.
	var way := (aim * 0.8 + away * 0.3).normalized() if aim.dot(away) > 0.0 else away
	if not by.is_bot:
		way = _helped(way, by.team)
	var speed: float = power * float(shot[0])
	# Hit from underneath it climbs, hit on top it is driven down.
	var under := clampf(1.0 + (global_position.y - point.y) * 0.9, 0.25, 1.7)
	var lift: float = float(shot[1]) * under * clampf(power / 8.0, 0.7, 1.25)
	lift = minf(lift, 10.0)
	if move == &"dropkick" and global_position.y > 1.6:
		# A volley in the air goes flat and hard.
		lift *= 0.35
		speed *= 1.12
	# Meeting a ball that comes at you sends it back harder.
	speed += maxf(0.0, -_was.dot(way)) * 0.3
	var side := _flat(_was) - way * _flat(_was).dot(way)
	var after := (way * speed + side * 0.18 + Vector3.UP * lift).limit_length(FASTEST)
	_go(after)
	angular_velocity = Vector3.UP.cross(way) * speed / RADIUS * (-0.35 if lift > 5.0 else 0.8) + Vector3.UP * aim.cross(away).y * 9.0
	note(by)
	last_blow = now
	_rests[by] = 0.45
	var strength := clampf(speed / 21.0, 0.15, 1.0)
	look.squash(way, 0.14 + 0.3 * strength)
	look.blaze(speed, by.team)
	Bus.mode_moment.emit(&"ball_smash" if speed > 15.5 else &"ball_kick", global_position - way * RADIUS, strength)
	kicked.emit(by, move, speed)


## A shot that would only just miss is bent halfway back into the mouth.
func _helped(way: Vector3, team: int) -> Vector3:
	if team < 0:
		return way
	var goal := ParkMap.goal_way(team) * ParkMap.line
	var far := goal - global_position.x
	if way.x * signf(far) < 0.35:
		return way
	var cross := global_position.z + way.z / way.x * far
	var room := ParkMap.mouth - 0.5
	var miss := cross - clampf(cross, -room, room)
	if absf(miss) < 0.01 or absf(miss) > 1.8:
		return way
	return Vector3(far, 0, cross - miss * HELP - global_position.z).normalized()


func _go(speed: Vector3) -> void:
	linear_velocity = speed
	_was = speed


func _physics_process(delta: float) -> void:
	now += delta
	_quiet -= delta
	for who: Fighter in _rests.keys():
		_rests[who] -= delta
		if _rests[who] <= 0.0:
			_rests.erase(who)
	if held:
		return
	_find_blows()
	var speed := linear_velocity
	if netted:
		speed *= exp(-3.2 * delta)
	elif global_position.y < RADIUS + 0.06:
		# Felt on felt: rolling costs a little.
		var drag := exp(-0.42 * delta)
		speed.x *= drag
		speed.z *= drag
	speed = _dribbled(speed)
	if speed != linear_velocity:
		linear_velocity = speed.limit_length(FASTEST)
	_was = linear_velocity


## Blows that are on their way through where the ball is.
func _find_blows() -> void:
	for fighter in Fighter.all:
		var strikes := fighter.strikes
		if strikes.move == &"" or fighter.state != Fighter.State.ACTIVE or strikes._hit.has(self):
			continue
		if strikes.time < strikes._tune.extend - 0.02 or strikes.time > strikes._tune.end:
			continue
		var gap := global_position - fighter.center()
		var flat := _flat(gap)
		if flat.length() - RADIUS > (REACH_BOT if fighter.is_bot else REACH) - 0.3 or absf(gap.y) > RADIUS + 0.75 or flat.normalized().dot(fighter.forward()) < 0.35:
			continue
		strikes._hit.append(self)
		var way := fighter.forward()
		var power: float = (strikes._tune.power + strikes._bonus + 0.45 * clampf(fighter.driver.flow.dot(way), 0.0, 7.0)) * (0.66 + 0.0034 * strikes._energy)
		struck(fighter, strikes.move, power, global_position - flat.normalized() * RADIUS + Vector3.DOWN * 0.1, way)


## Running into it keeps it rolling just ahead of you, without losing your stride.
func _dribbled(speed: Vector3) -> Vector3:
	for fighter in Fighter.all:
		if not fighter.in_control() or _rests.has(fighter) or fighter.state == Fighter.State.HANGING or fighter.strikes.is_quick():
			continue
		var feet := fighter.driver.global_position
		var gap := _flat(global_position - feet)
		var far := gap.length()
		if far > RADIUS + FighterDriver.RADIUS + 0.09 or far < 0.2 or global_position.y - feet.y > 1.9 or feet.y - global_position.y > 0.3:
			continue
		var way := gap / far
		var pace := _flat(fighter.driver.flow)
		var into := pace.dot(way)
		if into < 0.6:
			continue
		# Mostly out of the way, partly where the runner is heading, so it can be steered.
		var line := (way * 0.55 + pace.normalized() * 0.45).normalized()
		var wanted := into * 1.1 + 0.25
		var has := speed.dot(line)
		# A ball that comes in hard is met, not pocketed.
		if has < wanted and has > -5.0:
			speed += line * (wanted - has)
			note(fighter)
			if wanted - has > 2.0 and _quiet <= 0.0:
				_quiet = 0.2
				Bus.mode_moment.emit(&"ball_nudge", global_position - way * RADIUS, clampf((wanted - has) / 14.0, 0.05, 0.4))
	return speed


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if held:
		return
	for index in state.get_contact_count():
		var other := state.get_contact_collider_object(index) as Node
		if other == null:
			continue
		var normal := state.get_contact_local_normal(index)
		var fighter := RuinsBell.fighter_of(other)
		if fighter:
			_meet.call_deferred(fighter, _was)
		elif other.is_in_group(&"bumper"):
			park.call_deferred(&"bump_ball", other)
		else:
			var hard := -_was.dot(normal)
			if hard > 2.2 and _quiet <= 0.0:
				_quiet = 0.09
				_thump.call_deferred(normal, hard, state.get_contact_collider_position(index))


func _thump(normal: Vector3, hard: float, point: Vector3) -> void:
	look.squash(-normal, clampf(hard / 24.0, 0.05, 0.34))
	var wall := absf(normal.y) < 0.5
	Bus.mode_moment.emit(&"ball_bounce", point, clampf(hard / 20.0, 0.04, 0.8))
	if wall and park:
		park.call(&"touch_net", point, normal, hard)


## An animal in the way. Slow, it just bounces off them; fast, it bowls them over; a flying body kicks it.
func _meet(fighter: Fighter, was: Vector3) -> void:
	if held or not is_instance_valid(fighter) or fighter.state == Fighter.State.OUT or _rests.has(fighter):
		return
	var away := (fighter.center() - global_position)
	var flat := _flat(away).normalized()
	var theirs := fighter.velocity()
	if fighter.is_limp():
		var closing := (theirs - was).dot(-away.normalized())
		if theirs.length() > 4.5 and closing > 4.0:
			_rests[fighter] = 0.6
			var way := (_flat(theirs).normalized() * 0.7 - flat * 0.5).normalized()
			_go((way * clampf(theirs.length() * 1.25, 6.0, 16.0) + Vector3.UP * 2.8))
			if fighter.last_hit_by and is_instance_valid(fighter.last_hit_by):
				note(fighter.last_hit_by)
			look.squash(way, 0.25)
			Bus.mode_moment.emit(&"ball_kick", global_position, 0.55)
		return
	var closing := (was - theirs).dot(away.normalized())
	if closing < 2.5:
		return
	_rests[fighter] = 0.35
	var shooter := last_by
	var home := -ParkMap.goal_way(fighter.team)
	var at_line: bool = shooter and shooter.team != fighter.team and was.x * home > 6.0 and global_position.x * home > ParkMap.line - 3.4 and absf(global_position.z) < ParkMap.wide
	if at_line:
		denied.emit(shooter)
	if fighter.is_guarding() and flat.dot(fighter.forward()) < -0.3:
		# A save. A perfect one sends it back where the keeper looks.
		var perfect := fighter.strikes.perfect
		var back := (fighter.forward() * 0.75 - flat * 0.25).normalized()
		_go(back * clampf(closing * (1.05 if perfect else 0.6), 5.0, 21.0) + Vector3.UP * (2.6 if perfect else 3.4))
		note(fighter)
		last_blow = now
		if perfect:
			look.blaze(17.0, fighter.team)
		look.squash(back, 0.3)
		Bus.blocked.emit(fighter, shooter if shooter and not fighter.is_ally(shooter) else null, clampf(closing * 0.6, 3.0, 11.0), global_position + flat * RADIUS, perfect)
		saved.emit(fighter)
		Bus.mode_moment.emit(&"ball_save", global_position, clampf(closing / 18.0, 0.3, 1.0))
		return
	if at_line:
		saved.emit(fighter)
	note(fighter)
	var speed := was.length()
	if speed > HURTS_FROM and closing > HURTS_FROM - 1.0 and shooter != fighter:
		var power := clampf(3.2 + (closing - HURTS_FROM) * 0.72, 3.2, 11.0)
		if fighter.take_hit(shooter, &"prop", power, global_position + away.normalized() * RADIUS, (_flat(was).normalized() * 1.4 + flat).normalized()):
			# It goes on over whoever it flattened, slower.
			_go(_flat(was) * (0.5 if power > Tuning.KO_POWER else -0.25) + Vector3.UP * 3.2)
	if _quiet <= 0.0:
		_quiet = 0.12
		look.squash(flat, clampf(closing / 26.0, 0.06, 0.3))
		Bus.mode_moment.emit(&"ball_bounce", global_position + flat * RADIUS, clampf(closing / 18.0, 0.06, 0.8))


## Where it will be, for bots. Good enough on the ground; in the air it follows the arc.
func ahead(seconds: float) -> Vector3:
	var at := global_position + linear_velocity * seconds
	at.y = maxf(RADIUS, global_position.y + linear_velocity.y * seconds - 0.5 * Tuning.GRAVITY * gravity_scale * seconds * seconds)
	at.x = clampf(at.x, -ParkMap.line - 1.5, ParkMap.line + 1.5)
	at.z = clampf(at.z, -ParkMap.side + RADIUS, ParkMap.side - RADIUS)
	return at


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0, vector.z)
