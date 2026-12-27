class_name BirthdayCake
extends RigidBody3D
## A big, top-heavy order on a counterbalanced tray. Two pairs of paws can
## carry it much faster. Passes are ballistic, and can be caught, fumbled,
## blocked by the counter, or thrown straight through the serving hatch.

signal taken(who: Fighter, first: bool)
signal caught(who: Fighter, sender: Fighter)
signal spilled
signal returned

const R := 0.735
const H := 0.64
const REACH := 13.1
const RESET_TIME := 13.0

var ready_to_take := false
var stolen := false
var dropped := false
var by: Fighter
var sender: Fighter
var receiver: Fighter
var landing := Vector3.INF
var air := 0.0
var art: MeshInstance3D
var home := Vector3.ZERO

var _map: Bakery
var _idle := 0.0
var _release := 0.0
var _pass_time := 0.0
var _must_land := false
var _away := 0.0
var _up := 0.0
var _bounce := 0.0
var _served_from := Vector3.ZERO


func build(map: Bakery) -> void:
	_map = map
	home = map.cake + Vector3.UP * (H + 0.024)
	name = "BirthdayCake"
	add_to_group(&"shared")
	collision_layer = Layers.PROP
	collision_mask = Layers.PROP | Layers.WORLD
	mass = 12.0
	continuous_cd = true
	can_sleep = false
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	angular_damp = 3.6
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	max_contacts_reported = 5
	contact_monitor = true
	var tray := PhysicsMaterial.new()
	tray.friction = 0.85
	tray.bounce = 0.18
	physics_material_override = tray
	Playset.drum(self, Vector3.ZERO, R, H * 2)
	art = map.art.prop(self, &"gateau", Vector3.DOWN * H, 0.0, 1.24, false)
	Bus.grabbed.connect(_grabbed)
	Bus.released.connect(_released)
	Bus.thrown.connect(_thrown)
	reset()


func reset() -> void:
	ready_to_take = false
	collision_layer = Layers.PROP
	collision_mask = Layers.PROP | Layers.WORLD
	show()
	stolen = false
	dropped = false
	by = null
	freeze = true
	_place(home)


func _place(at: Vector3) -> void:
	_clear_flight()
	_must_land = false
	_idle = 0
	_away = 0
	_release = 0
	_up = 0.0
	_bounce = 0.0
	art.scale = Vector3.ONE * 1.24
	art.rotation = Vector3.ZERO
	art.position = Vector3.DOWN * H
	for animal in Fighter.all:
		if animal.grip.prop == self:
			animal.grip.let_go(0.1, true)
	Crowd.land(self)
	global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), at)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()


func open() -> void:
	ready_to_take = true
	freeze = false
	sleeping = false
	linear_velocity = Vector3.UP * 2.4


func carrier() -> Fighter:
	return Grip._who_holds(self)


func helping() -> bool:
	for fighter in Fighter.all:
		if fighter.grip.prop == self and fighter.grip.helping:
			return true
	return false


func may_grab(who: Fighter) -> bool:
	return ready_to_take and who.team == 0 and _release <= 0.0 and not receiver


## Lift the tray over the carrier’s head so they can see over the counter
## and keep a face visible to the other camera. Present the rim to a helper
## as soon as the second player reaches for it. Neither stick is redirected.
func hoist() -> float:
	return smoothstep(0.0, 1.0, _up)


func _share(who: Fighter) -> bool:
	for pal in Fighter.all:
		if not who.is_ally(pal) or pal.state != Fighter.State.ACTIVE:
			continue
		if pal.grip.prop == self:
			return true
		var gap := who.center() - pal.center()
		if pal.intent.grab and not pal.grip.is_busy() and gap.length_squared() < 10.89 and gap.dot(pal.forward()) >= -0.29:
			return true
	return false


func carried_at(who: Fighter) -> Vector3:
	var raised := hoist()
	var height := lerpf(1.08, 2.51 + who.skin.hat_height() * 0.43, raised)
	var reach := lerpf(1.15, 0.22, raised)
	return who.driver.global_position + who.forward() * reach + Vector3.UP * height


func pace() -> float:
	return 1.22 if helping() else 0.91


func toil() -> float:
	return 1.25 if helping() else 2.7


func _grabbed(who: Fighter, target: Node3D) -> void:
	if target != self or who.grip.helping:
		return
	var first := not stolen
	stolen = true
	_bounce = 0.42
	by = who
	_must_land = false
	_idle = 0.0
	taken.emit(who, first)


func _released(who: Fighter, target: Node3D) -> void:
	if target == self and who == by:
		_must_land = true


func aim(who: Fighter) -> Fighter:
	if helping():
		return null
	var steer := who.stick()
	var way := steer.normalized() if steer.length() > 0.35 else who.forward()
	for pal in Fighter.all:
		if not who.is_ally(pal) or not pal.grip.can_receive():
			continue
		var gap := pal.center() - who.center()
		gap.y = 0.0
		if gap.length() >= 3.4 and gap.length() <= REACH and way.dot(gap.normalized()) > (0.84 if steer.length() > 0.35 else 0.96):
			return pal
	return null


