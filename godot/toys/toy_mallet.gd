class_name ToyMallet
extends Toy
## Squeaky mallet: a long look back, a big swing down, and whoever is under it goes flat and then far.
## The joke: it weighs more than you do. A miss leaves you standing there with it stuck in the floor.

const TOP := 0.76

var _head: MeshInstance3D
var _was := Vector3.ZERO
var _squash := 0.0
var _landed := false
var _trail: ToyTrail


func build() -> void:
	title = "Squeaky mallet!"
	hue = Color("ff5a5f")
	uses = ToyTuning.MALLET.uses
	art.add_child(ToyArt.part(&"mallet_grip"))
	_head = ToyArt.part(&"mallet_head", Vector3.UP * TOP)
	art.add_child(_head)
	_add_can(0.3, 0.6)
	# It stands on its head, handle in the air.
	rest = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.UP * (TOP + 0.3))


func pose() -> StringName:
	return &"toy_shoulder"


func pace() -> float:
	if not busy:
		return 1.0
	return 0.42 if clock < ToyTuning.MALLET.start else 0.06


func agility() -> float:
	return 1.0 if not busy else 0.4 if clock < ToyTuning.MALLET.load else 0.0


func second_paw() -> Vector4:
	return Vector4(0, 0.26, 0, smoothstep(0.02, 0.14, clock) * smoothstep(1.02, 0.85, clock)) if busy else Vector4.ZERO


func begin() -> void:
	_landed = false
	user.motion.play(&"toy_mallet", SIDE)
	user.skin.set_mood(&"focused", 1.0)
	Bus.swung.emit(user, &"toy_mallet")


func use(dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.MALLET
	_shoulder(dt, 0.0)
	var at := global_transform * (Vector3.UP * TOP)
	if clock < t.load:
		var way := user.hand.aim(2.6, 0.7)
		user.facing = lerp_angle(user.facing, atan2(way.x, way.z), 1.0 - exp(-7.0 * dt))
	elif clock - dt < t.load:
		user.driver.flow += user.forward() * 2.4
		_trail = ToyFx.trail(_head_now, 0.34, Color("fff3c4"), 0.3)
	if clock >= t.start and clock <= t.end and not _landed:
		for other in touching(_was if _was.distance_to(at) < 1.2 else at, at, t.radius):
			_squeak(other, at)
		if strike_things(at, t.radius, t.power, user.forward()) and _hit:
			_bump(at)
	if clock >= t.slam and not _landed:
		_landed = true
		_slam(at)
	_was = at
	if clock >= t.recover:
		uses -= 1
		finish()


func idle(dt: float) -> void:
	_shoulder(dt, 1.0)


func _head_now() -> Vector3:
	return art.global_transform * (Vector3.UP * TOP) if where == Where.HELD else Vector3.INF


func _squeak(other: Fighter, at: Vector3) -> void:
	var t: Dictionary = ToyTuning.MALLET
	var way := user.forward()
	var by := user
	if not other.take_hit(by, move_id(), t.power, skin_point(other, at), (way + Vector3.UP * t.up).normalized()):
		return
	other.hand.flatten(t.flat)
	if other.is_limp():
		other.body.push(way * t.extra + Vector3.UP * 1.2, 1.0)
		Crowd.launch(other, by)
	_bump(at)


func _bump(at: Vector3) -> void:
	if _squash < 0.6:
		Bus.arena_moment.emit(&"toy_mallet_hit", at, 1.0)
	_squash = 1.0


## The head meets the floor. Close by, everybody hops.
func _slam(at: Vector3) -> void:
	var t: Dictionary = ToyTuning.MALLET
	var down := user.driver.look(at + Vector3.UP * 0.8, at + Vector3.DOWN * 1.0)
	if down.is_empty():
		return
	_squash = 1.0
	Bus.arena_moment.emit(&"toy_mallet_slam", down.position, 0.7)
	ToyFx.ring(down.position + down.normal * 0.05, t.wave)
	for other in Fighter.all:
		if other == user or _hit.has(other) or not other.is_grounded() or user.is_ally(other):
			continue
		var gap: Vector3 = other.global_position - down.position
		if absf(gap.y) < 0.7 and Vector2(gap.x, gap.z).length() < t.wave:
			gap.y = 0.0
			other.take_hit(user, &"toy_mallet_wave", t.wave_power, other.global_position + Vector3.UP * 0.2, (gap.normalized() + Vector3.UP).normalized())


func interrupted() -> void:
	if user and user.motion.playing() == &"toy_mallet":
		user.motion.stop()


func show_off(delta: float) -> void:
	_squash = move_toward(_squash, 0.0, delta * 1.8)
	var give := _squash * _squash * absf(cos(_squash * 14.0))
	_head.scale = Vector3(1.0 + give * 0.28, 1.0 + give * 0.28, 1.0 - give * 0.5)


## The head drops off with a bonk and rolls away; the handle has had enough too.
func come_undone() -> void:
	ToyFx.scrap(_head, Vector3(0, 0.5, 0) + Vector3(art.global_basis.z.x, 0, art.global_basis.z.z) * 1.6)
	ToyFx.scrap(art.get_node(^"mallet_grip") as Node3D, Vector3(randf_range(-1, 1), 5.5, randf_range(-1, 1)))
