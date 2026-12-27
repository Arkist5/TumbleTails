class_name BossMouse
extends RigidBody3D
## A clockwork mouse. Runs at people and trips them, until somebody bonks it over, picks it up
## and throws it at the one who sent it.

enum State { AWAY, HOP, RUN, TURNED, THROWN }

const SIZE := 0.42
const LIFE := 16.0

var state := State.AWAY
var boss: Boss
var age := 0.0
var target: Fighter
var pace := 4.2
var _art := Node3D.new()
var _key: Node3D
var _since := 0.0
var _by: Fighter
var _bite := 0.0
var _was := Vector3.ZERO


func setup(of: Boss, body: Mesh, key: Mesh, paint: Material) -> void:
	boss = of
	mass = 7.0
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	var ball := SphereShape3D.new()
	ball.radius = SIZE
	var holder := CollisionShape3D.new()
	holder.shape = ball
	holder.position.y = SIZE
	add_child(holder)
	add_child(_art)
	var skin := MeshInstance3D.new()
	skin.mesh = body
	skin.material_override = paint
	_art.add_child(skin)
	var little := MeshInstance3D.new()
	little.mesh = key
	little.material_override = paint
	little.position = Vector3(0, 0.62, -0.2)
	_art.add_child(little)
	_key = little
	add_to_group(&"grabbable")
	body_entered.connect(_touched)
	Bus.thrown.connect(_on_thrown)
	leave()


func is_here() -> bool:
	return state != State.AWAY


func held_by() -> Fighter:
	return Grip._who_holds(self)


func leave() -> void:
	state = State.AWAY
	var holder := held_by()
	if holder:
		holder.grip.let_go()
	visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
	_by = null


func hop_out(from: Vector3, speed: Vector3, quick: float) -> void:
	state = State.HOP
	age = 0.0
	_since = 0.0
	_bite = 0.6
	pace = quick
	visible = true
	freeze = false
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	global_transform = Transform3D(Basis.IDENTITY, from)
	linear_velocity = speed
	angular_velocity = Vector3.ZERO
	_upright(true)
	reset_physics_interpolation()


func _upright(on: bool) -> void:
	axis_lock_angular_x = on
	axis_lock_angular_z = on


func struck(by: Fighter, _move: StringName, _power: float, point: Vector3, _way: Vector3) -> void:
	if state == State.AWAY:
		return
	_by = by
	if state != State.THROWN:
		_turn_over()
	Bus.mode_moment.emit(&"boss_mouse_bonk", point, 0.25)


func _turn_over() -> void:
	state = State.TURNED
	_since = 0.0
	_upright(false)


func _on_thrown(by: Fighter, what: Node3D, _power: float) -> void:
	if what == self and state != State.AWAY:
		_by = by
		state = State.THROWN
		_since = 0.0
		_upright(false)


func _touched(other: Node) -> void:
	if other is BossPart and _was.length() > 3.0 and (state == State.THROWN or state == State.TURNED and _by):
		(other as BossPart).struck(_by, &"mouse", 14.0, global_position, _was.normalized())
		boss.look.burst(global_position, 1.0)
		leave.call_deferred()


func _physics_process(delta: float) -> void:
	if state == State.AWAY:
		return
	age += delta
	_since += delta
	_bite -= delta
	_was = linear_velocity
	if global_position.y < -5.0:
		leave()
		return
	var holder := held_by()
	if holder:
		if state != State.TURNED:
			_turn_over()
		_by = holder
		_since = 0.0
	match state:
		State.HOP:
			if _since > 0.35 and absf(linear_velocity.y) < 0.6:
				state = State.RUN
		State.RUN:
			_run(delta)
		State.TURNED:
			# On its back, legs going. It rights itself if nobody takes the chance.
			if holder == null and _since > 5.0:
				_since = 0.0
				state = State.RUN
				global_basis = Basis.IDENTITY
				_upright(true)
		State.THROWN:
			if _since > 2.2:
				_turn_over()
	if age > LIFE and holder == null and state != State.THROWN:
		boss.look.burst(global_position + Vector3.UP * 0.3, 0.6)
		Bus.mode_moment.emit(&"boss_mouse_pop", global_position, 0.1)
		leave()


func _run(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not boss.can_be_hit(target) or fmod(age, 3.0) < delta:
		target = boss.nearest_target(global_position)
	var goal := target.global_position if target else Vector3.ZERO
	var gap := goal - global_position
	gap.y = 0.0
	if gap.length() > 1.2:
		var step := boss.map.path_step(global_position, Vector3(goal.x, 0, goal.z)) - global_position
		step.y = 0.0
		if step.length() > 0.1:
			gap = step
	var way := gap.normalized() if gap.length() > 0.05 else Vector3.ZERO
	# Weaving, and shying off for a moment after a bite.
	way = way.rotated(Vector3.UP, sin(age * 5.0 + get_index()) * 0.45)
	if _bite > 0.0 and age > 1.2:
		way = -way * 0.5
	if not boss.map.is_floor(global_position + way * 0.8 + Vector3.UP * 0.2):
		way = (Vector3(0, 0, 0) - global_position).normalized()
	var slow := 1.0 - smoothstep(LIFE - 3.0, LIFE, age) * 0.8
	var flat := Vector3(linear_velocity.x, 0, linear_velocity.z).lerp(way * pace * slow, 1.0 - exp(-5.0 * delta))
	linear_velocity.x = flat.x
	linear_velocity.z = flat.z
	if flat.length() > 0.4:
		var yaw := atan2(flat.x, flat.z)
		var now := atan2(global_basis.z.x, global_basis.z.z)
		angular_velocity.y = angle_difference(now, yaw) * 12.0
	if target and _bite <= 0.0:
		for fighter in Fighter.all:
			var near := fighter.global_position - global_position
			if near.length() < 0.95 and boss.smack(fighter, 6.2, global_position + Vector3.UP * 0.3, (near + flat * 0.2).normalized(), false):
				_bite = 1.6
				linear_velocity = -near.normalized() * 3.0 + Vector3.UP * 3.0
				Bus.mode_moment.emit(&"boss_mouse_bite", global_position, 0.2)
				break


func _process(delta: float) -> void:
	if state == State.AWAY:
		return
	_key.rotation.y += delta * (9.0 if state == State.RUN else 20.0)
	var t := age * 22.0
	_art.position.y = absf(sin(t)) * 0.05 if state == State.RUN else 0.0
	_art.rotation.z = sin(t) * 0.07 if state == State.RUN else 0.0
