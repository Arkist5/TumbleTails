class_name ToyRocketShot
extends Node3D
## A rocket nobody is sitting on any more. It goes straight on until it meets something, and then it goes off.

var by: Fighter
var speed := Vector3.ZERO

var _age := 0.0
var _look: MeshInstance3D
var _flame: MeshInstance3D
var _ray := PhysicsRayQueryParameters3D.new()
var _done := false
var _smoke := 0.0


func _init(from: Fighter, at_speed: Vector3) -> void:
	by = from
	speed = at_speed
	add_to_group(&"toy_bits")


func _ready() -> void:
	_look = ToyArt.part(&"rocket")
	_look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_flame = ToyRocket.make_flame()
	_flame.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_look.add_child(_flame)
	add_child(_look)
	_ray.collision_mask = Layers.WORLD | Layers.PROP
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if _done:
		return
	_age += dt
	var way := speed.normalized()
	var from := global_position + way * 0.7
	global_position += speed * dt
	_look.rotation.z = _age * 9.0
	var to := global_position + way * 0.8
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or other == by and _age < 0.6 or is_instance_valid(by) and by.is_ally(other):
			continue
		if other.center().distance_squared_to(to) > 6.0:
			continue
		for part in Ragdoll.COUNT:
			if other.body.sweep(part, from, to) < 0.34:
				_go_off(to)
				return
	_ray.from = from - way * 0.5
	_ray.to = to
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit or _age > ToyTuning.ROCKET.flies:
		_go_off(hit.position if hit else to)


func _process(delta: float) -> void:
	ToyRocket.draw_flame(_flame, 1.2, _age)
	_smoke -= delta
	if _smoke <= 0.0:
		_smoke = 0.03
		ToyFx.exhaust(global_transform * Vector3(0, 0, -0.75), -global_basis.z)


func _go_off(at: Vector3) -> void:
	_done = true
	boom(at, by if is_instance_valid(by) else null, null)
	queue_free()


## Everybody near goes flying, `spared` excepted: whoever has just been thrown off already.
static func boom(at: Vector3, from: Fighter, spared: Fighter) -> void:
	var t: Dictionary = ToyTuning.ROCKET
	Bus.arena_moment.emit(&"toy_rocket_bang", at, 1.1)
	ToyFx.bang(at)
	for other: Fighter in Fighter.all.duplicate():
		if other == spared or other.state == Fighter.State.OUT or from and other != from and from.is_ally(other):
			continue
		var gap := other.center() - at
		if gap.length() > t.reach:
			continue
		var power := lerpf(t.blast[1], t.blast[0], gap.length() / float(t.reach))
		gap.y = 0.0
		var way := (gap.normalized() + Vector3.UP * 0.5).normalized()
		if other.take_hit(from if from != other else null, &"toy_rocket", power, other.center(), way):
			other.skin.set_mood(&"dizzy", 1.2)
	for toy in Toy.all:
		if not toy.freeze and toy.global_position.distance_to(at) < t.reach:
			toy.apply_central_impulse(((toy.global_position - at).normalized() * 4.0 + Vector3.UP * 4.0) * toy.mass)
