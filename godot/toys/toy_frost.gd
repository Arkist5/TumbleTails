class_name ToyFrost
extends Node3D
## One zap of cold on its way.

var by: Fighter
var speed := Vector3.ZERO

var _age := 0.0
var _art := Node3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _done := false


func _init(from: Fighter, at_speed: Vector3) -> void:
	by = from
	speed = at_speed
	add_to_group(&"toy_bits")


func _ready() -> void:
	for i in 3:
		var bit := ToyArt.part(StringName("ice_bit_%d" % i))
		bit.position = Vector3(sin(i * TAU / 3.0), cos(i * TAU / 3.0), 0.0) * 0.1
		bit.set_instance_shader_parameter(&"flash", 0.7)
		bit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		_art.add_child(bit)
	add_child(_art)
	_ray.collision_mask = Layers.WORLD | Layers.PROP
	reset_physics_interpolation()


func _process(_delta: float) -> void:
	ToyFx.frost_trail(global_position)


func _physics_process(dt: float) -> void:
	if _done:
		return
	_age += dt
	var from := global_position
	speed.y -= ToyTuning.FREEZER.gravity * dt
	var to := from + speed * dt
	global_position = to
	_art.rotation = Vector3(_age * 13.0, _age * 9.0, _age * 17.0)
	var way := Vector3(speed.x, 0, speed.z).normalized()
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or other.state == Fighter.State.RECOVERING or other.safe > 0.0 or other.roll > 0.12 or other == by and _age < 0.5 or is_instance_valid(by) and by.is_ally(other):
			continue
		if other.center().distance_squared_to(to) > 4.0:
			continue
		var close := INF
		for part in Ragdoll.COUNT:
			close = minf(close, other.body.sweep(part, from, to))
		if close < 0.24 and _meet(other, to, way):
			return
	_ray.from = from
	_ray.to = to + way * 0.1 + Vector3.DOWN * 0.06
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		_done = true
		var thing := hit.collider as Node3D
		if thing is ToyTrap and is_instance_valid(by):
			(thing as ToyTrap).struck(by, &"toy_freezer", 3.0, hit.position, way)
		if hit.normal.y > 0.75 and not thing is ToyTrap:
			get_parent().add_child(ToySlick.new(hit))
		else:
			ToyFx.frost(hit.position, 0.6)
		Bus.arena_moment.emit(&"toy_freeze_catch", hit.position, 0.25)
		queue_free()
	elif _age > 4.0:
		queue_free()


## True when it is spent.
func _meet(other: Fighter, at: Vector3, way: Vector3) -> bool:
	if other.hand.shields(by, 2.0, at, way):
		_fizzle(at)
		return true
	if other.is_guarding() and other.forward().dot(way) < -0.3:
		var perfect := other.strikes.perfect
		Bus.blocked.emit(other, by, 4.0, at, perfect)
		if not perfect:
			_fizzle(at)
			return true
		# Straight back where it came from.
		var from := by
		by = other
		_age = 0.1
		var gap := from.center() - at if is_instance_valid(from) else -way * 5.0
		var time: float = maxf(0.1, Vector2(gap.x, gap.z).length() / ToyTuning.FREEZER.speed)
		speed = Vector3(gap.x / time, gap.y / time + ToyTuning.FREEZER.gravity * time * 0.5, gap.z / time)
		other.strikes.perfect = false
		return false
	_done = true
	get_parent().add_child(ToyIce.new(by if is_instance_valid(by) else null, other, way))
	queue_free()
	return true


func _fizzle(at: Vector3) -> void:
	_done = true
	ToyFx.frost(at, 0.6)
	queue_free()
