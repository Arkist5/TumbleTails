class_name SkyDuck
extends RigidBody3D
## A rubber duck as big as a car. It comes down on a mark everybody can see, flattens whoever stays there, and is
## a toy from then on: it throws whoever lands on its back into the air, and one good shove sends it over people.

enum Way { FALLING, DOWN, GONE }

const LONG := 1.4
const WIDE := 1.12
const BACK := 1.5

var sky: SkySurprises
var spot := Vector3.ZERO
var way := Way.FALLING
## Who shoved it last gets the credit for where it goes.
var by: Fighter
## Somebody on a cloud who sent it down, and how long everybody has to get away.
var sender: CloudRider
var warn: float = SkyTuning.DUCK.warn

var _t := 0.0
var _speed := 0.0
var _art: MeshInstance3D
var _mark: MeshInstance3D
## Squashed and springing back, like a spring: how much, and how fast.
var _squash := 0.0
var _springs := 0.0
var _seen := {}
var _met: Dictionary[Fighter, float] = {}
var _bounced: Dictionary[Fighter, float] = {}
## Bounces in a row without touching the floor.
var _row: Dictionary[Fighter, int] = {}
var _quiet := 0.0


func _init(from: SkySurprises, at: Vector3) -> void:
	sky = from
	spot = at
	mass = SkyTuning.DUCK.mass
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	linear_damp = 0.75
	angular_damp = 1.6
	continuous_cd = true
	can_sleep = false
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.6, 0)
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.35
	physics_material_override.friction = 0.12
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_to_group(&"toy_bits")
	add_to_group(&"no_grab")
	# Of course it does. Water, and chocolate, see to that themselves.
	add_to_group(&"floats")
	# It does its own knocking over.
	add_to_group(&"hang")


func _ready() -> void:
	position = spot + Vector3.UP * SkyTuning.DUCK.high
	# Its face to the camera, more or less.
	rotation.y = randf_range(-0.8, 0.8)
	_hull(Vector3(0, 0.79, -0.05), Vector3(WIDE, 0.78, LONG))
	_hull(Vector3(0, 2.05, 0.62), Vector3(0.72, 0.74, 0.74))
	_art = SkyArt.part(&"duck")
	add_child(_art)
	_mark = SkyArt.mark(Color("ffcf1f"), 1.75)
	add_child(_mark)
	SkyArt.lay(_mark, spot, Vector3.UP, 1.75)
	reset_physics_interpolation()


func _hull(middle: Vector3, size: Vector3) -> void:
	var points := PackedVector3Array()
	for i in 5:
		var up := lerpf(-1.0, 1.0, i / 4.0)
		var round := sqrt(maxf(0.0, 1.0 - up * up))
		for j in 12 if round > 0.01 else 1:
			points.append(middle + Vector3(sin(j * TAU / 12.0) * round, up, cos(j * TAU / 12.0) * round) * size)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var node := CollisionShape3D.new()
	node.shape = shape
	add_child(node)


func is_up() -> bool:
	return way == Way.FALLING


func is_noticed(who: Fighter, nous: float) -> bool:
	if not _seen.has(who):
		_seen[who] = randf() < 0.45 + 0.5 * nous
	return _seen[who]


func _physics_process(dt: float) -> void:
	_t += dt
	_quiet = maxf(0.0, _quiet - dt)
	match way:
		Way.FALLING:
			_come_down(dt)
		Way.DOWN:
			_sit(dt)


func _come_down(dt: float) -> void:
	_mark.set_instance_shader_parameter(&"close", clampf(_t / warn, 0.0, 1.0))
	_mark.set_instance_shader_parameter(&"show", smoothstep(0.0, 0.25, _t))
	# The floor may be on the move.
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 1.5, spot + Vector3.DOWN * 6.0, Layers.WORLD))
	if hit:
		spot.y = hit.position.y
		SkyArt.lay(_mark, spot, hit.normal, 1.75)
	# Hangs up there in plain sight first, then comes down all at once.
	var fall := clampf((_t - warn * 0.45) / (warn * 0.55), 0.0, 1.0)
	position = spot + Vector3.UP * float(SkyTuning.DUCK.high) * (1.0 - fall * fall)
	_art.scale = Vector3(1.0 - 0.1 * fall, 1.0 + 0.18 * fall, 1.0 - 0.1 * fall)
	if fall >= 1.0:
		_land()


func _land() -> void:
	way = Way.DOWN
	_t = 0.0
	_mark.hide()
	_squash = 0.46
	_springs = 0.0
	Bus.arena_moment.emit(&"sky_duck_land", spot, 1.5)
	ToyFx.ring(spot + Vector3.UP * 0.06, SkyTuning.DUCK.wave)
	for i in 10:
		ToyFx.poof(spot + Vector3(sin(i * TAU / 10.0), 0.1, cos(i * TAU / 10.0)) * Vector3(1.6, 1.0, 1.6))
	var t: Dictionary = SkyTuning.DUCK
	var flat := 0
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or not other.is_node_ready() or other.safe > 0.0 or is_instance_valid(sender) and other.is_ally(sender.me):
			continue
		var gap := other.center() - spot
		if gap.y < -1.0 or gap.y > 2.6:
			continue
		gap.y = 0.0
		var out := gap.normalized() if gap.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		if gap.length() < t.under:
			if other.take_hit(null, &"prop", t.power, other.center(), (out + Vector3.UP * 0.35).normalized()):
				other.hand.flatten(t.flat)
				flat += 1
				if is_instance_valid(sender):
					other.note_hit(sender.me)
					sender.scored(other, false)
		elif gap.length() < t.wave and other.is_grounded():
			other.take_hit(null, &"prop", t.wave_power, other.global_position + Vector3.UP * 0.2, (out + Vector3.UP).normalized())
	if flat:
		ToyFx.shout("SQUASH!" if flat == 1 else "SQUASH x%d!" % flat, spot + Vector3.UP * 3.4, Color("ffd21f"))
		Bus.arena_moment.emit(&"sky_duck_squash", spot, 0.8)
	reset_physics_interpolation()
	# Solid once whoever was under it is out from under it.
	get_tree().create_timer(0.3, false).timeout.connect(_wake)


