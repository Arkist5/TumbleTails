class_name RuinsProp
extends RigidBody3D
## Something loose to grab and throw. Hurts by its speed. Pots shatter.

## Levels add their own kinds here before they set props up.
static var KINDS := {
	pot = {mass = 7.0, hurt = 0.95, breaks = 5.2, sound = &"pot"},
	ball = {mass = 26.0, hurt = 1.25, breaks = INF, sound = &"stone"},
	bench = {mass = 16.0, hurt = 1.05, breaks = INF, sound = &"wood"},
	gong = {mass = 18.0, hurt = 1.05, breaks = INF, sound = &"gong_chime"},
}
const HURTS_FROM := 4.2
## This long after a throw or a blow the fighters' own code decides who it knocks over.
const IN_FLIGHT := 1.6

var kind := "pot"
## Who threw it last, for credit.
var thrower: Fighter
var _home: Transform3D
var _was := Vector3.ZERO
var _quiet := 0.0
var _flying := 0.0
var _hurt := {}
var _shards: Array[RigidBody3D] = []
var _shard_homes: Array[Transform3D] = []
var _broken := -1.0
var _art: Node3D


func setup(what: String, at: Transform3D, shapes: Array, art: Node3D, shard_meshes: Array[Mesh], material: Material) -> void:
	kind = what
	transform = at
	_home = at
	mass = KINDS[kind].mass
	collision_layer = 8
	collision_mask = 1 | 2 | 4 | 8
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = true
	angular_damp = 0.4 if kind == "ball" else 0.8
	var rough := PhysicsMaterial.new()
	rough.friction = 0.8
	rough.bounce = 0.15
	physics_material_override = rough
	for entry: Array in shapes:
		var holder := CollisionShape3D.new()
		holder.shape = entry[0]
		holder.transform = entry[1]
		add_child(holder)
	add_child(art)
	_art = art
	add_to_group(&"grabbable")
	add_to_group(&"props")
	body_entered.connect(_touched)
	Bus.thrown.connect(_on_thrown)
	for mesh in shard_meshes:
		_add_shard(mesh, material)


func _add_shard(mesh: Mesh, material: Material) -> void:
	var shard := RigidBody3D.new()
	var box := mesh.get_aabb()
	shard.top_level = true
	shard.mass = 0.6
	shard.collision_layer = 0
	shard.collision_mask = 1
	shard.freeze = true
	shard.visible = false
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size * 0.8
	holder.shape = shape
	shard.add_child(holder)
	var look := MeshInstance3D.new()
	look.mesh = mesh
	look.material_override = material
	look.position = -box.get_center()
	shard.add_child(look)
	add_child(shard)
	_shards.append(shard)
	_shard_homes.append(Transform3D(Basis.IDENTITY, box.get_center()))


func _on_thrown(by: Fighter, target: Node3D, _power: float) -> void:
	if target == self:
		thrower = by
		_flying = IN_FLIGHT


func reset() -> void:
	thrower = null
	_hurt.clear()
	_broken = -1.0
	_flying = 0.0
	freeze = false
	_art.visible = true
	collision_layer = 8
	collision_mask = 1 | 2 | 4 | 8
	transform = _home
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_was = Vector3.ZERO
	reset_physics_interpolation()
	for shard in _shards:
		_stow(shard)


func _stow(shard: RigidBody3D) -> void:
	shard.freeze = true
	shard.visible = false
	shard.collision_mask = 0


func is_gone() -> bool:
	return not _art.visible


## Told about a blow. Whoever landed it has already pushed us.
func struck(by: Fighter, _move: StringName, power: float, _point: Vector3, _direction: Vector3) -> void:
	thrower = by
	_flying = IN_FLIGHT
	if power > KINDS[kind].breaks + 2.5:
		shatter()


func _physics_process(delta: float) -> void:
	_quiet -= delta
	_flying -= delta
	for who: Fighter in _hurt.keys():
		_hurt[who] -= delta
		if _hurt[who] <= 0.0:
			_hurt.erase(who)
	if _broken >= 0.0:
		_broken += delta
		if _broken > 3.4:
			for shard in _shards:
				if shard.visible:
					shard.get_child(1).scale = Vector3.ONE * clampf(4.2 - _broken, 0.01, 0.8) / 0.8
		if _broken > 4.2:
			_broken = -1.0
			for shard in _shards:
				_stow(shard)
	elif _art.visible:
		_was = linear_velocity
		if thrower and _was.length() < 0.6 and _quiet < -1.0:
			thrower = null


func _touched(other: Node) -> void:
	if not _art.visible:
		return
	var fighter := RuinsBell.fighter_of(other)
	var their := Vector3.ZERO
	if other is RigidBody3D:
		their = (other as RigidBody3D).linear_velocity
	var speed := (_was - their).length()
	if fighter:
		if fighter == thrower and _quiet > -0.25:
			return
		var away := fighter.center() - global_position
		var closing := _was.dot(away.normalized())
		if _flying <= 0.0 and closing > HURTS_FROM and not _hurt.has(fighter):
			_hurt[fighter] = 0.8
			fighter.take_hit(thrower, &"prop", minf(closing * float(KINDS[kind].hurt), 12.0), global_position, (_was.normalized() + Vector3.UP * 0.3).normalized())
	if speed > 2.2 and _quiet <= 0.0:
		_quiet = 0.18
		Bus.arena_moment.emit(KINDS[kind].sound, global_position, clampf(speed / 11.0, 0.05, 1.0))
	if _was.length() > KINDS[kind].breaks:
		shatter()


func shatter() -> void:
	if _shards.is_empty() or not _art.visible:
		return
	Bus.arena_moment.emit(&"pot_crack", global_position, 0.8)
	_broken = 0.0
	var here := global_transform
	_art.visible = false
	set_deferred(&"freeze", true)
	set_deferred(&"collision_layer", 0)
	set_deferred(&"collision_mask", 0)
	for i in _shards.size():
		_burst.call_deferred(_shards[i], here * _shard_homes[i], here.origin)


func _burst(shard: RigidBody3D, at: Transform3D, middle: Vector3) -> void:
	shard.global_transform = at
	shard.reset_physics_interpolation()
	shard.visible = true
	shard.get_child(1).scale = Vector3.ONE
	shard.collision_mask = 1
	shard.freeze = false
	var out := (at.origin - middle).normalized()
	shard.linear_velocity = _was * 0.35 + out * randf_range(1.6, 3.4) + Vector3.UP * randf_range(1.5, 3.2)
	shard.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))


func lose() -> void:
	_art.visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
