class_name SkyFish
extends Node3D
## One fish out of the rain. It slaps whoever is under it and flops about for a moment. A swing at the right
## moment sends it into somebody else's face.

enum Way { FALLING, FLYING, DOWN, GONE }

var sky: SkySurprises
var spot := Vector3.ZERO
var way := Way.FALLING
## On whose behalf it falls, if somebody on a cloud sent it.
var sender: CloudRider

var _normal := Vector3.UP
var _t := 0.0
var _long: float = SkyTuning.FISH.falls
var _speed := Vector3.ZERO
var _by: Fighter
var _mark: MeshInstance3D
var _art := Node3D.new()
var _spin := randf_range(-3.0, 3.0)
var _seen := {}


func _init(from: SkySurprises, at: Vector3, normal: Vector3) -> void:
	sky = from
	spot = at
	_normal = normal
	_long *= randf_range(0.92, 1.15)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_to_group(&"toy_bits")


func _ready() -> void:
	position = spot + Vector3.UP * SkyTuning.FISH.high
	reset_physics_interpolation()
	add_child(_art)
	var fish := ToyArt.part(&"fish")
	fish.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_art.add_child(fish)
	_art.scale = Vector3.ONE * randf_range(0.95, 1.4)
	_mark = SkyArt.mark(Color("5cc8ff"), 0.62)
	add_child(_mark)
	SkyArt.lay(_mark, spot, _normal, 0.62)


func hurry(seconds: float) -> void:
	_long = seconds * randf_range(0.92, 1.15)


func is_up() -> bool:
	return way == Way.FALLING


func is_noticed(who: Fighter, nous: float) -> bool:
	if not _seen.has(who):
		_seen[who] = randf() < 0.2 + 0.5 * nous
	return _seen[who]


func _physics_process(dt: float) -> void:
	_t += dt
	match way:
		Way.FALLING:
			_come_down()
		Way.FLYING:
			_fly(dt)
		Way.DOWN:
			_flop()


func _come_down() -> void:
	var f := minf(1.0, _t / _long)
	# Nose first, faster and faster.
	global_position = spot + Vector3.UP * float(SkyTuning.FISH.high) * (1.0 - f * lerpf(0.75, 1.0, f))
	_art.rotation = Vector3(PI * 0.5, _t * _spin * 2.0, sin(_t * 30.0) * 0.25)
	_mark.set_instance_shader_parameter(&"close", f)
	_mark.set_instance_shader_parameter(&"show", smoothstep(0.0, 0.2, _t))
	if global_position.y - spot.y < 3.4:
		for other in Fighter.all:
			# For people the moment is what counts, not the exact height of a paw.
			if not other.is_bot and _can_hit(other) and other.state == Fighter.State.ACTIVE and other.strikes.is_quick() and other.center().distance_to(global_position) < SkyTuning.FISH.bat:
				_bat(other)
				return
			if _can_hit(other) and _meets(other, SkyTuning.FISH.reach):
				_reach(other)
				return
	if f >= 1.0:
		_land()


func _can_hit(other: Fighter) -> bool:
	return other.is_node_ready() and other.state != Fighter.State.OUT and other.safe <= 0.0 and other != _by and not (_by == null and is_instance_valid(sender) and other.is_ally(sender.me))


func _meets(other: Fighter, reach: float) -> bool:
	var head := other.body.bodies[Ragdoll.HEAD].global_position
	var gap := global_position - head
	return Vector2(gap.x, gap.z).length() < reach and gap.y < 0.55 and gap.y > -1.4


func _reach(other: Fighter) -> void:
	if other.state == Fighter.State.ACTIVE and other.strikes.is_quick():
		_bat(other)
		return
	if other.is_guarding():
		var perfect: bool = other.strikes.perfect
		Bus.blocked.emit(other, null, 3.0, global_position, perfect)
		if perfect:
			_bat(other)
		else:
			_tumble_off(other.forward() * 2.5 + Vector3.UP * 5.0)
		return
	_slap(other, Vector3.DOWN * 0.4 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.6)


## Off it goes, at whoever is nearest that way.
func _bat(who: Fighter) -> void:
	way = Way.FLYING
	_t = 0.0
	_by = who
	_mark.hide()
	var aim := who.forward()
	var best := 0.55
	for other in Fighter.all:
		if other == who or other.is_ally(who) or not _can_hit(other):
			continue
		var gap := other.center() - who.center()
		if gap.length() < 9.0 and gap.normalized().dot(who.forward()) > best:
			best = gap.normalized().dot(who.forward())
			aim = gap.normalized()
	_speed = aim * float(SkyTuning.FISH.batted) + Vector3.UP * 1.6
	global_position = who.center() + aim * 0.7
	reset_physics_interpolation()
	Bus.arena_moment.emit(&"cloud_bat", global_position, 0.8)
	ToyFx.shout("Fish back!", global_position + Vector3.UP * 0.8, Color("ffd21f"))
	Bus.dared.emit(who, &"sky_bat")


func _fly(dt: float) -> void:
	_speed.y -= 7.0 * dt
	global_position += _speed * dt
	_art.basis = Basis.looking_at(-_speed.normalized(), Vector3.UP).rotated(_speed.normalized(), _t * 14.0).scaled(_art.scale) if absf(_speed.normalized().y) < 0.99 else _art.basis
	for other in Fighter.all:
		if _can_hit(other) and not other.is_ally(_by) and other.center().distance_to(global_position) < 0.75:
			_slap(other, _speed.normalized() + Vector3.UP * 0.3)
			return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + _speed * dt * 1.5, Layers.WORLD))
	if hit or _t > 1.6:
		_tumble_off(-_speed * 0.2 + Vector3.UP * 4.0)


func _slap(other: Fighter, to: Vector3) -> void:
	var by := _by if is_instance_valid(_by) else null
	if other.take_hit(by, &"toy_fish", SkyTuning.FISH.power * (1.5 if by else 1.0), global_position, to.normalized()):
		if by:
			other.note_hit(by)
		elif is_instance_valid(sender):
			other.note_hit(sender.me)
			sender.scored(other, false)
		Bus.arena_moment.emit(&"cloud_slap", global_position, 0.6)
		if not other.is_bot or by or randf() < 0.3:
			ToyFx.shout(["Slap!", "Fishy!", "Splat!", "Blub!"].pick_random(), global_position + Vector3.UP * 0.6, Color("8fd3ff"))
		ToyFx.soap(global_position, 0.3)
	_tumble_off(Vector3(randf_range(-3, 3), 5.0, randf_range(-3, 3)))


func _land() -> void:
	way = Way.DOWN
	_t = 0.0
	_mark.hide()
	global_position = spot + _normal * 0.15
	reset_physics_interpolation()
	Bus.arena_moment.emit(&"sky_fish_down", spot, 0.35)
	ToyFx.soap(spot + Vector3.UP * 0.1, 0.25)


func _flop() -> void:
	var left := 1.0 - _t / float(SkyTuning.FISH.flops)
	if left <= 0.0:
		_tumble_off(Vector3.UP * 3.0)
		return
	_art.position.y = absf(sin(_t * 11.0)) * 0.4 * left
	_art.rotation = Vector3(0.0, _spin + _t * 3.0 * left, PI * 0.5 + sin(_t * 22.0) * 0.5 * left)


func _tumble_off(speed: Vector3) -> void:
	if way == Way.GONE:
		return
	way = Way.GONE
	for part in _art.get_children():
		ToyFx.scrap(part as Node3D, speed, 1.0)
	queue_free()


func leave() -> void:
	_tumble_off(Vector3.UP * 3.0)
