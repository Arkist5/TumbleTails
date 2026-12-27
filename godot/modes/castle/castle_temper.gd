class_name CastleTemper
extends RefCounted
## Feeding is a bet. A heavy king is slow to steal, but the belch knocks
## over guards as well as raiders. It waits politely for a pass to finish.

signal burst(knocked: int, blocked: int)

const FULL := 3
const WARNING := 1.35
const FIRST := 7.2
const AGAIN := 12.6
const RANGE := 3.5

var king: CastleKing
var ring := WarningRing.new()
var left := FIRST
var warning := 0.0


func _init(for_king: CastleKing) -> void:
	king = for_king
	king.add_child(ring)


func reset() -> void:
	left = FIRST
	cancel()


func cancel() -> void:
	ring.hide()
	warning = 0.0
	king.look.prepare_burp(0.0)


func radius() -> float:
	return RANGE + (0.65 if king.bites == CastleKing.MOST else 0.0)


func threatened(who: Fighter) -> bool:
	return ring.visible and who.center().distance_squared_to(king.global_position) < radius() * radius()


func advance(delta: float) -> void:
	if king.bites < FULL:
		if warning > 0.0 or left != FIRST:
			reset()
		return
	if king.is_flying():
		ring.hide()
		return
	var before := left
	left -= delta
	if left >= WARNING:
		return
	if before >= WARNING:
		Bus.mode_moment.emit(&"king_hiccup", king.global_position, 0.8)
	warning = clampf(1.0 - left / WARNING, 0.0, 1.0)
	if left > 0.0:
		king.look.prepare_burp(warning)
		var at := king.global_position
		at.y = _floor(at)
		if is_finite(at.y):
			ring.trace(at, radius(), warning, _floor)
		else:
			ring.hide()
		return
	left = AGAIN + (3.0 if king.bites < CastleKing.MOST else 0.0)
	cancel()
	_belch()


func _floor(at: Vector3) -> float:
	return CastleMap.floor_at(at.x, at.z, king.global_position.y + 0.65)


func _belch() -> void:
	var at := king.global_position
	king.look.burp()
	Bus.mode_moment.emit(&"king_burp", at, 1.0)
	ToyFx.ring(at - Vector3.UP * king.radius() * 0.55, radius())
	ToyFx.soap(at, king.radius() * 1.06)
	var knocked := 0
	var blocked := 0
	for fighter in Fighter.all:
		if fighter.state in [Fighter.State.OUT, Fighter.State.RECOVERING] or fighter.safe > 0.0:
			continue
		var away := fighter.center() - at
		if absf(away.y) > 1.8:
			continue
		away.y = 0.0
		var far := away.length()
		if far >= radius():
			continue
		if not king.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				at, fighter.center(), Layers.WORLD)).is_empty():
			continue
		var way := away.normalized() if far > 0.05 else -fighter.forward()
		if fighter.roll > 0.1 or fighter.is_guarding() and fighter.forward().dot(way) < -0.1:
			blocked += 1
			ToyFx.glint(fighter.center() - way * 0.28, Look.SUN)
			continue
		var strength := 1.0 - smoothstep(0.45, radius(), far)
		if strength > 0.35 and fighter.state == Fighter.State.ACTIVE and not fighter.hand.trap:
			# A pratfall with a quick recovery, even for the nearest carrier.
			fighter.hurt.bounce(null, way, 6.5 + 6.0 * strength)
			knocked += 1
		elif fighter.take_hit(null, &"burp", 3.5 + 3.5 * strength, fighter.center(), way + Vector3.UP * 0.24):
			knocked += 1
	if not king.carrier():
		king.linear_velocity = king.linear_velocity.limit_length(2.5) + Vector3.UP * 2.65
	burst.emit(knocked, blocked)
