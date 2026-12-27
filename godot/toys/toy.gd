class_name Toy
extends RigidBody3D
## One toy: floats down on a hanky, stands about wobbling, sits in a paw, and falls apart. What it does
## when used is up to the files beside this one, which only fill in the functions near the bottom.

enum Where { FALLING, LOOSE, HELD, GONE }

const KINDS: Array[StringName] = [&"mallet", &"glove", &"wand", &"umbrella", &"chicken", &"pie", &"cushion", &"magnet", &"rocket", &"skates", &"freezer", &"bowl"]
## The right paw holds it, so moves lead with the right.
const SIDE := -1
const SNAP := 0.14
const TALL := {mallet = 1.36, glove = 0.78, wand = 1.5, umbrella = 1.45, chicken = 1.35, pie = 0.52, cushion = 0.24, magnet = 0.98, rocket = 0.8, skates = 0.5, freezer = 0.95, bowl = 0.72}

static var all: Array[Toy] = []

var kind: StringName
var title := ""
var hue := Color.WHITE
var where := Where.LOOSE
var user: Fighter
var uses := 1
## Seconds left in a paw, however many paws that turns out to be.
var left := ToyTuning.IN_HAND
var busy := false
var clock := 0.0
## The button was pressed once more during this use.
var again := false

## Everything you see. It has a frame of its own, because a paw moves between ticks.
var art := Node3D.new()
## How it stands on the floor: the art as seen from the middle of its underside.
var rest := Transform3D.IDENTITY
## How the toy sits in the paw. The paw's own frame has the arm along +Z and the thumb up +Y.
var fit := Transform3D.IDENTITY
## Kept flat on the paw whatever the arm does.
var level := false

var _hit: Array[Node3D] = []
var _lying := 0.0
var _age := 0.0
var _snap := 0.0
var _snap_from := Transform3D.IDENTITY
var _thud := 0.0
var _speed := 0.0
## How far it lies back over the shoulder.
var _back := 0.0
## Seconds in which nobody can get hold of it: it has just been torn out of a paw.
var slippery := 0.0
## Hit while still hanging in the air.
var knocked := false


static func make(which: StringName) -> Toy:
	var toy: Toy = (load("res://toys/toy_%s.gd" % which) as GDScript).new()
	toy.kind = which
	return toy


func _init() -> void:
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	mass = 2.4
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.3
	angular_damp = 0.5
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.35
	physics_material_override.friction = 0.6
	process_priority = 10