func _thrown(who: Fighter, target: Node3D, _power: float) -> void:
	if target != self:
		return
	by = who
	_must_land = true
	_release = 0.14
	var pal := aim(who)
	if not pal:
		return
	sender = who
	receiver = pal
	_pass_time = clampf(0.34 + global_position.distance_to(pal.center()) * 0.052, 0.48, 1.02)
	air = _pass_time + 0.17
	var lead := (pal.velocity() * Vector3(1, 0, 1) * _pass_time).limit_length(3.3)
	landing = pal.center() + lead + Vector3.UP * 0.11
	linear_velocity = (landing - global_position) / _pass_time + Vector3.UP * (Tuning.GRAVITY * _pass_time * 0.5)
	angular_velocity = Vector3.UP * 4.3
	Crowd.land(self)
	Bus.mode_moment.emit(&"king_pass", global_position, 0.82)


func _clear_flight() -> void:
	air = 0.0
	receiver = null
	sender = null
	landing = Vector3.INF


func _fly(dt: float) -> void:
	air -= dt
	if air <= 0 or receiver.state == Fighter.State.OUT:
		_clear_flight()
		return
	var flying := _pass_time + 0.17 - air
	if flying < 0.095:
		return
	if get_contact_count() > 0:
		_clear_flight()
		return
	var to := receiver.center() - global_position
	if to.length() < 1.68 and absf(to.y) <= 1.26 and receiver.is_held(Fighter.GRAB):
		if receiver.driver.look(receiver.center(), global_position, Layers.WORLD).is_empty() and receiver.grip.catch_prop(self):
			linear_velocity = receiver.velocity()
			angular_velocity = Vector3.ZERO
			caught.emit(receiver, sender)
			Bus.mode_moment.emit(&"king_catch", global_position, 0.91)
			_clear_flight()


func delivered() -> bool:
	if not stolen or not by or not ready_to_take:
		return false
	var gap := global_position - _map.van
	return gap.y >= 0.13 and gap.y <= 2.91 and Vector2(gap.x, gap.z).length() <= _map.van_radius


## The point is already theirs. The receipt takes less than a second and
## lives on the same timeline as the winning clip. Never move the driver.
func serve() -> void:
	ready_to_take = false
	for who in Fighter.all:
		if who.grip.prop == self:
			who.grip.let_go(0.2, true)
	Crowd.land(self)
	_clear_flight()
	_served_from = position
	freeze = true
	collision_layer = 0
	collision_mask = 0


func receipt(t: float) -> void:
	position = _served_from.lerp(_map.van + Vector3(-2.13, 1.67, 0), smoothstep(0.0, 1.0, t))
	position.y += 0.68 * sin(PI * t)
	art.scale = Vector3.ONE * (1.24 - 1.18 * smoothstep(0.39, 1.0, t))
	art.position.y = -H * (art.scale.y / 1.24)
	art.rotation.y = -1.21 * t
	visible = t < 1.0


## An elbow or a teammate's shoulder can keep it in play. Contact with
## the furniture or deck is a spill. Ignore the paws that just let go.
func _hit_floor() -> bool:
	if get_contact_count() > 0:
		for object in get_colliding_bodies():
			if object is StaticBody3D:
				return true
	return false


func advance(dt: float) -> void:
	if not ready_to_take:
		return
	_release = maxf(0.0, _release - dt)
	if receiver:
		_fly(dt)
	var who := carrier()
	_up = move_toward(_up, 1.0 if who and not _share(who) else 0.0, dt * 3.4)
	_bounce = maxf(0.0, _bounce - dt)
	var press := _bounce * 0.16 * sin(28.0 * _bounce)
	art.scale = Vector3(1.0 + press * 0.5, 1.0 - press, 1.0 + press * 0.5) * 1.24
	art.rotation.z = lerpf(art.rotation.z, clampf(linear_velocity.x * 0.011, -0.096, 0.096), 15.0 * dt)
	art.rotation.x = lerpf(art.rotation.x, clampf(-linear_velocity.z * 0.011, -0.096, 0.096), 15.0 * dt)
	if who:
		by = who
		_idle = 0
		_must_land = false
		return
	if helping():
		return
	if global_position.y < -1.8:
		_away += dt
	else:
		_away = 0.0
	if stolen and not dropped and not delivered() and (_away > 0.0 or _must_land and _release <= 0.0 and _hit_floor()):
		dropped = true
		spilled.emit()
	if global_position.distance_to(home) > 0.9:
		_idle += dt
	else:
		_idle = 0.0
	if _away > 0.2 or _idle >= RESET_TIME:
		_place(home + Vector3.UP * 2.2)
		returned.emit()
