class_name ToyRocket
extends Toy
## Ride-on rocket. It waits on the back like a rucksack; punch, and you are on it. It steers, it flies over
## gaps, and it knocks over whoever is in the way. Punch again to hop off and let it go on by itself: that
## is a bomb. Staying on until the wall comes is one too.

const SEAT := Vector3(0, 0.12, 0.02)

var _on_back := Transform3D(Basis(Vector3.RIGHT, -PI / 2 - 0.12).scaled(Vector3.ONE * 0.78), Vector3(0, 0.78, -0.42))
var _chest := -1
var _riding := false
var _age_ride := 0.0
var _was := Vector3.ZERO
var _from := 0.0
var _mount := 0.0
var _nose := 0.0
var _bank := 0.0
var _heading := 0.0
var _flame: MeshInstance3D
var _look: MeshInstance3D
var _burn := 0.0
var _smoke := 0.0


func build() -> void:
	title = "Rocket!"
	hue = Color("ff6a5a")
	uses = 1
	_look = ToyArt.part(&"rocket")
	art.add_child(_look)
	_flame = make_flame()
	_look.add_child(_flame)
	rest = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.64)
	_add_can(0.36, 1.3)


static func make_flame() -> MeshInstance3D:
	var flame := ToyArt.part(&"rocket_flame", Vector3(0, 0, -0.6))
	flame.visible = false
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.set_instance_shader_parameter(&"flash", 1.0)
	return flame


func pose() -> StringName:
	return &""


func is_perched() -> bool:
	return true


func perch(base: Transform3D) -> Transform3D:
	return _between(base * _on_back, base)


## Strapped to the chest, whatever the chest is doing.
func _drawn() -> Transform3D:
	var bones := user.skin.skeleton
	if _chest < 0:
		_chest = bones.find_bone(&"chest")
	var base := bones.global_transform
	var chest := bones.get_bone_global_pose(_chest) * bones.get_bone_global_rest(_chest).affine_inverse()
	return _between(base * chest * _on_back, base)


## From the back round the side to under the seat.
func _between(back: Transform3D, base: Transform3D) -> Transform3D:
	if _mount <= 0.0:
		return back
	var under := base * Transform3D(Basis(Vector3.RIGHT, -_nose) * Basis(Vector3.BACK, _bank), SEAT)
	var t := smoothstep(0.0, 1.0, _mount)
	var at := back.interpolate_with(under, t)
	at.origin += base.basis * Vector3(0.75, 0.25, 0.0) * sin(t * PI)
	return at


func pace() -> float:
	return 0.3 if busy else 1.0


func agility() -> float:
	return 0.0 if busy else 1.0


## Off the edge with this on your back? Then use it.
func flies() -> bool:
	return true


func begin() -> void:
	_riding = false
	var way := user.hand.aim(9.0, 0.35)
	user.facing = atan2(way.x, way.z)
	user.motion.play(&"toy_mount", SIDE)


