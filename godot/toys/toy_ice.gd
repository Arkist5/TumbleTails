class_name ToyIce
extends ToyTrap
## A block of ice with an animal in it, frozen in the middle of whatever it was doing. It slides like a
## puck: hit it and off it goes, over whoever is in the way. A wall breaks it, and so does enough wriggling.

static var _paint: ShaderMaterial

var by: Fighter
var inside: Fighter
## Who hit it last gets the credit for where it goes.
var batter: Fighter

var _way := Vector3.ZERO
var _tall := 1.5
var _look: MeshInstance3D
var _fits: Array[Transform3D] = []
var _age := 0.0
var _held := 0.0
var _taps := 0
var _dents := 0.0
var _strain := 0.0
var _quiet := 0.0
var _was := Vector3.ZERO
var _met: Dictionary[Fighter, float] = {}
var _gone := false


func _init(from: Fighter, who: Fighter, way: Vector3) -> void:
	by = from
	batter = from
	inside = who
	_way = way
	mass = ToyTuning.ICE.mass
	linear_damp = 0.25
	angular_damp = 0.8
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	continuous_cd = true
	can_sleep = false
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.25
	physics_material_override.friction = 0.03
	add_to_group(&"hang")
	add_to_group(&"no_grab")
	add_to_group(&"toy_bits")


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://toys/ice.gdshader")
	return _paint


static func make_look() -> MeshInstance3D:
	var look := ToyArt.part(&"ice")
	look.material_override = paint()
	return look


func _ready() -> void:
	var side: float = ToyTuning.ICE.side
	_catch()
	var node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(side * 0.94, _tall, side * 0.94)
	node.shape = box
	add_child(node)
	_look = make_look()
	_look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_look.position.y = -_tall * 0.5
	add_child(_look)
	reset_physics_interpolation()


func _exit_tree() -> void:
	_let_out(false)


## Shuts the animal in as it stands.
func _catch() -> void:
	var who := inside
	who.grip.let_go()
	if who.grip.holder:
		who.grip.holder.grip.let_go()
	who.strikes.cancel()
	who.ledge.drop()
	if who.hand.toy:
		who.hand.drop()
	who.note_hit(by)
	var was := who.velocity()
	if who.state == Fighter.State.KNOCKED_OUT:
		_held = ToyTuning.ICE.holds * 0.35
	else:
		who.hurt.tumble(0.3)
	who.hand.trap = self
	who.driver.ignore(self, true)
	who.skin.set_mood(&"scared", ToyTuning.ICE.holds)
	var low := INF
	var high := -INF
	var middle := Vector3.ZERO
	for part in Ragdoll.COUNT:
		var body := who.body.bodies[part]
		body.add_collision_exception_with(self)
		low = minf(low, body.global_position.y - who.body.radius(part))
		high = maxf(high, body.global_position.y + who.body.radius(part))
		middle += body.global_position / Ragdoll.COUNT
	_tall = clampf(high - low + 0.12, 1.15, 1.75)
	global_transform = Transform3D(Basis(Vector3.UP, who.facing), Vector3(middle.x, low + _tall * 0.5 + 0.01, middle.z))
	var back := global_transform.affine_inverse()
	for body in who.body.bodies:
		_fits.append(back * body.global_transform)
	linear_velocity = Vector3(was.x, minf(was.y, 2.0), was.z) * 0.5 + _way * 1.6
	_strain = 1.0
	Bus.hit.emit(who, by, &"toy_freezer", ToyTuning.FREEZER.power, global_position, _way if _way else Vector3.UP)
	Bus.arena_moment.emit(&"toy_freeze_catch", global_position, 0.9)
	ToyFx.frost(global_position, 1.0)


func _physics_process(dt: float) -> void:
	if _gone:
		return
	_age += dt
	_quiet = maxf(0.0, _quiet - dt)
	_strain = maxf(0.0, _strain - dt * 2.5)
	if not is_instance_valid(inside) or inside.state == Fighter.State.OUT:
		pop()
		return
	var t: Dictionary = ToyTuning.ICE
	_held += dt
	if inside.tapped:
		_taps += 1
		_strain = 1.0
		# Whoever is in there can shuffle it along a bit.
		linear_velocity += Vector3(inside.intent.move.x, 0, inside.intent.move.y) * 0.8
	if _taps >= t.taps or _held >= t.holds or _dents > 26.0:
		pop()
		return
	if _smashed(t):
		return
	_was = linear_velocity
	_bowl_over(dt, t)
	if not _gone:
		_keep_still(dt)


## Into a wall at speed: that is the end of the ice, and it is felt inside.
func _smashed(t: Dictionary) -> bool:
	var lost := Vector2(_was.x - linear_velocity.x, _was.z - linear_velocity.z).length()
	if _age < 0.1 or Vector2(_was.x, _was.z).length() < t.breaks or lost < t.breaks * 0.6 or _quiet > 0.0:
		return false
	var who := inside
	var back := Vector3(linear_velocity.x - _was.x, 0, linear_velocity.z - _was.z).normalized()
	pop()
	who.hurt.take(batter if is_instance_valid(batter) and batter != who else null, &"toy_ice", t.hurts, who.center(), back)
	return true


