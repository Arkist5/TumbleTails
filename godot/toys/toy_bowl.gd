class_name ToyBowl
extends Toy
## Bowling ball: heavy to carry, and everybody else is a pin. It stays in play, so whoever gets to it first
## has the next go.

var _rolled := false
var _rolling := false
var _by: Fighter
var _since := 0.0
var _slow := 0.0
var _pins := 0
var _rumble := 0.0
var _met: Array[Fighter] = []


func build() -> void:
	title = "Bowling ball!"
	hue = Color("c77dff")
	uses = ToyTuning.BOWL.uses
	mass = 12.0
	physics_material_override.bounce = 0.5
	physics_material_override.friction = 0.5
	art.add_child(ToyArt.part(&"bowl"))
	level = true
	fit = Transform3D(Basis.IDENTITY, Vector3(0.2, 0.08, 0.16))
	rest = Transform3D(Basis.IDENTITY, Vector3.UP * ToyTuning.BOWL.radius)
	var ball := SphereShape3D.new()
	ball.radius = ToyTuning.BOWL.radius
	_add_shape(ball, Vector3.UP * ToyTuning.BOWL.radius)


func pose() -> StringName:
	return &"toy_lug"


func second_paw() -> Vector4:
	return Vector4(0.3, -0.1, 0.06, 0.9)


func pace() -> float:
	return 0.35 if busy else ToyTuning.BOWL.pace


func agility() -> float:
	return 0.35 if busy else 0.85


## Nobody plucks it out of the air at full tilt, or picks it up when it has had its last roll.
func is_free() -> bool:
	return super() and uses > 0 and (freeze or linear_velocity.length() < 6.0)


func taken() -> void:
	_rolled = false
	_rolling = false
	_by = null


func begin() -> void:
	_rolled = false
	var way := user.hand.aim(8.0, 0.35)
	user.facing = atan2(way.x, way.z)
	user.motion.play(&"toy_bowl", SIDE)


func use(_dt: float, _down: bool) -> void:
	if clock >= ToyTuning.BOWL.load and not _rolled:
		_rolled = true
		_roll()


func _roll() -> void:
	var who := user
	var way := who.hand.aim(9.0, 0.3)
	who.facing = atan2(way.x, way.z)
	uses -= 1
	Bus.swung.emit(who, move_id())
	who.hand.forget(self)
	let_fall(Vector3.ZERO)
	var ahead := 0.75
	var wall := who.driver.look(who.center(), who.center() + way * (ahead + 0.4), Layers.WORLD)
	if wall:
		ahead = 0.1
	global_transform = Transform3D(Basis(Vector3.UP, who.facing), who.global_position + way * ahead + Vector3.UP * 0.12)
	reset_physics_interpolation()
	var fast: float = ToyTuning.BOWL.speed
	linear_velocity = way * fast
	angular_velocity = Vector3(way.z, 0, -way.x) * fast / ToyTuning.BOWL.radius
	who.driver.flow -= way * 1.5
	_set_rolling(who, 0.0)
	Bus.arena_moment.emit(&"toy_bowl_roll", global_position, 0.8)


func landed_at(spot: Vector3) -> void:
	super(spot)
	Bus.arena_moment.emit(&"toy_bowl_drop", spot, 0.8)


## Hit while it lies there, it just rolls away. Kicked hard enough it is a throw.
func struck(by: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	if where == Where.FALLING:
		super(by, move, power, point, direction)
		return
	_lying = 0.0
	var way := Vector3(direction.x, 0, direction.z).normalized()
	linear_velocity = way * (3.0 + power * 0.75) + Vector3.UP * 0.6
	angular_velocity = Vector3(way.z, 0, -way.x) * linear_velocity.length() / ToyTuning.BOWL.radius
	_set_rolling(by, 0.3)
	Bus.arena_moment.emit(&"toy_bowl_drop", global_position, 0.6)


func _set_rolling(by: Fighter, since: float) -> void:
	_by = by
	_rolling = true
	_since = since
	_slow = 0.0
	_pins = 0
	_met.clear()
	linear_damp = 0.32
	angular_damp = 0.1
	# It bowls people over by itself; bumping into their arms and legs would only throw it off its line.
	for fighter in Fighter.all:
		for body in fighter.body.bodies:
			add_collision_exception_with(body)


## The middle of the ball, wherever its underside has got to.
func _middle() -> Vector3:
	return global_transform * (Vector3.UP * ToyTuning.BOWL.radius)


func _lie(dt: float) -> void:
	if not _rolling:
		linear_damp = 1.6
		angular_damp = 5.0
		_lying += dt
		_speed = linear_velocity.y
		if _lying > ToyTuning.LYING:
			fall_apart(true)
		return
	var before := _middle() - linear_velocity * dt
	_since += dt
	_lying = 0.0
	var fast := linear_velocity.length()
	_rumble += dt
	if _rumble > 1.8 and fast > 5.0:
		_rumble = 0.0
		Bus.arena_moment.emit(&"toy_bowl_roll", global_position, 0.4)
	if fast < 1.3:
		_slow += dt
		if _slow > 0.25:
			_rolling = false
			if uses <= 0:
				fall_apart()
			return
	else:
		_slow = 0.0
	if fast > ToyTuning.BOWL.meets:
		_knock_down(before, _middle(), fast)


func _knock_down(from: Vector3, to: Vector3, fast: float) -> void:
	var t: Dictionary = ToyTuning.BOWL
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or _met.has(other) or other == _by and _since < 0.6 or is_instance_valid(_by) and _by.is_ally(other):
			continue
		if other.center().distance_squared_to(to) > 4.0:
			continue
		var close := INF
		for part in Ragdoll.COUNT:
			close = minf(close, other.body.sweep(part, from, to))
		if close > t.radius + 0.04:
			continue
		_met.append(other)
		var way := Vector3(linear_velocity.x, 0, linear_velocity.z).normalized()
		var by := _by if is_instance_valid(_by) and _by != other else null
		if other.take_hit(by, move_id(), minf(t.power, fast * 1.05), to, (way + Vector3.UP * 0.55).normalized()):
			_pins += int(other.is_limp())
			linear_velocity *= t.keeps
			Bus.arena_moment.emit(&"toy_bowl_hit", to, 0.9)
			if _pins >= 2 and other.is_limp():
				ToyFx.shout("Strike!" if _pins > 2 else "Double!", to + Vector3.UP * 1.4, hue)
				Bus.arena_moment.emit(&"toy_strike", to, 0.9)
		elif other.is_guarding():
			# Stopped dead, and sent back up the lane.
			linear_velocity = -way * fast * 0.55 + Vector3.UP * 0.8
			_by = other
			_since = 0.2
			_met = [other]
			Bus.arena_moment.emit(&"toy_bowl_drop", to, 0.7)


## Nobody's footing is safe from a thing this round, but it does not stand itself up like the others.
func dropped() -> void:
	_rolling = false
	if uses <= 0 and not _rolled:
		fall_apart.call_deferred()
