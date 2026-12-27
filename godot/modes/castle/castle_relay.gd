class_name CastleRelay
extends RefCounted
## Call the pass with the stick and Punch. The king travels a real arc, so
## a defender in the lane can take him and a bad throw can hit the wall.

signal passed(thrower: Fighter, receiver: Fighter)
signal caught(thrower: Fighter, receiver: Fighter)

const SHORTEST := 3.4
const ARC_MIN := 0.47
const ARC_MAX := 1.06
const GRACE := 0.16

var king: CastleKing
var target: Fighter
var sender: Fighter
var landing := Vector3.INF
var left := 0.0
var _age := 0.0


func _init(for_king: CastleKing) -> void:
	king = for_king


func reset() -> void:
	target = null
	sender = null
	landing = Vector3.INF
	left = 0.0
	_age = 0.0


func reach() -> float:
	return 15.0 - 1.35 * king.bites


## A nudge points at one friend. Without it the cone is narrower so you
## can still lob him onto the cushion. A joint haul takes both sets of paws.
func aim(who: Fighter, direction := Vector3.ZERO) -> Fighter:
	if king.helpers() > 0:
		return null
	if direction.is_zero_approx():
		direction = who.stick()
	var loose := direction.length_squared() < 0.12
	var line := who.forward() if loose else direction.normalized()
	var best: Fighter
	var least := INF
	for other in Fighter.all:
		if not who.is_ally(other) or not other.grip.can_receive():
			continue
		var gap := other.center() - who.center()
		if absf(gap.y) > 4.3:
			continue
		gap.y = 0.0
		var far := gap.length()
		if far < SHORTEST or far > reach():
			continue
		var facing := gap.dot(line) / far
		if facing < (0.955 if loose else 0.84):
			continue
		var cost := (1.0 - facing) * 42.0 + far * 0.2
		if not other.is_bot and other.is_held(Fighter.GRAB):
			cost -= 1.0
		if cost < least:
			best = other
			least = cost
	return best


func throw_to(who: Fighter) -> float:
	var friend := aim(who)
	if friend == null:
		return 0.0
	sender = who
	target = friend
	_age = 0.0
	var start := king.global_position
	var dt := clampf(0.29 + start.distance_to(friend.center()) * 0.048, ARC_MIN, ARC_MAX)
	# Lead the run at release, never steer in flight. Bots turn to receive.
	var lead := friend.velocity()
	lead.y = 0.0
	lead = (lead * dt).limit_length(1.05 if friend.is_bot else 3.4)
	landing = friend.center() + lead + Vector3.UP * 0.12
	king.linear_damp = 0.0
	king.linear_velocity = (landing - start) / dt + Vector3.UP * (Tuning.GRAVITY * dt * 0.5)
	king.angular_velocity = Vector3.UP * CastleMap.way(who.team) * 4.5
	left = dt + GRACE
	Crowd.land(king)
	king.look.relay()
	passed.emit(who, friend)
	Bus.mode_moment.emit(&"king_pass", start, 0.8)
	return left


func advance(delta: float) -> void:
	if target == null:
		return
	left -= delta
	_age += delta
	if left <= 0.0 or _age > 0.08 and king.get_contact_count() > 0:
		reset()
		return
	if _age < 0.08:
		return
	var nearest: Fighter
	var least := king.radius() + 0.97
	for other in Fighter.all:
		if other == sender or not other.is_held(Fighter.GRAB) or not other.grip.can_receive():
			continue
		var gap := king.global_position - other.center()
		var far := gap.length()
		if far > least or absf(gap.y) > king.radius() + 0.72:
			continue
		if other != target and gap.dot(other.forward()) < -0.22:
			continue
		if not king.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				other.center(), king.global_position, Layers.WORLD)).is_empty():
			continue
		nearest = other
		least = far
	if nearest and nearest.grip.catch_prop(king):
		king.linear_velocity = nearest.velocity()
		king.angular_velocity = Vector3.ZERO
		king.by = nearest
		king.look.caught()
		caught.emit(sender, nearest)
		Bus.mode_moment.emit(&"king_catch" if nearest.team == sender.team else &"king_pick", king.global_position, 0.95)
		reset()
