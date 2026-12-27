class_name ToyMagnet
extends Toy
## Magnet: hold the button and whoever is in front comes sliding, toys jump out of their paws. Let go
## and it turns itself round: everything in front is fired off again.

const WAVES := 6

var _pulling := false
var _pushed := -1.0
var _waves := Node3D.new()
var _flow := 0.0
var _kick := 0.0
## Seconds each rival has been in the pull.
var _tug: Dictionary[Fighter, float] = {}


func build() -> void:
	title = "Magnet!"
	hue = Color("ff5a5a")
	uses = ToyTuning.MAGNET.uses
	art.add_child(ToyArt.part(&"magnet_body"))
	art.add_child(ToyArt.part(&"magnet_tips"))
	art.add_child(_waves)
	for i in WAVES:
		_waves.add_child(ToyArt.part(&"magnet_wave"))
	_waves.visible = false
	level = true
	fit = Transform3D(Basis.IDENTITY, Vector3(0.12, 0.05, 0.08))
	rest = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.15)
	_add_can(0.36, 0.96)


func pose() -> StringName:
	return &"toy_box"


func second_paw() -> Vector4:
	return Vector4(0.16, 0.0, 0.0, 0.9)


func pace() -> float:
	return 0.35 if busy else 1.0


func agility() -> float:
	return 0.3 if busy else 1.0


func begin() -> void:
	_pulling = false
	_pushed = -1.0
	_tug.clear()
	var way := user.hand.aim(ToyTuning.MAGNET.far, 0.45)
	user.facing = atan2(way.x, way.z)
	user.motion.play(&"toy_pull", SIDE)
	Bus.arena_moment.emit(&"toy_magnet_hum", user.center(), 0.6)


func use(dt: float, down: bool) -> void:
	var t: Dictionary = ToyTuning.MAGNET
	if _pushed >= 0.0:
		_pushed += dt
		if _pushed >= t.recover:
			finish()
		return
	if clock < t.warm:
		return
	_pulling = true
	if (down or clock < t.least) and clock < t.longest and left > 0.0:
		_pull(dt, t)
		return
	_pulling = false
	_pushed = 0.0
	uses -= 1
	_push(t)


## The way to somebody in front with nothing solid in between, or INF.
func _line_to(at: Vector3, far: float, cone: float) -> Vector3:
	var gap := at - user.center()
	var flat := Vector3(gap.x, 0, gap.z)
	if flat.length() > far or absf(gap.y) > 2.2 or flat.length() > 0.7 and flat.normalized().dot(user.forward()) < cone:
		return Vector3.INF
	if user.driver.look(user.center(), at, Layers.WORLD):
		return Vector3.INF
	return flat


func _pull(dt: float, t: Dictionary) -> void:
	for other in Fighter.all:
		if other == user or other.state == Fighter.State.OUT or other.safe > 0.0 or other.roll > 0.0 or other.hand.trap or user.is_ally(other):
			continue
		var gap := _line_to(other.center(), t.far, t.cone)
		if gap == Vector3.INF:
			continue
		var far := gap.length()
		var way := -gap / maxf(far, 0.01)
		_tug[other] = _tug.get(other, 0.0) + dt
		if _tug[other] - dt <= 0.0:
			other.note_hit(user)
			other.skin.set_mood(&"scared", 1.0)
		if other.hand.toy and _tug[other] > t.disarms and not other.hand.toy.busy:
			_snatch(other, way)
		var speed: float = t.pull * smoothstep(t.stuck * 0.8, t.stuck * 1.6, far)
		if other.is_guarding() and other.is_grounded():
			# Heels in.
			speed *= 0.2
		if other.is_limp():
			other.body.push(way * speed * 4.0 + Vector3.UP * 6.0, dt)
		elif other.in_control() and other.held_by() == null:
			other.glide = maxf(other.glide, dt * 2.5)
			var lean := other.stick() * 1.8
			var want := way * speed + lean
			var flow := Vector3(other.driver.flow.x, 0, other.driver.flow.z).move_toward(want, t.haste * dt)
			other.driver.flow = Vector3(flow.x, other.driver.flow.y, flow.z)
	for thing in _things(t.far):
		var gap := _line_to(thing.global_position + Vector3.UP * 0.2, t.far, t.cone)
		if gap == Vector3.INF:
			continue
		var way := -gap.normalized()
		var want := way * (8.0 if gap.length() > 1.3 else 0.0)
		thing.sleeping = false
		var speed := Vector3(thing.linear_velocity.x, 0, thing.linear_velocity.z).move_toward(want, 36.0 * dt)
		thing.linear_velocity = Vector3(speed.x, thing.linear_velocity.y, speed.z)