func use(dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.ROCKET
	_mount = minf(1.0, clock / t.load)
	if not _riding:
		if not user.is_grounded():
			user.driver.flow.y = maxf(user.driver.flow.y, -0.8)
		if clock < t.load:
			return
		_riding = true
		again = false
		_age_ride = 0.0
		_from = user.global_position.y
		_heading = user.facing
		_was = _tip()
		user.motion.play(&"toy_ride", SIDE)
		user.skin.set_mood(&"happy", t.burns)
		Bus.swung.emit(user, move_id())
		Bus.arena_moment.emit(&"toy_rocket_fly", user.center(), 1.0)
	_age_ride += dt
	_fly(dt, t)


func _tip() -> Vector3:
	return user.global_position + Vector3.UP * 0.45 + user.forward() * 0.75


func _speed_now(t: Dictionary) -> float:
	return lerpf(5.0, t.speed, smoothstep(0.0, 0.35, _age_ride))


func _fly(dt: float, t: Dictionary) -> void:
	var driver := user.driver
	var speed := _speed_now(t)
	# Something stopped it that is not a wall in front: a step, a pot, a rail.
	var stalled := _age_ride > 0.25 and Vector2(driver.flow.x, driver.flow.z).length() < speed * 0.4
	var stick := user.stick()
	var bend := 0.0
	if stick.length() > 0.2:
		bend = clampf(angle_difference(_heading, atan2(stick.x, stick.z)) * 5.0, -t.turns, t.turns)
		_heading += bend * dt
	user.facing = _heading
	_bank = lerpf(_bank, -bend * 0.16, 1.0 - exp(-10.0 * dt))
	var ahead := user.forward()
	var at := user.global_position
	var climb: float = -t.sinks
	var ground := driver.look(at + Vector3.UP * 0.6 + ahead * 0.3, at + ahead * 0.3 + Vector3.DOWN * 3.5)
	if ground:
		climb = clampf((ground.position.y + t.high - at.y) * 8.0, -4.0, t.climbs * 1.4)
	if user.is_held(Fighter.JUMP) and at.y < _from + 2.6:
		climb = maxf(climb, t.climbs)
	_nose = lerpf(_nose, clampf(climb * 0.11, -0.3, 0.42), 1.0 - exp(-8.0 * dt))
	driver.leave_ground()
	driver.flow = ahead * speed + Vector3.UP * (climb + Tuning.GRAVITY * dt)
	user.glide = 0.12
	user.ledge.cooldown = maxf(user.ledge.cooldown, 0.3)
	user.held &= ~Fighter.JUMP
	user.tapped &= ~Fighter.JUMP
	var tip := _tip()
	for other in touching(_was, tip, t.radius):
		other.take_hit(user, move_id(), t.power, skin_point(other, tip), (ahead + Vector3.UP * 0.45).normalized())
		if user == null or not busy:
			return
	strike_things(tip, 0.3, 8.0, ahead)
	_was = tip
	var wall := driver.look(user.center(), user.center() + ahead * 0.95, Layers.WORLD)
	if stalled or wall and wall.normal.dot(ahead) < -0.5:
		_crash(wall.position if wall else tip)
	elif again and _age_ride > 0.12:
		_hop_off(t)
	elif _age_ride > t.burns:
		_burn_out()


## Up and off, and on it goes.
func _hop_off(t: Dictionary) -> void:
	var who := user
	var ahead := who.forward()
	var shot := ToyRocketShot.new(who, ahead * float(t.alone))
	shot.transform = Transform3D(Basis(Vector3.UP, who.facing), who.global_position + Vector3.UP * SEAT.y + ahead * 0.3)
	who.get_parent().add_child(shot)
	who.driver.flow = ahead * _speed_now(t) * float(t.keeps) + Vector3.UP * float(t.hops)
	_part()
	who.glide = 0.2
	who.motion.play(&"roll", 1)
	Bus.jumped.emit(who)


func _crash(at: Vector3) -> void:
	var who := user
	var ahead := who.forward()
	_part()
	who.hurt.tumble(0.6)
	who.body.fling(-ahead * 4.5 + Vector3.UP * 7.0 * ToyDrops.lightness(), Vector3(-ahead.z, 0, ahead.x) * 7.0)
	who.skin.set_mood(&"dizzy", 1.4)
	ToyRocketShot.boom(at - ahead * 0.3, who, who)


func _burn_out() -> void:
	var who := user
	Bus.arena_moment.emit(&"toy_rocket_out", art.global_position, 0.7)
	who.driver.flow = who.forward() * 4.0 + Vector3.UP * 3.5
	finish()
	fall_apart()
	who.motion.stop()


## The rocket is no longer in anybody's paws, and nothing of it is left here.
func _part() -> void:
	var who := user
	finish()
	where = Where.GONE
	user = null
	who.hand.forget(self)
	who.motion.stop()
	queue_free()


func interrupted() -> void:
	if user:
		user.motion.stop()
	if _riding:
		uses = 0


func finish() -> void:
	_riding = false
	_mount = 0.0
	_nose = 0.0
	_bank = 0.0
	super()


func dropped() -> void:
	if uses <= 0:
		fall_apart.call_deferred()


func show_off(delta: float) -> void:
	_burn = move_toward(_burn, 1.0 if _riding else 0.25 if busy and clock > 0.12 else 0.0, delta * 6.0)
	draw_flame(_flame, _burn, _age)
	if _riding:
		_smoke -= delta
		if _smoke <= 0.0:
			_smoke = 0.03
			ToyFx.exhaust(_look.global_transform * Vector3(0, 0, -0.75), -_look.global_basis.z)


static func draw_flame(flame: MeshInstance3D, burn: float, time: float) -> void:
	flame.visible = burn > 0.02
	if flame.visible:
		var beat := 1.0 + 0.16 * sin(time * 71.0) + 0.1 * sin(time * 43.0)
		flame.scale = Vector3(1.0 + 0.12 * sin(time * 57.0), 1.0 + 0.12 * cos(time * 49.0), 1.0) * burn * Vector3(1, 1, beat * 1.05)
