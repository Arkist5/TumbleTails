class_name SkyPinata
extends AnimatableBody3D
## A paper donkey on a bunch of balloons. Everybody beats it until it bursts, and then there are sweets and toys
## for everybody. Left alone, it floats off again.

enum Way { COMING, HERE, LEAVING, GONE }

const PAPER: Array = [Color("ff5a9e"), Color("ffd21f"), Color("3fd0c9"), Color("ff8a2e"), Color("a966eb"), Color("5dc94f")]
const BIG := 1.25
const LOOP := 0.45 * BIG

var sky: SkySurprises
var spot := Vector3.ZERO
var way := Way.COMING
var left: float = SkyTuning.PINATA.strong

var _t := 0.0
var _high: float = SkyTuning.PINATA.high
var _off := Vector3.ZERO
var _speed := Vector3.ZERO
var _spin := 0.0
var _yaw := randf_range(-0.7, 0.7)
var _shed := 0.0
var _flash := 0.0
var _body: MeshInstance3D
var _balloons: MeshInstance3D
var _mark: MeshInstance3D


func _init(from: SkySurprises, at: Vector3) -> void:
	sky = from
	spot = at
	sync_to_physics = false
	collision_layer = 0
	collision_mask = 0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_to_group(&"toy_bits")
	add_to_group(&"no_grab")


func _ready() -> void:
	var node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.9, 2.0)
	node.shape = box
	add_child(node)
	_body = SkyArt.part(&"pinata")
	add_child(_body)
	_balloons = SkyArt.part(&"balloons")
	_balloons.position.y = LOOP
	add_child(_balloons)
	_mark = SkyArt.mark(Color("ff6fb5"), 0.9)
	add_child(_mark)
	for fighter in Fighter.all:
		# It swings through people; nobody bumps into it.
		fighter.driver.ignore(self, true)
		for part in fighter.body.bodies:
			part.add_collision_exception_with(self)
	_hang(0.0)
	reset_physics_interpolation()


func _exit_tree() -> void:
	for fighter in Fighter.all:
		fighter.driver.ignore(self, false)
		for part in fighter.body.bodies:
			part.remove_collision_exception_with(self)


func is_ready_to_hit() -> bool:
	return way == Way.HERE


func _physics_process(dt: float) -> void:
	_t += dt
	match way:
		Way.COMING:
			_high = maxf(0.0, _high - float(SkyTuning.PINATA.sinks) * dt * (0.35 + 0.65 * minf(1.0, _high / 2.0)))
			_mark.set_instance_shader_parameter(&"close", 1.0 - _high / float(SkyTuning.PINATA.high))
			_mark.set_instance_shader_parameter(&"show", smoothstep(0.0, 0.25, _t))
			if _high <= 0.02:
				way = Way.HERE
				_t = 0.0
				collision_layer = Layers.PROP
		Way.HERE:
			if _t > SkyTuning.PINATA.lasts:
				leave()
		Way.LEAVING:
			_high += (1.0 + _t * 3.0) * dt
			if _high > 14.0:
				queue_free()
	_hang(dt)


## On the end of a string: it swings out, comes back, and turns.
func _hang(dt: float) -> void:
	if way != Way.LEAVING:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 1.2, spot + Vector3.DOWN * 5.0, Layers.WORLD))
		if hit:
			spot.y = lerpf(spot.y, hit.position.y, 1.0 - exp(-6.0 * dt))
			SkyArt.lay(_mark, hit.position, hit.normal, 0.9)
	_speed += (-20.0 * _off - 1.5 * _speed) * dt
	_off = (_off + _speed * dt).limit_length(1.5)
	_spin *= exp(-1.1 * dt)
	_yaw += _spin * dt
	var lift := _off.length_squared() * 0.22
	var tilt := Vector3(_off.z, 0, -_off.x)
	var turn := Basis(Vector3.UP, _yaw)
	if tilt.length() > 0.001:
		turn = Basis(tilt.normalized(), -tilt.length() * 0.45) * turn
	global_transform = Transform3D(turn, spot + _off + Vector3.UP * (float(SkyTuning.PINATA.hangs) + _high + lift + 0.06 * sin(Time.get_ticks_msec() * 0.002)))


func struck(who: Fighter, _move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	if way != Way.HERE:
		return
	left -= power
	_flash = 1.0
	_speed += Vector3(direction.x, 0, direction.z).normalized() * clampf(1.6 + power * 0.42, 2.0, 6.5)
	_spin += randf_range(2.0, 5.0) * (1.0 if randf() < 0.5 else -1.0)
	Bus.arena_moment.emit(&"sky_pinata_hit", point, clampf(0.4 + power * 0.05, 0.4, 1.0))
	_paper(point, 7, 3.4)
	if left <= 0.0:
		_burst(who)
		return
	_shed += power
	while _shed > SkyTuning.PINATA.sheds:
		_shed -= SkyTuning.PINATA.sheds
		sky.scatter(global_position, 1, 3.2)


func _paper(at: Vector3, count: int, hard: float) -> void:
	if ToyFx.here:
		ToyFx.here.bursts.spray(Bursts.Kind.STAR, PAPER, count, at, Vector3.UP * hard * 0.4, hard, hard * 0.7, 0.8, {size = 0.13, gravity = 6.0, drag = 2.2, spin = 11.0})


func _burst(who: Fighter) -> void:
	way = Way.GONE
	var at := global_position
	Bus.arena_moment.emit(&"sky_pinata_burst", at, 1.2)
	ToyFx.shout("CANDY!", at + Vector3.UP * 1.3, Color("ff7fc0"))
	ToyFx.ring(at, 1.8)
	_paper(at, 46, 7.5)
	for i in 5:
		var bit := SkyArt.part(StringName("pinata_bit_%d" % (i + 1)))
		bit.scale = Vector3.ONE * BIG
		add_child(bit)
		var turn := i * TAU / 5.0 + randf()
		ToyFx.scrap(bit, Vector3(sin(turn) * 4.0, 5.0, cos(turn) * 4.0), 1.5)
	ToyFx.scrap(_balloons, Vector3.UP * 4.0, 2.2, ToyFx.Goes.LEAF)
	sky.scatter(at, SkyTuning.PINATA.sweets, 5.2)
	sky.pop_toys(at, SkyTuning.PINATA.toys)
	if who:
		Bus.dared.emit(who, &"sky_pinata")
		who.skin.set_mood(&"happy", 1.5)
	queue_free()


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 5.0)
	_body.set_instance_shader_parameter(&"flash", _flash * 0.55)
	var give := _flash * 0.12
	_body.scale = Vector3(1.0 + give, 1.0 - give, 1.0 + give) * BIG


func leave() -> void:
	if way == Way.LEAVING or way == Way.GONE:
		return
	way = Way.LEAVING
	_t = 0.0
	collision_layer = 0
	_mark.hide()