func _wake() -> void:
	if way != Way.DOWN or is_queued_for_deletion():
		return
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	freeze = false
	linear_velocity = Vector3.UP * 1.5


func _sit(dt: float) -> void:
	if global_position.y < sky.game.arena.kill_height - 2.0:
		way = Way.GONE
		queue_free()
		return
	if _t > SkyTuning.DUCK.lasts:
		leave()
		return
	for other: Fighter in _met.keys():
		_met[other] -= dt
		if _met[other] <= 0.0:
			_met.erase(other)
	for other: Fighter in _bounced.keys():
		_bounced[other] -= dt
		if _bounced[other] <= 0.0:
			_bounced.erase(other)
	if freeze:
		return
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or not other.is_node_ready() or other.held_by():
			continue
		if other.is_grounded() and _row.has(other) and not _is_on_back(other):
			_row.erase(other)
		if not _bounced.has(other) and _is_on_back(other):
			_throw_up(other)
	_run_over()


func _is_on_back(other: Fighter) -> bool:
	var feet := other.global_position if not other.is_limp() else other.center() + Vector3.DOWN * 0.35
	var gap := global_transform.affine_inverse() * feet
	return gap.y > 0.95 and gap.y < BACK + 0.55 and Vector2(gap.x / (WIDE + 0.1), (gap.z + 0.05) / (LONG + 0.1)).length() < 1.0 and other.velocity().y < 1.5


func _throw_up(other: Fighter) -> void:
	_bounced[other] = 0.35
	var t: Dictionary = SkyTuning.DUCK
	var up := float(t.up) * ToyDrops.lightness()
	if other.is_limp():
		other.body.push(Vector3.UP * (up * 0.8 - other.velocity().y), 1.0)
	else:
		other.driver.leave_ground()
		other.driver.flow = Vector3(other.driver.flow.x, up, other.driver.flow.z) + other.stick() * float(t.forward)
		_row[other] = _row.get(other, 0) + 1
		if _row[other] == 3:
			Bus.dared.emit(other, &"sky_duck")
	_squeeze(0.34, global_position + Vector3.UP * BACK, 0.7)


func _squeeze(much: float, at: Vector3, loud: float) -> void:
	_squash = maxf(_squash, much)
	Bus.arena_moment.emit(&"sky_duck_squeak", at, loud)


## Sliding along with some speed, it takes people with it.
func _run_over() -> void:
	var t: Dictionary = SkyTuning.DUCK
	var flat := Vector3(linear_velocity.x, 0, linear_velocity.z)
	if flat.length() < t.rolls:
		return
	var from := by if is_instance_valid(by) else null
	for other in Fighter.all:
		if other == by and _quiet > 0.0 or other.state == Fighter.State.OUT or _met.has(other) or not other.is_node_ready() or from and from.is_ally(other):
			continue
		var gap := other.center() - global_position
		if gap.y < -0.3 or gap.y > 1.7:
			continue
		gap.y = 0.0
		if gap.length() > 1.95 or gap.dot(flat) < 0.0:
			continue
		_met[other] = 0.8
		var foe := from if from != other else null
		if other.take_hit(foe, &"prop", clampf(flat.length() * 1.15, 4.0, t.rams), other.center(), (flat.normalized() + Vector3.UP * 0.4).normalized()):
			_squeeze(0.2, global_position + Vector3.UP, 0.6)
			if foe:
				other.note_hit(foe)
				Bus.dared.emit(foe, &"sky_bowl")


## Any blow at all makes it squeak, and off it slides.
func struck(who: Fighter, _move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	if way != Way.DOWN or freeze:
		return
	var t: Dictionary = SkyTuning.DUCK
	by = who
	_quiet = 0.5
	var push := Vector3(direction.x, 0, direction.z).normalized()
	var along := maxf(0.0, linear_velocity.dot(push))
	linear_velocity = (push * (along * 0.6 + float(t.shove) + power * float(t.per_power))).limit_length(t.fastest) + Vector3.UP * 1.2
	angular_velocity.y = clampf((point - global_position).cross(push).y * 1.6, -2.5, 2.5)
	_squeeze(0.24, point, clampf(0.4 + power * 0.05, 0.4, 1.0))


func _process(delta: float) -> void:
	if way != Way.DOWN:
		return
	# A soft spring: it gives, it overshoots, it settles.
	var step := minf(delta, 0.04)
	_springs += (-150.0 * _squash - 9.0 * _springs) * step
	_squash += _springs * step
	var last := float(SkyTuning.DUCK.lasts) - _t
	var shiver := 0.05 * sin(_t * 50.0) if last < 1.6 else 0.0
	_art.scale = Vector3(1.0 + _squash * 0.55 + shiver, 1.0 - _squash, 1.0 + _squash * 0.55 - shiver)


## All the air goes out of it.
func leave() -> void:
	if way == Way.GONE:
		return
	way = Way.GONE
	Bus.arena_moment.emit(&"sky_duck_away", global_position, 0.8)
	ToyFx.scrap(_art, Vector3.UP * 6.0, 1.7, ToyFx.Goes.BALLOON)
	queue_free()
