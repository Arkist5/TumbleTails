class_name ToyBubble
extends ToyTrap
## A bubble big enough for an animal. Empty, it wobbles along until it meets somebody, or somebody
## pokes it. Full, it floats up and anybody can bat it about, while whoever is inside mashes to get out.

var by: Fighter
var inside: Fighter
## Who hit it last gets the credit for where it goes.
var batter: Fighter

var _ball := SphereShape3D.new()
var _look: MeshInstance3D
var _age := 0.0
var _held := 0.0
var _taps := 0
var _height := 0.0
var _strain := 0.0
var _quiet := 0.0
var _gone := false
var _spin := Vector3.ZERO


func _init(from: Fighter, speed: Vector3) -> void:
	by = from
	batter = from
	linear_velocity = speed
	gravity_scale = 0.0
	mass = 3.0
	linear_damp = ToyTuning.BUBBLE.slows
	angular_damp = 1.0
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD
	can_sleep = false
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.75
	physics_material_override.friction = 0.0
	# The Crowd's own flying-things code has no business with it.
	add_to_group(&"hang")
	add_to_group(&"toy_bits")


func _ready() -> void:
	_ball.radius = ToyTuning.BUBBLE.start
	var node := CollisionShape3D.new()
	node.shape = _ball
	add_child(node)
	_look = ToyArt.soap_ball(1.0)
	_look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	add_child(_look)
	# It is met by being swallowed, not by bumping into it.
	for fighter in Fighter.all:
		fighter.driver.ignore(self, true)


func _exit_tree() -> void:
	_let_out(false)
	for fighter in Fighter.all:
		fighter.driver.ignore(self, false)


func _physics_process(dt: float) -> void:
	if _gone:
		return
	_age += dt
	_quiet = maxf(0.0, _quiet - dt)
	_strain = maxf(0.0, _strain - dt * 2.5)
	if inside:
		_carry(dt)
	else:
		_drift(dt)


func _drift(dt: float) -> void:
	var t: Dictionary = ToyTuning.BUBBLE
	_ball.radius = lerpf(t.start, t.radius * 0.86, smoothstep(0.0, 0.7, _age))
	linear_velocity.y += (sin(_age * 3.0) * 0.5 - linear_velocity.y) * minf(1.0, 3.0 * dt)
	if _age > t.life:
		pop()
		return
	for other in Fighter.all:
		if other == by and _age < 0.8 or other.state == Fighter.State.OUT or other.safe > 0.0 or other.hand.trap or by.is_ally(other):
			continue
		if other.roll > 0.12 or other.state == Fighter.State.RECOVERING or other.state == Fighter.State.HANGING:
			continue
		if other.center().distance_to(global_position) > _ball.radius + 0.28:
			continue
		if _is_warded_off(other):
			pop()
			return
		_swallow(other)
		return


## Somebody braced and facing it bursts it.
func _is_warded_off(other: Fighter) -> bool:
	var gap := global_position - other.center()
	return other.is_guarding() and gap.dot(other.forward()) > 0.0


func _swallow(other: Fighter) -> void:
	inside = other
	_held = 0.0
	_taps = 0
	# Those already asleep are let down sooner: they cannot fight it.
	if other.state == Fighter.State.KNOCKED_OUT:
		_held = ToyTuning.BUBBLE.holds * 0.35
	other.hand.trap = self
	other.grip.let_go()
	if other.grip.holder:
		other.grip.holder.grip.let_go()
	other.strikes.cancel()
	other.ledge.drop()
	other.note_hit(by)
	var was := other.velocity()
	if other.state != Fighter.State.KNOCKED_OUT:
		other.hurt.tumble(0.3)
	for part in other.body.bodies:
		part.add_collision_exception_with(self)
	other.skin.set_mood(&"scared", 1.6)
	_height = other.center().y + ToyTuning.BUBBLE.floats
	global_position = other.center()
	reset_physics_interpolation()
	linear_velocity = linear_velocity * 0.45 + was * 0.3 + Vector3.UP * 2.0
	linear_damp = 0.55
	_spin = Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)).normalized() * 1.7
	_strain = 1.0
	Bus.hit.emit(other, by, &"toy_bubble", 1.5, global_position, Vector3.UP)
	Bus.arena_moment.emit(&"toy_bubble_catch", global_position, 0.8)


