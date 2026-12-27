class_name CastlePiper
extends CastleLauncher
## One cream cannon on each bank. It leads a runner at the moment it
## is struck. The shot can be dodged, blocked or stopped by scenery.

const LIMIT := 20.5
const MUZZLE := 1.23
const SIZE := 0.44
const SPLASH := 1.65
const MELT := 2.7

var puff := SiegeLook.new()
var splat := SiegeLook.new()
var ring := WarningRing.new()
var aim := Vector3.ZERO
var direction := Vector3.FORWARD
var flying := false
var sticky := 0.0
var _normal := Vector3.ZERO
var _start := Vector3.ZERO
var _velocity := Vector3.ZERO
var _pitch := 0.0
var _duration := 0.0
var _age := 0.0
var _query := PhysicsShapeQueryParameters3D.new()


func setup(side: int) -> void:
	windup = 0.52
	refill = 5.6
	position = CastleMap.at(side, CastleMap.CANNON)
	var barrel := CylinderShape3D.new()
	barrel.height = 1.47
	barrel.radius = 0.78
	mount(&"cannon", side, barrel, 0.74)
	_normal = Vector3(-CastleMap.way(team), 0, -0.33).normalized()
	for piece in [puff, splat]:
		piece.top_level = true
		piece.hide()
		add_child(piece)
	puff.setup(&"puff", side)
	splat.setup(&"splat", side)
	add_child(ring)
	var ball := SphereShape3D.new()
	ball.radius = SIZE * 0.88
	_query.shape = ball
	_query.collision_mask = Layers.WORLD
	_query.exclude = [get_rid()]
	reset()


func reset() -> void:
	super()
	_age = 0.0
	sticky = 0.0
	flying = false
	direction = _normal
	look.rotation.y = atan2(direction.x, direction.z)
	puff.hide()
	splat.hide()
	ring.hide()


func pick(aimed := Vector3.ZERO) -> Fighter:
	var best: Fighter
	var least := INF
	for fighter in Fighter.all:
		if fighter.team == team or fighter.state in [Fighter.State.OUT, Fighter.State.RECOVERING] or fighter.safe > 0.0:
			continue
		var gap := fighter.center() - global_position
		if gap.y > 4.8 or gap.y < -1.2:
			continue
		gap.y = 0.0
		var far := gap.length()
		if far < 2.6 or far > LIMIT or gap.dot(_normal) < 0.19 * far:
			continue
		var cost := far - 4.0 * _normal.dot(gap / far) - 9.0 * aimed.dot(gap / far)
		if fighter.holding() is CastleKing:
			cost -= 11.0
		if fighter.is_limp():
			cost += 4.0
		if cost < least:
			least = cost
			best = fighter
	return best


func _floor(at: Vector3) -> float:
	return CastleMap.floor_at(at.x, at.z, at.y + 1.35)


func threatened(who: Fighter) -> bool:
	return (running or flying) and who.team != team and who.global_position.distance_squared_to(aim) < SPLASH * SPLASH


func _lock_on() -> void:
	var wanted := pick(by.stick())
	aim = global_position + _normal * 15.5
	if wanted:
		var lead := wanted.velocity()
		lead.y = 0.0
		aim = wanted.global_position + (lead * 0.63).limit_length(2.8)
		if not is_finite(_floor(aim)):
			aim = wanted.global_position
	var floor_y := _floor(aim)
	aim.y = floor_y if is_finite(floor_y) else CastleArena.RIVER_DEEP
	var gap := aim - global_position
	gap.y = 0.0
	direction = gap.normalized() if gap.length() > 0.1 else _normal
	_duration = clampf((gap.length() - 0.8) / 17.5, 0.4, 1.12)
	_pitch = 0.16
	# Match the muzzle to the starting tangent even on a high shot.
	for iteration in 4:
		_start = global_position + Vector3.UP * SiegeLook.GUN + (direction * cos(_pitch) + Vector3.UP * sin(_pitch)) * MUZZLE
		_velocity = (aim + Vector3.UP * SIZE - _start) / _duration + Vector3.UP * Tuning.GRAVITY * _duration * 0.5
		_pitch = clampf(atan2(_velocity.y, _velocity.dot(direction)), -0.14, 0.72)