## Out of their paw and over here.
func _snatch(other: Fighter, way: Vector3) -> void:
	var prize := other.hand.toy
	other.hand.drop()
	prize.slippery = 0.7
	prize.linear_velocity = way * 7.0 + Vector3.UP * 4.5
	Bus.arena_moment.emit(&"toy_magnet_snatch", other.center(), 0.8)
	ToyFx.shout("Yoink!", other.center() + Vector3.UP * 0.9, hue)


## Loose things and blocks of ice within reach.
func _things(far: float) -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = far * 0.5
	query.shape = ball
	query.collision_mask = Layers.PROP
	query.transform = Transform3D(Basis.IDENTITY, user.center() + user.forward() * far * 0.5)
	for found in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var thing := found.collider as RigidBody3D
		if thing and not thing.freeze and thing.mass <= 20.0 and thing != user.grip.prop and not thing is ToyBubble and not thing.is_in_group(&"hang") or thing is ToyIce:
			out.append(thing)
	return out


## The poles change places.
func _push(t: Dictionary) -> void:
	_kick = 1.0
	user.motion.play(&"toy_shot", SIDE)
	Bus.swung.emit(user, move_id())
	Bus.arena_moment.emit(&"toy_magnet_push", user.center(), 0.9)
	var ahead := user.forward()
	ToyFx.pulse(user.center() + ahead * 0.8, ahead)
	user.driver.flow -= ahead * 2.6
	for other: Fighter in Fighter.all.duplicate():
		if other == user or other.state == Fighter.State.OUT or user.is_ally(other):
			continue
		var gap := _line_to(other.center(), t.push, 0.55)
		if gap == Vector3.INF:
			continue
		var power := lerpf(t.power * 1.08, t.power * 0.7, gap.length() / t.push)
		other.take_hit(user, move_id(), power, other.center(), (ahead + gap.normalized() * 0.5 + Vector3.UP * 0.35).normalized())
		if user == null or not busy:
			return
	for thing in _things(t.push + 0.6):
		if thing is ToyIce:
			(thing as ToyIce).struck(user, move_id(), t.power, thing.global_position, ahead)
			continue
		thing.linear_velocity = ahead * 13.0 + Vector3.UP * 3.0
		Crowd.launch(thing, user)


func interrupted() -> void:
	_pulling = false
	if user and user.motion.playing() == &"toy_pull":
		user.motion.stop()


func finish() -> void:
	_pulling = false
	super()


## Crackling arcs running in toward the poles, wider the further out they are.
func show_off(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, delta * 3.0)
	_flow += delta * 2.4
	_waves.visible = _pulling
	if _pulling:
		for i in WAVES:
			var wave := _waves.get_child(i) as MeshInstance3D
			var along := 1.0 - fposmod(_flow + float(i) / WAVES, 1.0)
			var far := lerpf(0.75, 4.4, along)
			var wide := lerpf(0.6, 2.8, along) * (1.0 + 0.05 * sin(_flow * 40.0 + i))
			wave.transform = Transform3D(Basis(Vector3.BACK, i * 1.1 + floorf(_flow * 9.0) * 0.7) * Basis.from_scale(Vector3(wide, wide * 0.9, wide * 0.6)), Vector3(0, 0.05, far))
			wave.scale *= smoothstep(0.0, 0.15, along) * smoothstep(1.0, 0.8, along) + 0.001
			wave.set_instance_shader_parameter(&"flash", 1.0)
	var shake := sin(_flow * 60.0) * 0.018 if _pulling else 0.0
	for part: Node3D in [art.get_child(0), art.get_child(1)]:
		part.position = Vector3(shake, 0, -0.28 * sin(_kick * PI) * _kick)
		part.rotation.z = TAU * 0.5 * smoothstep(0.0, 1.0, _kick)


func come_undone() -> void:
	_waves.visible = false
	for part: Node3D in [art.get_child(1), art.get_child(0)]:
		ToyFx.scrap(part, Vector3(randf_range(-2, 2), randf_range(3.5, 5.5), randf_range(-2, 2)))
