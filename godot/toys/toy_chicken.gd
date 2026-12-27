class_name ToyChicken
extends Toy
## Rubber chicken: slap, slap, slap, slap, and then the big one. Each slap in a row hurts more, and the
## fifth has a wind-up long enough to duck. It is not proud of any of this.

const TOP := 1.02

var _count := 0
var _forget := 0.0
var _last := false
var _sent := false
var _was := Vector3.ZERO
var _body: MeshInstance3D
var _flop := Vector2.ZERO
var _flop_speed := Vector2.ZERO
var _tip_was := Vector3.INF
var _stretch := 0.0


func build() -> void:
	title = "Rubber chicken!"
	hue = Color("ffd23a")
	uses = ToyTuning.CHICKEN.uses
	_body = ToyArt.part(&"chicken")
	art.add_child(_body)
	rest = Transform3D(Basis.IDENTITY, Vector3.UP * 0.2)
	_add_can(0.22, 1.2)


func pose() -> StringName:
	return &"toy_box"


func pace() -> float:
	return 0.7 if busy else 1.0


func agility() -> float:
	return 0.35 if busy else 1.0


func begin() -> void:
	_sent = false
	_last = _count == ToyTuning.CHICKEN.powers.size() - 1
	user.motion.play(&"toy_slap_big" if _last else &"toy_slap" if _count % 2 == 0 else &"toy_slap_back", SIDE)
	if _last:
		Bus.arena_moment.emit(&"toy_chicken_wind", global_position, 0.6)
	Bus.swung.emit(user, move_id())


func use(dt: float, _down: bool) -> void:
	var t: Dictionary = ToyTuning.CHICKEN
	var since: float = clock - (t.last_load if _last else 0.0)
	var tip := global_transform * (Vector3.UP * TOP)
	if since < t.start:
		var way := user.hand.aim(2.2, 0.8)
		user.facing = lerp_angle(user.facing, atan2(way.x, way.z), 1.0 - exp(-22.0 * dt))
	elif not _sent:
		_sent = true
		user.driver.flow += user.forward() * (t.step * (1.6 if _last else 1.0) + _chase())
		ToyFx.trail(_tip_now, t.end - t.start + 0.03, Color("fff1a0"), 0.13)
	_whip(clampf((since - t.start + 0.02) / 0.05, 0.0, 1.0) * (1.0 - smoothstep(t.end, t.end + 0.09, since)))
	if since >= t.start - dt and since <= t.end:
		_slap(t, tip)
		if user == null:
			return
	_was = tip
	if since < (t.last_recover if _last else t.recover):
		return
	uses -= 1
	if _last:
		_count = 0
	finish()
	if again and uses > 0 and not _last:
		start()


## The wrist snaps it out along the arm for the slap.
func _whip(share: float) -> void:
	fit = Transform3D(Basis(Vector3.RIGHT, 1.15 * share), Vector3.ZERO)


## Those already slapped back up a little; a few quick steps keep them in reach.
func _chase() -> float:
	var most := 0.0
	for other in Fighter.all:
		var gap := other.center() - user.center()
		gap.y = 0.0
		if other != user and not user.is_ally(other) and gap.length() < 2.7 and gap.normalized().dot(user.forward()) > 0.75:
			most = maxf(most, clampf((gap.length() - 1.15) * 6.5, 0.0, 8.0 if _last else 5.5))
	return most


func _slap(t: Dictionary, tip: Vector3) -> void:
	# The whole length of it slaps, not only the beak.
	var root := global_transform * (Vector3.UP * 0.35)
	var hits := touching(_was if _was.distance_to(tip) < 1.0 else tip, tip, 0.26)
	hits.append_array(touching(tip.lerp(root, 0.5), tip.lerp(root, 0.45), 0.26))
	var power: float = t.powers[_count]
	for other in hits:
		var way := user.forward()
		if other.take_hit(user, move_id(), power, skin_point(other, tip), way):
			_forget = t.forgets
			_stretch = 1.0
			Bus.arena_moment.emit(&"toy_chicken" if not _last else &"toy_chicken_big", tip, 0.4 + 0.12 * _count)
		if user == null:
			return
	if hits and _forget == t.forgets:
		_count = mini(_count + 1, t.powers.size() - 1) if not _last else 0
	strike_things(tip, 0.24, power + 2.0, user.forward())


func idle(dt: float) -> void:
	_whip(0.0)
	_forget -= dt
	if _forget <= 0.0:
		_count = 0


func interrupted() -> void:
	_count = 0
	_whip(0.0)


func _tip_now() -> Vector3:
	return art.global_transform * Vector3(_flop.x, TOP, _flop.y) if where == Where.HELD else Vector3.INF


## Limp rubber: the head is always late.
func show_off(delta: float) -> void:
	var tip := art.global_transform * (Vector3.UP * TOP)
	if _tip_was == Vector3.INF or _tip_was.distance_to(tip) > 2.0:
		_tip_was = tip
	var travel := art.global_basis.orthonormalized().inverse() * ((tip - _tip_was) / maxf(delta, 0.001))
	_tip_was = tip
	var step := minf(delta, 0.03)
	var goal := (Vector2(-travel.x, -travel.z) * 0.075).limit_length(0.75)
	var sag := art.global_basis.orthonormalized().inverse() * Vector3.DOWN
	goal += Vector2(sag.x, sag.z) * 0.3
	_flop_speed += ((goal - _flop) * 260.0 - _flop_speed * 11.0) * step
	_flop = (_flop + _flop_speed * step).limit_length(0.9)
	_stretch = move_toward(_stretch, 0.0, delta * 4.0)
	_body.set_instance_shader_parameter(&"flop", Vector3(_flop.x, 0.0, _flop.y))
	var pull := 1.0 + 0.16 * _stretch
	_body.scale = Vector3(1.0 / sqrt(pull), pull, 1.0 / sqrt(pull))


## All its air goes out at once.
func come_undone() -> void:
	Bus.arena_moment.emit(&"toy_chicken_wheeze", art.global_position, 0.7)
	_body.set_instance_shader_parameter(&"flop", Vector3.ZERO)
	ToyFx.scrap(_body, Vector3.UP * 5.0, 1.5, ToyFx.Goes.BALLOON)