func _fire() -> void:
	flying = true
	_age = 0.0
	puff.global_transform = Transform3D(Basis(Vector3.UP, atan2(direction.x, direction.z)), _start)
	puff.reset_physics_interpolation()
	puff.show()
	ToyFx.cream(_start, direction * 2.6, 6)


func _step(delta: float) -> void:
	var target := direction if running or flying else _normal
	var blend := 1.0 - exp(-delta * (11.5 if running else 2.6))
	look.rotation.y = lerp_angle(look.rotation.y, atan2(target.x, target.z), blend)
	var tilt := smoothstep(0.0, 0.63, charge) if running else (1.0 - smoothstep(0.0, 0.52, _age) if flying else 0.0)
	look.pose(full, charge, 0.0, kick, _pitch * tilt)
	if flying:
		_move_shot(delta)
	if running or flying:
		var amount := (charge * windup if running else windup + _age) / (windup + _duration)
		ring.trace(aim, SPLASH, amount, _floor)
	if sticky > 0.0:
		_patch(delta)


func _move_shot(delta: float) -> void:
	_age += delta
	var here := _start + _velocity * _age - Vector3.UP * (0.5 * Tuning.GRAVITY * _age * _age)
	puff.global_position = here
	puff.rotation.y += 11.0 * delta
	puff.rotation.x = sin(_age * 13.0) * 0.27
	_query.transform = Transform3D(Basis.IDENTITY, here)
	if _age >= _duration or not get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty():
		_burst(here)
		return
	for fighter in Fighter.all:
		if fighter.team == team or fighter.state == Fighter.State.OUT or fighter.safe > 0.0:
			continue
		var gap := here - fighter.center()
		gap.y -= clampf(gap.y, -0.38, 0.63)
		if gap.length_squared() < 0.72:
			_burst(here)
			return


func _burst(here: Vector3) -> void:
	flying = false
	puff.hide()
	ring.hide()
	ToyFx.cream(here, direction + Vector3.UP * 2.9, 15)
	Bus.mode_moment.emit(&"cream_splat", here, 1.0)
	for fighter in Fighter.all:
		if fighter.team == team or fighter.state == Fighter.State.OUT:
			continue
		var gap := fighter.center() - here
		if absf(gap.y) > 1.8:
			continue
		gap.y = 0.0
		if gap.length() > SPLASH:
			continue
		var ray := PhysicsRayQueryParameters3D.create(here, fighter.center(), Layers.WORLD)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		var power := lerpf(7.6, 3.2, smoothstep(0.45, SPLASH, gap.length()))
		if fighter.take_hit(by, &"cream", power, fighter.center() - direction * 0.26, direction + Vector3.UP * 0.18, true):
			fighter.hand.cream(1.15 if power > 5.0 else 0.65)
			landed.emit(kind, by, fighter)
	var ground := _floor(here)
	if not is_finite(ground) or absf(here.y - ground) > 2.6:
		return
	sticky = MELT
	var spot := Vector3(here.x, ground, here.z)
	var front := _floor(spot + Vector3.RIGHT * 0.15)
	var pitch := atan2(front - ground, 0.15) if is_finite(front) and absf(front - ground) < 0.16 else 0.0
	splat.global_transform = Transform3D(Basis(Vector3.BACK, pitch), spot + Vector3.UP * 0.02)
	splat.reset_physics_interpolation()
	splat.show()


func _patch(delta: float) -> void:
	sticky = maxf(0.0, sticky - delta)
	var size := smoothstep(0.0, 0.32, sticky) * (1.34 + 0.33 * sin((MELT - sticky) * 19.0) * exp((sticky - MELT) * 4.0))
	splat.scale = Vector3.ONE * maxf(0.01, size)
	splat.visible = sticky > 0.0
	for fighter in Fighter.all:
		if fighter.is_grounded() and fighter.global_position.distance_to(splat.global_position) < 0.68 * size:
			fighter.hand.slick = maxf(fighter.hand.slick, 0.14)
