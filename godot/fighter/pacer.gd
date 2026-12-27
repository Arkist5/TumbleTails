class_name Pacer
extends RefCounted
## Has Motion work out a new pose only as often as anyone could tell the difference: every tick while
## something quick happens, every second one on the move, every fourth when standing about. Poses are
## made for a moment just ahead and blended toward, so the body still gets its own target every tick.
## Anything new (a button, a blow, a landing) is answered in the tick it happens.

const TICK := 1.0 / 120.0
## Ticks from one pose to the next for anyone turning, fighting, holding or held. The same under any load,
## because where the limbs are decides who gets hit.
const MOVING := 2
## Walking or running on without turning, and standing about, by Overload level.
const CRUISING: Array[int] = [3, 4, 4, 4]
const STILL: Array[int] = [4, 6, 8, 8]
## Ticks after something new during which nobody counts as standing about.
const SETTLE := 40

## This tick's pose of each Ragdoll part, in the space of the driver.
var pose: Array[Transform3D] = []

var _f: Fighter
var _feed: MotionFeed
var _bone: PackedInt32Array = []
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []
var _span := 1
var _left := 0
var _signs := -1
var _fresh_for := 0
var _asleep := false
var _was_at := Vector3.ZERO
var _was_facing := 0.0


func _init(fighter: Fighter, feed: MotionFeed) -> void:
	_f = fighter
	_feed = feed
	for part in Ragdoll.COUNT:
		_bone.append(_f.skin.skeleton.find_bone(Ragdoll.BONES[part]))
	for buffer: Array[Transform3D] in [pose, _from, _to]:
		buffer.resize(Ragdoll.COUNT)


## A pose for right now, whatever is planned.
func now() -> void:
	_signs = _read_signs()
	_asleep = false
	_was_at = _f.driver.global_position
	_was_facing = _f.facing
	_make(1)


func tick() -> void:
	var signs := _read_signs()
	var news := signs != _signs or _f.driver.landing > 0.0 or _f.motion.has_news()
	_signs = signs
	if _f.is_limp():
		# Nobody sees Motion's idea of a limp body; the real one is all there is.
		if not _asleep:
			_make(1)
			_asleep = true
		return
	if _asleep:
		_asleep = false
		_f.motion.skip_to(Transform3D(Basis(Vector3.UP, _f.facing), _f.driver.global_position), _f.velocity())
		news = true
	if news:
		_fresh_for = SETTLE
		_make(1)
	elif _left > 0:
		_left -= 1
		_blend()
	else:
		# Up to this animal's own turn, which spreads the work of a crowd over the ticks.
		var span := _pick_span()
		_make(span - (Engine.get_physics_frames() + _f.seat) % span)
	_fresh_for -= 1
	_was_at = _f.driver.global_position
	_was_facing = _f.facing


## What the pose depends on that changes at once.
func _read_signs() -> int:
	var strikes := _f.strikes
	return (_f.state | int(_f.driver.grounded) << 4 | int(strikes.guarding) << 5 | int(strikes.windup > 0.0) << 6
		| int(_f.intent.move.length_squared() > 0.01) << 11 | int(_f.flinch > 0.0) << 7 | int(_f.grip.is_busy()) << 8 | int(_f.grip.is_reaching()) << 9 | int(_f.roll > 0.0) << 10)


func _pick_span() -> int:
	if _f.strikes.is_quick() or _f.strikes.move == &"" and _f.motion.is_quick():
		return 1
	if _fresh_for > 0 or _f.state != Fighter.State.ACTIVE or _f.motion.playing() != &"" or _f.grip.is_busy() or _f.grip.holder:
		return MOVING
	if _f.driver.flow.length_squared() > 0.04:
		return CRUISING[Overload.level] if absf(_f.turn) < 1.5 and _f.driver.grounded else MOVING
	return STILL[Overload.level]


func _make(span: int) -> void:
	var ahead := span - 1
	var at := _f.driver.global_position
	var yaw := _f.facing
	if ahead:
		var by := at - _was_at
		by.y = 0.0
		if by.length_squared() < 0.09:
			if _f.driver.grounded:
				var up := _f.driver.normal
				by.y = -(up.x * by.x + up.z * by.z) / up.y + _f.driver.ride.y * TICK
			else:
				by.y = _f.driver.flow.y * TICK
			at += by * ahead
		yaw += angle_difference(_was_facing, _f.facing) * ahead
	_feed.fill(at, yaw, span)
	_f.motion.advance(TICK * span)
	var made := _f.motion.pose
	_span = span
	_left = ahead
	if ahead == 0:
		for part in Ragdoll.COUNT:
			pose[part] = made[_bone[part]]
		return
	for part in Ragdoll.COUNT:
		_from[part] = pose[part]
		_to[part] = made[_bone[part]]
	_blend()


func _blend() -> void:
	if _left == 0:
		for part in Ragdoll.COUNT:
			pose[part] = _to[part]
		return
	var share := 1.0 - float(_left) / _span
	for part in Ragdoll.COUNT:
		pose[part] = _from[part].interpolate_with(_to[part], share)