func _enter_tree() -> void:
	all.append(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	art.top_level = true
	art.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(art)
	build()
	for fighter in Fighter.all:
		_pass_through(fighter, true)
	_draw_loose()


func _exit_tree() -> void:
	all.erase(self)
	if user:
		user.hand.forget(self)
	for fighter in Fighter.all:
		_pass_through(fighter, false)


## Nobody trips over a toy or kicks it away by walking up to it.
func _pass_through(fighter: Fighter, on: bool) -> void:
	fighter.driver.ignore(self, on)


func _add_shape(shape: Shape3D, at: Vector3) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	add_child(node)


func _add_can(radius: float, height: float) -> void:
	var can := CylinderShape3D.new()
	can.radius = radius
	can.height = height
	_add_shape(can, Vector3.UP * height * 0.5)


## Somebody could pick it up now.
func is_free() -> bool:
	return (where == Where.FALLING or where == Where.LOOSE) and slippery <= 0.0


## How high it stands, for hanging it from its hanky.
func tall() -> float:
	return TALL[kind]


func landed_at(_spot: Vector3) -> void:
	_thud = 0.4


func share_left() -> float:
	return clampf(left / ToyTuning.IN_HAND, 0.0, 1.0)


# ---- Going from place to place ----------------------------------------------------------

func go_to(fighter: Fighter) -> void:
	where = Where.HELD
	user = fighter
	freeze = true
	collision_layer = 0
	collision_mask = 0
	_snap = 1.0
	_snap_from = art.global_transform
	taken()


## Out of the paw, moving. It can be picked up again.
func let_fall(speed: Vector3, spin := Vector3.ZERO) -> void:
	cancel()
	var at := global_transform if user == null else user.hand.frame_of(self) * rest.affine_inverse()
	user = null
	where = Where.LOOSE
	_lying = 0.0
	freeze = false
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	global_transform = at.orthonormalized()
	reset_physics_interpolation()
	linear_velocity = speed
	angular_velocity = spin
	dropped()


## Used up, or out of time. `quiet` when the round is over and nobody is looking.
func fall_apart(quiet := false) -> void:
	if where == Where.GONE:
		return
	cancel()
	where = Where.GONE
	var at := art.global_position
	if user:
		user.hand.forget(self)
	if quiet:
		ToyFx.poof(at)
	else:
		Bus.arena_moment.emit(&"toy_break", at, 0.6)
		come_undone()
	user = null
	queue_free()


## A blow from somebody's paw or foot.
func struck(by: Fighter, _move: StringName, _power: float, _point: Vector3, direction: Vector3) -> void:
	_lying = 0.0
	if where == Where.FALLING:
		knocked = true
		return
	linear_velocity = direction * 5.0 + Vector3.UP * 4.0
	angular_velocity = Vector3(direction.z, 0, -direction.x) * 9.0
	Crowd.launch(self, by)


func _physics_process(dt: float) -> void:
	_age += dt
	slippery -= dt
	match where:
		Where.LOOSE:
			_lie(dt)
		Where.HELD:
			if not is_instance_valid(user) or user.state == Fighter.State.OUT:
				where = Where.GONE
				queue_free()
	if where == Where.LOOSE and global_position.y < _depth():
		where = Where.GONE
		queue_free()


func _depth() -> float:
	return Fighter.all[0].kill_height if Fighter.all else -12.0


## Like a toy with a weight in its foot: knock it and it rocks back up.
func _lie(dt: float) -> void:
	_lying += dt
	if _lying > ToyTuning.LYING:
		fall_apart(true)
		return
	angular_velocity += global_basis.y.cross(Vector3.UP) * 75.0 * dt
	angular_velocity *= exp(-3.2 * dt)
	angular_velocity.y = lerpf(angular_velocity.y, 0.9, 1.0 - exp(-2.0 * dt))
	_thud = maxf(0.0, _thud - dt)
	if linear_velocity.y - _speed > 2.4 and _speed < -2.4 and _thud <= 0.0:
		_thud = 0.3
		Bus.arena_moment.emit(&"toy_land", global_position, clampf(-_speed / 10.0, 0.2, 0.8))
	_speed = linear_velocity.y


# ---- In the paw -------------------------------------------------------------------------

## Once a tick while held and awake. `pressed` is a fresh press of the punch button, `down` the button held.
func tick(dt: float, pressed: bool, down: bool) -> void:
	left -= dt
	if busy:
		again = again or pressed
		clock += dt
		use(dt, down)
	elif pressed:
		start()
	elif left <= 0.0 or uses <= 0:
		fall_apart()
		return
	if where == Where.HELD and not busy:
		idle(dt)


func start() -> void:
	busy = true
	again = false
	clock = 0.0
	_hit.clear()
	begin()


func finish() -> void:
	busy = false
	clock = 0.0


func cancel() -> void:
	if busy:
		interrupted()
	finish()


func _process(delta: float) -> void:
	match where:
		Where.HELD:
			if is_instance_valid(user) and user.is_node_ready():
				_draw_held(delta)
		Where.LOOSE, Where.FALLING:
			_draw_loose()
	if where != Where.GONE:
		_warn()
		show_off(delta)


func _draw_held(delta: float) -> void:
	var at := _drawn()
	_snap = maxf(0.0, _snap - delta / SNAP)
	if _snap > 0.0:
		var gone := 1.0 - _snap
		at = _snap_from.interpolate_with(at, gone * gone * (3.0 - 2.0 * gone))
		at.origin.y += sin(gone * PI) * 0.35
	art.global_transform = at


func _drawn() -> Transform3D:
	return user.hand.drawn_frame_of(self)


func _draw_loose() -> void:
	art.global_transform = get_global_transform_interpolated() * rest


## Long things rest on the shoulder, clear of the face, and come upright for work.
func _shoulder(dt: float, share: float) -> void:
	_back = move_toward(_back, share, dt * 7.0)
	var ease := smoothstep(0.0, 1.0, _back)
	fit = Transform3D(Basis(Vector3.BACK, 0.5 * ease) * Basis(Vector3.RIGHT, -0.85 * ease), Vector3.ZERO)


## About to fall to bits: it shivers and flashes, quicker and quicker.
func _warn() -> void:
	var time := left if where == Where.HELD else ToyTuning.LYING - _lying if where == Where.LOOSE else 99.0
	var on := 0.0
	if time < ToyTuning.WARNS:
		var beat := time * (3.0 + 4.0 * (1.0 - time / ToyTuning.WARNS))
		on = 1.0 if fmod(beat, 1.0) < 0.4 else 0.0
		if where == Where.HELD:
			art.global_transform.origin += Vector3(sin(_age * 90.0), cos(_age * 77.0), sin(_age * 61.0)) * 0.012
	on = maxf(on, _snap)
	for part in art.get_children():
		if part is MeshInstance3D:
			(part as MeshInstance3D).set_instance_shader_parameter(&"flash", on)


# ---- Hitting ----------------------------------------------------------------------------

## Everybody a ball going from one place to another touches, nearest part first. Each only once a use.
func touching(from: Vector3, to: Vector3, radius: float) -> Array[Fighter]:
	var out: Array[Fighter] = []
	for other in Fighter.all:
		if other == user or other.state == Fighter.State.OUT or _hit.has(other) or user.is_ally(other):
			continue
		if other.center().distance_squared_to(to) > 9.0:
			continue
		for part in Ragdoll.COUNT:
			if other.body.sweep(part, from, to) < radius:
				_hit.append(other)
				out.append(other)
				break
	return out


## The place on a body nearest to a point.
static func skin_point(other: Fighter, near: Vector3) -> Vector3:
	var part := other.body.nearest_part(near)
	var core := other.body.core_point(part, near)
	return core + (near - core).limit_length(other.body.radius(part))


## Bells, dials, pots, bubbles and other toys.
func strike_things(at: Vector3, radius: float, power: float, way: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = radius
	query.shape = ball
	query.collision_mask = Layers.PROP | Layers.WORLD
	query.exclude = [user.driver.get_rid(), get_rid()]
	query.transform = Transform3D(Basis.IDENTITY, at)
	var solid := false
	for found in get_world_3d().direct_space_state.intersect_shape(query, 8):
		var thing := found.collider as Node3D
		if thing == null or _hit.has(thing) or thing == user.grip.prop:
			continue
		var loose := thing as RigidBody3D
		solid = solid or loose == null or loose.mass > 20.0
		if loose == null and not thing.has_method(&"struck"):
			continue
		_hit.append(thing)
		if loose and not loose.freeze:
			loose.sleeping = false
			loose.apply_impulse((way * power * 1.1 + Vector3.UP * minf(3.0, power * 0.3)) * minf(loose.mass, 14.0), (at - loose.global_position) * 0.6)
			Crowd.launch(loose, user)
		if thing.has_method(&"struck"):
			thing.call(&"struck", user, move_id(), power, at, way)
	return solid


func move_id() -> StringName:
	return StringName("toy_" + kind)


# ---- What each toy fills in -------------------------------------------------------------

func build() -> void:
	pass


## The clip the holding arm wears between uses.
func pose() -> StringName:
	return &"toy_carry"


func begin() -> void:
	pass


func use(_dt: float, _down: bool) -> void:
	finish()


func idle(_dt: float) -> void:
	pass


func interrupted() -> void:
	pass


func taken() -> void:
	pass


func dropped() -> void:
	pass


func show_off(_delta: float) -> void:
	pass


## Share of the ordinary walking speed and turning speed while held.
func pace() -> float:
	return 1.0


func agility() -> float:
	return 1.0


## In the air the punch button always uses it, even with a paw out for the ledge.
func flies() -> bool:
	return false


## Worn or ridden: both paws are as free as ever and the punch button punches.
func frees_paws() -> bool:
	return false


## Share of the ordinary grip the feet have on the floor.
func floor_grip() -> float:
	return 1.0


## Where it goes when it is not the paw that carries it: `base` is the animal's place and facing.
func perch(_base: Transform3D) -> Transform3D:
	return Transform3D.IDENTITY


func is_perched() -> bool:
	return false


## Where the left paw helps out, in the toy's own frame, and how much.
func second_paw() -> Vector4:
	return Vector4.ZERO


## True when it stopped a blow coming at whoever holds it.
func shields(_by: Fighter, _power: float, _point: Vector3, _direction: Vector3) -> bool:
	return false


func sheltered(push: Vector3) -> Vector3:
	return push


## Its bits fly off.
func come_undone() -> void:
	for part in art.get_children():
		ToyFx.scrap(part as Node3D, Vector3(randf_range(-2, 2), randf_range(3.5, 5.5), randf_range(-2, 2)))
