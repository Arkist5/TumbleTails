class_name ToyPieShot
extends Node3D
## A pie on its way to a face.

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
	_art.add_child(ToyArt.part(&"pie_tin"))
	_art.add_child(ToyArt.part(&"pie_cream"))
	for part: Node3D in _art.get_children():
		part.position.y = -0.12
		part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	add_child(_art)
	_ray.collision_mask = Layers.WORLD | Layers.PROP


func _physics_process(dt: float) -> void:
	if _done:
		return
	_age += dt
	var from := global_position
	speed.y -= ToyTuning.PIE.gravity * dt
	var to := from + speed * dt
	global_position = to
	var way := Vector3(speed.x, 0, speed.z).normalized()
	# Tin last, cream first.
	var tip := minf(1.0, _age / 0.18) * 1.35
	_art.basis = Basis(way.cross(Vector3.UP).normalized(), -tip) * Basis(Vector3.UP, _age * 7.0)
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or other == by and _age < 0.5 or is_instance_valid(by) and by.is_ally(other):
			continue
		if other.center().distance_squared_to(to) > 4.0:
			continue
		var close := INF
		for part in Ragdoll.COUNT:
			close = minf(close, other.body.sweep(part, from, to))
		if close < 0.2 and _meet(other, to, way):
			return
	_ray.from = from
	_ray.to = to + way * 0.12
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		var thing := hit.collider as Node3D
		if thing and thing.has_method(&"struck") and is_instance_valid(by):
			thing.call(&"struck", by, &"toy_pie", 4.0, hit.position, way)
		_splat(hit.position, hit.normal)
	elif _age > 4.0:
		queue_free()


## True when the pie is spent.
func _meet(other: Fighter, at: Vector3, way: Vector3) -> bool:
	var facing := other.forward().dot(way) < -0.3
	if other.hand.shields(by, 2.0, at, way):
		_splat(at, -way)
		return true
	if other.is_guarding() and facing:
		var perfect := other.strikes.perfect
		Bus.blocked.emit(other, by, ToyTuning.PIE.power, at, perfect)
		if not perfect:
			_splat(at, -way)
			return true
		# Return to sender.
		var from := by
		by = other
		_age = 0.1
		var gap := from.center() - at if is_instance_valid(from) else -way * 5.0
		gap.y = 0.0
		var flat: float = maxf(ToyTuning.PIE.speed, gap.length() * 1.4)
		var time := gap.length() / flat
		speed = gap.normalized() * flat + Vector3.UP * (ToyTuning.PIE.gravity * time * 0.5 + 0.8)
		other.strikes.perfect = false
		return false
	if not other.take_hit(by if other != by else null, &"toy_pie", ToyTuning.PIE.power, at, way):
		return false
	other.hand.cream(ToyTuning.PIE.blind)
	_splat(at, -way)
	return true


func _splat(at: Vector3, normal: Vector3) -> void:
	_done = true
	Bus.arena_moment.emit(&"toy_pie_splat", at, 0.8)
	ToyFx.cream(at, normal * 3.5, 14)
	ToyFx.scrap(_art.get_child(0) as Node3D, normal * 1.5 + Vector3.UP * 3.0, 0.6)
	queue_free()