func _carry(dt: float) -> void:
	var t: Dictionary = ToyTuning.BUBBLE
	if inside.state == Fighter.State.OUT:
		pop()
		return
	_held += dt
	_ball.radius = move_toward(_ball.radius, t.radius, dt * 3.0)
	if inside.tapped:
		_taps += 1
		_strain = 1.0
		var move := Vector3(inside.intent.move.x, 0, inside.intent.move.y)
		linear_velocity += move * 0.7
		_spin += Vector3(move.z, 0, -move.x) * 1.5
	if _taps >= t.taps or _held >= t.holds:
		pop()
		return
	var lift := clampf((_height + sin(_held * 2.4) * 0.12 - global_position.y) * 3.0, -2.5, 2.6)
	linear_velocity.y += (lift - linear_velocity.y) * (1.0 - exp(-2.6 * dt))
	linear_velocity = linear_velocity.limit_length(t.batted)
	inside.hurt.ko_left = maxf(inside.hurt.ko_left, 0.12)
	_float_inside(dt)


## Adrift in the middle, slowly turning over, nothing through the skin.
func _float_inside(dt: float) -> void:
	var body := inside.body
	var middle := body.mass_center()
	var drift := (global_position - middle) * 9.0 + linear_velocity - body.mean_velocity()
	var ease := 1.0 - exp(-16.0 * dt)
	for part in body.bodies:
		part.sleeping = false
		var from := part.global_position - middle
		var speed := part.linear_velocity + drift * ease + Vector3.UP * Tuning.GRAVITY * dt
		speed += (_spin.cross(from) - (speed - linear_velocity)) * (1.0 - exp(-2.2 * dt))
		var out := part.global_position - global_position
		var over := out.length() - (_ball.radius - 0.24)
		if over > 0.0:
			speed -= out.normalized() * over * 14.0
		part.linear_velocity = speed


## Batted, kicked, headbutted: it goes like a beach ball.
func struck(who: Fighter, _move: StringName, power: float, _point: Vector3, direction: Vector3) -> void:
	if _gone:
		return
	if inside == null:
		if who != by or _age > 0.5:
			pop()
		return
	if _quiet > 0.0:
		return
	_quiet = 0.2
	_strain = 1.0
	if who and who != inside:
		batter = who
		inside.note_hit(who)
	var way := Vector3(direction.x, 0, direction.z).normalized()
	linear_velocity = (way * (3.6 + power * 0.55) + Vector3.UP * 1.6).limit_length(ToyTuning.BUBBLE.batted)
	_spin = Vector3(way.z, 0, -way.x) * 5.0
	Bus.arena_moment.emit(&"toy_bubble_bat", global_position, clampf(power / 12.0, 0.3, 1.0))


func pop(quiet := false) -> void:
	if _gone:
		return
	_gone = true
	if not quiet:
		Bus.arena_moment.emit(&"toy_bubble_pop", global_position, 0.7)
	ToyFx.soap(global_position, _ball.radius)
	_let_out(not quiet)
	queue_free()


## Back in control in the air, with a little hop to land it.
func _let_out(hop: bool) -> void:
	if inside == null or not is_instance_valid(inside):
		inside = null
		return
	var who := inside
	inside = null
	who.hand.trap = null
	for part in who.body.bodies:
		part.remove_collision_exception_with(self)
	if not hop or who.state != Fighter.State.TUMBLING or who.grip.holder:
		return
	who.regain(0.2, Vector3(linear_velocity.x * 0.45, ToyTuning.BUBBLE.pop, linear_velocity.z * 0.45))
	who.grace = maxf(who.grace, 0.5)


func _process(delta: float) -> void:
	var speed := linear_velocity
	var long := clampf(speed.length() * 0.028, 0.0, 0.22) + sin(_age * 9.0) * 0.02
	var size := Vector3(1.0 - long * 0.5, 1.0 - long * 0.5, 1.0 + long) * _ball.radius
	var pulse := 1.0 + sin(_strain * 26.0) * _strain * 0.08
	var turn := Basis.IDENTITY
	if speed.length() > 0.4 and absf(speed.normalized().y) < 0.98:
		turn = Basis.looking_at(-speed)
	_look.global_basis = _look.global_basis.orthonormalized().slerp(turn, 1.0 - exp(-8.0 * delta)) * Basis.from_scale(size * pulse)
	_look.set_instance_shader_parameter(&"strain", maxf(_strain, float(_taps) / ToyTuning.BUBBLE.taps * 0.7 if inside else 0.0))
