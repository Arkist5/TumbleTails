class_name ToyGlove
extends Toy
## Boxing glove in a box: a rattle, then BOING, right across the room. The joke is what it does to the
## one holding it: every shot shoves you back, and shot at a wall it is a rocket.

const FRONT := 0.32
const FIST := 0.34
const HIGH := 0.27

var _fist: MeshInstance3D
var _coil: MeshInstance3D
var _box: MeshInstance3D
var _way := Vector3.FORWARD
var _far := 0.0
var _out := 0.0
var _coming_back := -1.0
var _jiggle := 0.0
var _shown := 0.0


func build() -> void:
	title = "Boxing glove!"
	hue = Color("35d6cc")
	uses = ToyTuning.GLOVE.uses
	_box = ToyArt.part(&"glove_box")
	_coil = ToyArt.part(&"glove_coil", Vector3(0, HIGH, 0))
	_fist = ToyArt.part(&"glove_fist")
	for part: Node3D in [_box, _coil, _fist]:
		art.add_child(part)
	fit = Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.02))
	rest = Transform3D(Basis.IDENTITY, Vector3(0, 0.15, -0.12))
	_add_can(0.32, 0.66)
	_place()


func pose() -> StringName:
	return &"toy_box"


func second_paw() -> Vector4:
	return Vector4(0.24, 0.16, 0.12, 0.9)


func pace() -> float:
	return 0.45 if busy else 1.0


func agility() -> float:
	return 0.45 if busy and _way == Vector3.ZERO else 0.0 if busy else 1.0


func begin() -> void:
	_way = Vector3.ZERO
	_far = 0.0
	_out = 0.0
	_coming_back = -1.0
	user.motion.play(&"toy_wind", SIDE)
	Bus.arena_moment.emit(&"toy_spring_wind", global_position, 0.4)


func use(dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.GLOVE
	if clock < t.load:
		return
	if _way == Vector3.ZERO:
		_way = user.hand.aim(t.far + 1.2, 0.34)
		user.facing = atan2(_way.x, _way.z)
		uses -= 1
		user.motion.play(&"toy_shot", SIDE)
		_shove_back(t.kick)
		Bus.swung.emit(user, move_id())
		Bus.arena_moment.emit(&"toy_spring", global_position, 0.8)
	if _coming_back < 0.0:
		_shoot(dt, t)
		return
	_coming_back += dt
	_far = _out * (1.0 - smoothstep(0.0, t.back, _coming_back))
	if _coming_back >= t.recover:
		_far = 0.0
		finish()


## The glove flies along the middle of the chest, whatever the arms are up to.
func _start() -> Vector3:
	return user.center() + _way * 0.45 + Vector3.UP * 0.02


func _shoot(dt: float, t: Dictionary) -> void:
	var from := _start() + _way * _far
	_far = minf(t.far, _far + t.speed * dt)
	var to := _start() + _way * _far
	var stopped: bool = _far >= t.far
	for other in touching(from, to, t.radius):
		stopped = true
		var by := user
		if other.take_hit(by, move_id(), t.power, skin_point(other, to), (_way + Vector3.UP * 0.12).normalized()):
			_jiggle = 1.0
			Bus.arena_moment.emit(&"toy_glove_hit", to, 0.9)
		# A perfect block sends the lot straight back at whoever shot it.
		if not busy or user == null:
			return
	strike_things(to, t.radius, t.power, _way)
	var wall := user.driver.look(_start(), to + _way * t.radius, Layers.WORLD)
	if wall:
		stopped = true
		_shove_back(t.wall_kick)
		Bus.arena_moment.emit(&"toy_glove_wall", wall.position, 0.7)
	if stopped:
		_out = _far
		_coming_back = 0.0
		_jiggle = 1.0


func _shove_back(speed: float) -> void:
	user.driver.flow -= _way * speed
	if speed > 5.0:
		user.driver.leave_ground()
		user.driver.flow.y = maxf(user.driver.flow.y, 3.2)
		user.glide = 0.3
	elif not user.is_grounded():
		user.driver.flow -= _way * speed


func interrupted() -> void:
	_far = 0.0
	_jiggle = 1.0


func show_off(delta: float) -> void:
	_jiggle = move_toward(_jiggle, 0.0, delta * 1.5)
	_shown = _far if _far > _shown else lerpf(_shown, _far, 1.0 - exp(-40.0 * delta))
	_place()


func _place() -> void:
	var peep := 0.0
	if busy and _way == Vector3.ZERO:
		# Pushed back into its box, trembling to get out.
		peep = -0.16 * smoothstep(0.0, 0.16, clock) + sin(clock * 130.0) * 0.012
	var boing := sin(_jiggle * 30.0) * _jiggle * _jiggle * 0.13
	var at := Vector3(sin(_jiggle * 23.0) * _jiggle * _jiggle * 0.08, HIGH + boing, FRONT + FIST + peep)
	if _shown > 0.03 and is_instance_valid(user):
		at = art.global_transform.affine_inverse() * (_start() + _way * _shown)
	_fist.position = at
	var mouth := Vector3(0, HIGH, FRONT - 0.2)
	var line := at - mouth
	var long := maxf(0.05, line.length() - 0.22)
	var turn := Basis(Quaternion(Vector3.BACK, line.normalized())) if line.normalized().z > -0.99 else Basis.IDENTITY
	_fist.basis = turn
	_coil.transform = Transform3D(turn * Basis.from_scale(Vector3(1, 1, long)), mouth)
	_box.scale = Vector3(1, 1, 1) * (1.0 + 0.06 * sin(_jiggle * 40.0) * _jiggle)


## The spring lets go for good and bounces off without you.
func come_undone() -> void:
	var way := art.global_basis.z
	_coil.scale.z = 0.4
	ToyFx.scrap(_coil, way * 2.0 + Vector3.UP * 7.0, 0.8)
	ToyFx.scrap(_fist, way * 3.5 + Vector3.UP * 5.0, 0.8)
	ToyFx.scrap(_box, Vector3.UP * 2.5)
