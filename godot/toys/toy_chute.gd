class_name ToyChute
extends Node3D
## The hanky a toy comes down on, and the mark on the floor where it will land. If that floor goes, it
## drifts to better ground.

const HANG := 0.92
## Seconds the mark stays lit under a toy that has landed.
const GOES := 0.8

static var _mark_look: ShaderMaterial

var drops: ToyDrops
var toy: Toy
var spot := Vector3.ZERO

var _at := Vector3.ZERO
var _age := 0.0
var _speed: float = ToyTuning.DROP_SPEED
var _hanky: MeshInstance3D
var _mark: MeshInstance3D
var _high := 1.0
var _look_in := 0.0
var _away := -1.0
var _cut := false
var _normal := Vector3.UP


func _init(from: ToyDrops, with: Toy, to: Vector3) -> void:
	drops = from
	toy = with
	spot = to
	_at = to + Vector3.UP * ToyTuning.DROP_FROM
	_high = ToyTuning.DROP_FROM
	process_physics_priority = -5


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hanky = ToyArt.part(&"chute")
	_hanky.set_instance_shader_parameter(&"melts", 1.0)
	add_child(_hanky)
	_mark = make_mark()
	add_child(_mark)
	_mark.set_instance_shader_parameter(&"tint", toy.hue)
	toy.where = Toy.Where.FALLING
	toy.freeze = true
	toy.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	toy.global_position = _at
	toy.reset_physics_interpolation()
	_feel_floor()
	Bus.arena_moment.emit(&"toy_drop", _at, 0.5)


static func make_mark() -> MeshInstance3D:
	if _mark_look == null:
		_mark_look = ShaderMaterial.new()
		_mark_look.shader = load("res://toys/toy_mark.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.6
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.material_override = _mark_look
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mark


func _physics_process(dt: float) -> void:
	_age += dt
	if _away >= 0.0:
		_away += dt
		if _away > maxf(GOES, 0.1) and (not is_instance_valid(toy) or toy.where != Toy.Where.LOOSE):
			queue_free()
		return
	if not is_instance_valid(toy) or toy.where != Toy.Where.FALLING:
		# Snatched out of the air.
		_let_go()
		return
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.2
		_check_floor()
	if _cut:
		_speed += Tuning.GRAVITY * dt
	_at.y -= _speed * dt
	_at.x = lerpf(_at.x, spot.x, 1.0 - exp(-1.6 * dt))
	_at.z = lerpf(_at.z, spot.z, 1.0 - exp(-1.6 * dt))
	var sway := sin(_age * 2.1) * 0.16 * clampf((_at.y - spot.y) / 2.0, 0.0, 1.0)
	toy.global_transform = Transform3D(Basis(Vector3.UP, _age * 0.9) * Basis(Vector3.BACK, sway), _at + Vector3(sway * 1.2, 0, 0))
	if _at.y <= spot.y + 0.05:
		_land()


func _land() -> void:
	toy.global_position = spot + Vector3.UP * 0.06
	_let_go()
	toy.let_fall(Vector3.UP * 1.6, Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
	toy.landed_at(spot)
	Bus.arena_moment.emit(&"toy_land", spot, 0.6)
	ToyFx.poof(spot + Vector3.UP * 0.1)


## Somebody hit it on the way down: the strings go and it drops like a stone.
func cut() -> void:
	_cut = true


func _let_go() -> void:
	_away = 0.0


func _check_floor() -> void:
	if toy.knocked:
		_cut = true
	var arena := drops.place()
	if arena == null or _cut or arena.is_safe(spot + Vector3.UP * 0.05, 1.2):
		_feel_floor()
		return
	var other := drops.find_spot(spot, 5.0)
	if other != Vector3.INF:
		_at.y += other.y - spot.y
		spot = other
		_feel_floor()


func _feel_floor() -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.6, spot + Vector3.DOWN * 0.8, Layers.WORLD))
	if hit:
		spot.y = hit.position.y
		_normal = hit.normal


func _process(delta: float) -> void:
	var here := is_instance_valid(toy)
	if _away < 0.0 and here:
		var frame := toy.global_transform
		var billow := 1.0 + 0.04 * sin(_age * 7.0)
		_hanky.global_transform = Transform3D(frame.basis * Basis.from_scale(Vector3(billow, 2.0 - billow, billow)), frame.origin + frame.basis.y * (toy.tall() - HANG))
		_hanky.visible = not _cut
		_mark.set_instance_shader_parameter(&"close", clampf(1.0 - (_at.y - spot.y) / _high, 0.0, 1.0))
		_mark.set_instance_shader_parameter(&"show", smoothstep(0.0, 0.25, _age))
	else:
		# The hanky folds up on itself and slips away sideways.
		var t := clampf(_away / 0.7, 0.0, 1.0)
		_hanky.visible = t < 1.0 and not _cut
		_hanky.global_position += Vector3(1.6 + 1.2 * sin(_away * 9.0), 1.5 - 2.6 * t, 0.5) * delta
		_hanky.scale = Vector3(1.0 - 0.75 * t, 1.0 - 0.55 * t * t, 1.0 - 0.75 * t).max(Vector3.ONE * 0.02)
		_hanky.rotate_object_local(Vector3.RIGHT, delta * 2.2)
		var waiting := here and toy.where == Toy.Where.LOOSE
		if waiting:
			spot = toy.global_position
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.6, spot + Vector3.DOWN * 1.5, Layers.WORLD))
			waiting = not hit.is_empty()
			if hit:
				spot = hit.position
				_normal = hit.normal
			if randf() < delta * 2.2:
				ToyFx.glint(toy.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.2), randf_range(-0.4, 0.4)), toy.hue)
		_mark.set_instance_shader_parameter(&"close", 1.0)
		_mark.set_instance_shader_parameter(&"show", 0.75 if waiting else 0.0)
	var side := _normal.cross(Vector3.BACK).normalized()
	_mark.global_transform = Transform3D(Basis(side, _normal, side.cross(_normal)), spot + _normal * 0.045)
