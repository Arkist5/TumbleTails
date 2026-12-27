class_name ToyUmbrella
extends Toy
## Umbrella: hold the punch button and it is up, against fists and weather. In the air it is a
## parachute. Let go and it snaps shut in somebody's face. Hit it too hard and it turns inside out.

const TOP := 0.98

var up := false
var _open := 0.0
var _shut_at := -1.0
var _held := 0.0
var _strength: float = ToyTuning.UMBRELLA.holds
var _shake := 0.0
var _was := Vector3.ZERO
var _tilt := 0.0
var _puffed := false
var _dome: MeshInstance3D


func build() -> void:
	title = "Umbrella!"
	hue = Color("ff8f7a")
	uses = ToyTuning.UMBRELLA.uses
	art.add_child(ToyArt.part(&"umbrella_pole"))
	_dome = ToyArt.part(&"umbrella_top", Vector3.UP * TOP)
	art.add_child(_dome)
	rest = Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.UP * 0.33)
	_add_can(0.36, 1.1)
	_open = 1.0
	_place()


func pose() -> StringName:
	if not up:
		return &"toy_shoulder"
	return &"toy_glide" if user and not user.is_grounded() else &"toy_shield"


func pace() -> float:
	return 0.62 if up else 0.4 if busy else 1.0


func agility() -> float:
	return 0.7 if up else 0.2 if busy else 1.0


func flies() -> bool:
	return true


func begin() -> void:
	up = false
	_puffed = false
	_shut_at = -1.0
	_held = 0.0


func use(dt: float, down: bool) -> void:
	var t: Dictionary = ToyTuning.UMBRELLA
	_held += dt
	_back = 0.0
	if _shut_at < 0.0:
		if _held >= t.open and not up:
			up = true
			Bus.arena_moment.emit(&"toy_umbrella_open", global_position, 0.7)
			_puff(t)
		if up:
			_glide(dt, t)
		if not down and _held > t.open + 0.16 or left <= 0.0:
			up = false
			_shut_at = _held
			uses -= 1
			user.motion.play(&"toy_swat", SIDE)
			Bus.swung.emit(user, move_id())
			Bus.arena_moment.emit(&"toy_umbrella_shut", global_position, 0.5)
		return
	var since := _held - _shut_at
	if since < t.load:
		var way := user.hand.aim(2.4, 0.6)
		user.facing = lerp_angle(user.facing, atan2(way.x, way.z), 1.0 - exp(-12.0 * dt))
	elif since - dt < t.load:
		user.driver.flow += user.forward() * 1.8
		ToyFx.trail(_tip_now, 0.2, Color.WHITE, 0.18)
	var tip := global_transform * (Vector3.UP * 0.85)
	if since >= t.start and since <= t.end:
		for other in touching(_was, tip, 0.27):
			other.take_hit(user, move_id(), t.power, skin_point(other, tip), user.forward())
			if user == null:
				return
		strike_things(tip, 0.25, t.power, user.forward())
	_was = tip
	if since >= t.recover:
		finish()


func idle(dt: float) -> void:
	_shoulder(dt, 1.0)


func _tip_now() -> Vector3:
	return art.global_transform * (Vector3.UP * 0.95) if where == Where.HELD else Vector3.INF


## Fwump: the air in front of it goes somewhere, and so does whoever stood there.
func _puff(t: Dictionary) -> void:
	ToyFx.gust(user.center() + user.forward() * 0.6, user.forward())
	for other in Fighter.all:
		if other == user or other.state == Fighter.State.OUT or user.is_ally(other):
			continue
		var gap := other.center() - user.center()
		if absf(gap.y) > 1.0:
			continue
		gap.y = 0.0
		if gap.length() < t.puff_reach and gap.normalized().dot(user.forward()) > 0.35:
			other.take_hit(user, &"toy_umbrella_puff", t.puff, other.center(), user.forward())


func _glide(dt: float, t: Dictionary) -> void:
	if user.is_grounded():
		return
	var flow := user.driver.flow
	if flow.y < -t.falls:
		flow.y = lerpf(flow.y, -t.falls, 1.0 - exp(-14.0 * dt))
	# It carries you where you lean.
	var lean := user.stick()
	flow.x += lean.x * 7.0 * dt
	flow.z += lean.z * 7.0 * dt
	var flat := Vector2(flow.x, flow.z).limit_length(6.2)
	user.driver.flow = Vector3(flat.x, flow.y, flat.y)


func shields(by: Fighter, power: float, point: Vector3, direction: Vector3) -> bool:
	if not up:
		return false
	var way := Vector3(direction.x, 0, direction.z).normalized()
	var covered := way.dot(user.forward()) < -0.25 if user.is_grounded() else direction.normalized().y < -0.5
	if by and user.is_grounded():
		var gap := by.center() - user.center()
		gap.y = 0.0
		covered = gap.normalized().dot(user.forward()) > 0.3
	if not covered:
		return false
	_strength -= power
	_shake = 1.0
	user.driver.flow += way * power * 0.3
	if by:
		by.driver.flow -= way * power * 0.42
		Bus.blocked.emit(user, by, power, point, false)
	Bus.arena_moment.emit(&"toy_umbrella_block", point, clampf(power / 12.0, 0.2, 1.0))
	if power >= ToyTuning.UMBRELLA.bursts or _strength <= 0.0:
		user.flinch = 0.3
		fall_apart()
	return true


## Out of the wind behind it; a sail when it blows from the back.
func sheltered(push: Vector3) -> Vector3:
	if not up:
		return push
	var flat := Vector3(push.x, 0, push.z)
	if flat.length() < 0.5:
		return push
	var with := flat.normalized().dot(user.forward())
	if not user.is_grounded():
		return push + flat * (ToyTuning.UMBRELLA.sail - 1.0)
	var share := lerpf(1.0, ToyTuning.UMBRELLA.shelter, smoothstep(0.1, 0.6, -with)) if with < 0.0 else lerpf(1.0, ToyTuning.UMBRELLA.sail, with)
	return Vector3(flat.x * share, push.y, flat.z * share)


func interrupted() -> void:
	up = false


func dropped() -> void:
	up = false


func show_off(delta: float) -> void:
	var want := 1.0 if up or where != Where.HELD else 0.0
	_open += (want - _open) * (1.0 - exp(-(26.0 if want > _open else 34.0) * delta))
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	# On the ground it leans into whatever is coming.
	var lean := 0.0
	if up and is_instance_valid(user) and user.is_grounded():
		lean = 0.95
	_tilt += (lean - _tilt) * (1.0 - exp(-16.0 * delta))
	# Up, it is held where it is wanted whatever the arm does.
	level = up
	if busy:
		fit = Transform3D(Basis(Vector3.RIGHT, _tilt), Vector3.ZERO)
	_place()


func _place() -> void:
	var pop := _open + sin(_open * PI) * 0.12
	var wide := lerpf(0.17, 1.0, pop) * (1.0 + sin(_shake * 24.0) * _shake * 0.08)
	_dome.scale = Vector3(wide, lerpf(2.3, 1.0, _open), wide)


## Inside out, and away with the wind.
func come_undone() -> void:
	_dome.scale = Vector3(0.75, -1.5, 0.75)
	ToyFx.scrap(_dome, Vector3.UP * 4.5 - art.global_basis.z * 2.0, 1.0, ToyFx.Goes.LEAF)
	ToyFx.scrap(art.get_node(^"umbrella_pole") as Node3D, Vector3(randf_range(-1, 1), 3.5, randf_range(-1, 1)))