func _bowl_over(dt: float, t: Dictionary) -> void:
	for other: Fighter in _met.keys():
		_met[other] -= dt
		if _met[other] <= 0.0:
			_met.erase(other)
	var flat := Vector3(linear_velocity.x, 0, linear_velocity.z)
	if flat.length() < t.bump:
		return
	for other in Fighter.all:
		if other == inside or other.state == Fighter.State.OUT or _met.has(other) or is_instance_valid(batter) and batter.is_ally(other):
			continue
		var gap := other.center() - global_position
		if absf(gap.y) > 1.3:
			continue
		gap.y = 0.0
		if gap.length() > 1.0 or gap.dot(flat) < 0.0:
			continue
		if other == batter and _quiet > 0.0:
			continue
		_met[other] = 0.6
		other.take_hit(batter if is_instance_valid(batter) and batter != other else null, &"toy_ice", minf(t.power, flat.length()), other.center(), (flat.normalized() + Vector3.UP * 0.35).normalized())
		linear_velocity *= 0.85
		if _gone:
			return


## Every part of the animal stays where it was in the block, whatever the block does.
func _keep_still(dt: float) -> void:
	inside.hurt.ko_left = maxf(inside.hurt.ko_left, 0.12)
	for part in Ragdoll.COUNT:
		var body := inside.body.bodies[part]
		var goal := global_transform * _fits[part]
		body.sleeping = false
		var from := goal.origin - global_position
		body.linear_velocity = linear_velocity + angular_velocity.cross(from) + ((goal.origin - body.global_position) * 0.6 / dt).limit_length(12.0) + Vector3.UP * Tuning.GRAVITY * dt
		var turn := (goal.basis * body.global_basis.inverse()).get_rotation_quaternion()
		if turn.w < 0.0:
			turn = -turn
		var angle := turn.get_angle()
		body.angular_velocity = angular_velocity + (turn.get_axis() * angle * 0.6 / dt).limit_length(25.0) if angle > 0.001 else angular_velocity


func struck(who: Fighter, _move: StringName, power: float, _point: Vector3, direction: Vector3) -> void:
	if _gone or _quiet > 0.0:
		return
	var t: Dictionary = ToyTuning.ICE
	_quiet = 0.15
	_strain = 1.0
	_dents += power
	if who and who != inside:
		batter = who
		inside.note_hit(who)
	var way := Vector3(direction.x, 0, direction.z).normalized()
	linear_velocity = (way * (t.shove + power * t.per_power)).limit_length(t.fastest) + Vector3.UP * 0.7
	angular_velocity.y = randf_range(-3.5, 3.5)
	_was = linear_velocity
	Bus.arena_moment.emit(&"toy_ice_hit", global_position, clampf(power / 11.0, 0.35, 1.0))
	ToyFx.frost(global_position - way * 0.5, 0.4)


func pop(quiet := false) -> void:
	if _gone:
		return
	_gone = true
	if not quiet:
		Bus.arena_moment.emit(&"toy_ice_break", global_position, 0.8)
		_break_up()
	_let_out(not quiet)
	queue_free()


func _break_up() -> void:
	ToyFx.frost(global_position, 1.0)
	for i in 9:
		var bit := ToyArt.part(StringName("ice_bit_%d" % (i % 3)))
		bit.material_override = paint()
		add_child(bit)
		var turn := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.9), randf_range(-1, 1))
		bit.global_position = global_position + turn * Vector3(0.45, _tall * 0.5, 0.45)
		bit.scale = Vector3.ONE * randf_range(0.9, 1.7)
		ToyFx.scrap(bit, Vector3(turn.x * 4.5, 2.5 + turn.y * 2.0, turn.z * 4.5) + linear_velocity * 0.4, randf_range(0.7, 1.1))


## Shaken off and back on their feet, still going the way the ice was.
func _let_out(hop: bool) -> void:
	if inside == null or not is_instance_valid(inside):
		inside = null
		return
	var who := inside
	inside = null
	who.hand.trap = null
	who.driver.ignore(self, false)
	for body in who.body.bodies:
		body.remove_collision_exception_with(self)
	if not hop or who.state != Fighter.State.TUMBLING or who.grip.holder:
		return
	who.regain(0.2, Vector3(linear_velocity.x * 0.6, 2.4, linear_velocity.z * 0.6))
	who.grace = maxf(who.grace, 0.5)


func _process(_delta: float) -> void:
	var grow := Look.ease_back(clampf(_age / 0.2, 0.1, 1.0))
	var shiver := sin(_strain * 40.0) * _strain * 0.035
	_look.scale = Vector3(ToyTuning.ICE.side * grow, _tall * grow, ToyTuning.ICE.side * grow)
	_look.position.x = shiver
	_look.rotation.z = shiver * 0.5
	_look.set_instance_shader_parameter(&"cracks", clampf(maxf(float(_taps) / ToyTuning.ICE.taps, maxf(_held / ToyTuning.ICE.holds, _dents / 26.0)), 0.0, 1.0))
