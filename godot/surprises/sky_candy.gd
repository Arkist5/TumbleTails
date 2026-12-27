class_name SkyCandy
extends Node3D
## A sweet out of the piñata. Walk over it and there is some energy back.

const HUES: Array[Color] = [Color("ff5a6e"), Color("ffd21f"), Color("5fdc6a"), Color("ff8fd0"), Color("5cc8ff")]

static var _turn := 0

var sky: SkySurprises
var _speed := Vector3.ZERO
var _age := 0.0
var _down := false
var _gone := false
var _hue := Color.WHITE
var _art: MeshInstance3D


func _init(from: SkySurprises, at: Vector3, speed: Vector3) -> void:
	sky = from
	position = at
	_speed = speed
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_to_group(&"toy_bits")


func _ready() -> void:
	_turn = (_turn + 1) % 5
	_hue = HUES[_turn]
	_art = SkyArt.part(StringName("candy_%d" % (_turn + 1)))
	_art.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	_art.scale = Vector3.ONE * 1.75
	add_child(_art)
	reset_physics_interpolation()


func is_down() -> bool:
	return _down and not _gone


func _physics_process(dt: float) -> void:
	if _gone:
		return
	_age += dt
	if _down:
		_art.position.y = 0.1 + 0.08 * sin(_age * 3.4)
		_art.rotation = Vector3(0.35, _age * 2.2, 0.0)
		_art.visible = _age < float(SkyTuning.CANDY.lasts) - 2.0 or fmod(_age, 0.24) < 0.15
	else:
		_fly(dt)
	if _age > SkyTuning.CANDY.lasts or global_position.y < sky.game.arena.kill_height:
		leave()
	elif _age > SkyTuning.CANDY.waits:
		_offer()


func _fly(dt: float) -> void:
	_speed.y -= 16.0 * dt
	var to := global_position + _speed * dt
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, to + _speed.normalized() * 0.18, Layers.WORLD))
	if hit:
		if hit.normal.y > 0.6 and _speed.y < 0.0:
			if _speed.y > -4.0:
				_down = true
				to = hit.position + Vector3.UP * 0.2
			else:
				_speed = Vector3(_speed.x * 0.5, -_speed.y * 0.4, _speed.z * 0.5)
				to = global_position
		else:
			_speed = _speed.bounce(hit.normal) * 0.5
			to = global_position
	global_position = to
	_art.rotate_x(dt * 8.0)


func _offer() -> void:
	for fighter in Fighter.all:
		if fighter.state != Fighter.State.ACTIVE or not fighter.is_node_ready():
			continue
		var gap := fighter.global_position + Vector3.UP * 0.4 - global_position
		if Vector2(gap.x, gap.z).length() < SkyTuning.CANDY.reach and absf(gap.y) < 1.1:
			fighter.stamina = minf(100.0, fighter.stamina + float(SkyTuning.CANDY.energy))
			Bus.arena_moment.emit(&"sky_candy", global_position, 0.4 if fighter.is_bot else 0.7)
			for i in 5:
				ToyFx.glint(global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0, 0.6), randf_range(-0.3, 0.3)), _hue)
			_gone = true
			queue_free()
			return


func leave() -> void:
	if _gone:
		return
	_gone = true
	ToyFx.scrap(_art, Vector3.UP * 2.5, 0.5)
	queue_free()
