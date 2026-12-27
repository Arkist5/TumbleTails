class_name GaleCannon
extends StaticBody3D
## The bellows cannon: turns slowly on its stand. Hit it anywhere and it sneezes a wall of air out
## of its horn. Whoever hit it gets the credit.

signal fired(at: Vector3, way: Vector3)

const TURN := 0.62
const INHALE := 0.2
const REFILL := 2.6
const CONE := 0.52
const NEAR_POWER := 10.8
const FAR_POWER := 6.2
const MOUTH := 0.75

var reach := 6.4
var yaw := 0.0
## 1 full of air, 0 just sneezed.
var full := 1.0
var by: Fighter
var turn_way := 1.0
var _inhale := -1.0
var _jolt := 0.0


func setup(data: Dictionary) -> void:
	position = Vector3(data.at[0], data.at[1], data.at[2])
	reach = data.reach
	collision_layer = 1
	collision_mask = 0
	var holder := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.62
	shape.height = 1.3
	holder.shape = shape
	holder.position.y = 0.65
	add_child(holder)


func reset() -> void:
	yaw = 0.7
	full = 1.0
	by = null
	turn_way = 1.0
	_inhale = -1.0
	_jolt = 0.0


func way() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


## How squeezed the bellows are, for the look: below 0 breathing in, above 0 squashed flat.
func squeeze() -> float:
	if _inhale >= 0.0:
		return -0.35 * (1.0 - _inhale / INHALE)
	return (1.0 - full) * 0.62


func struck(who: Fighter, _move: StringName, _power: float, _point: Vector3, _direction: Vector3) -> void:
	set_off(who)


func set_off(who: Fighter) -> void:
	if full < 1.0 or _inhale >= 0.0:
		return
	by = who
	_inhale = INHALE
	Bus.arena_moment.emit(&"fan_chain", global_position, 0.3)


func advance(delta: float, props: Array[RuinsProp]) -> void:
	if _inhale >= 0.0:
		_inhale -= delta
		if _inhale < 0.0:
			_fire(props)
		return
	full = minf(1.0, full + delta / REFILL)
	if full >= 1.0:
		_feel_bumps()
	_jolt = move_toward(_jolt, 0.0, delta * 3.0)
	yaw = wrapf(yaw + turn_way * TURN * delta * (1.0 + _jolt * 2.0), -PI, PI)


## An animal thrown into it sets it off too, to the credit of the thrower.
func _feel_bumps() -> void:
	for fighter in Fighter.all:
		if fighter.is_node_ready() and fighter.state != Fighter.State.OUT and fighter.is_limp():
			var gap := fighter.center() - global_position
			if Vector2(gap.x, gap.z).length() < 1.05 and gap.y < 1.9 and gap.y > -0.2 and fighter.velocity().length() > 2.4:
				set_off(fighter.last_hit_by)
				return


func _fire(props: Array[RuinsProp]) -> void:
	full = 0.0
	_jolt = 1.0
	turn_way = -turn_way
	var out := way()
	var mouth := global_position + Vector3.UP * MOUTH
	fired.emit(mouth + out * 0.8, out)
	Bus.arena_moment.emit(&"fan_puff", mouth, 0.95)
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT or not fighter.is_node_ready():
			continue
		var share := caught(fighter.center())
		if share <= 0.0:
			continue
		var from := by if is_instance_valid(by) and by != fighter else null
		var blow := fighter.center() - mouth
		blow.y = 0.0
		blow = (blow.normalized() * 0.5 + out * 0.8).normalized()
		fighter.take_hit(from, &"prop", lerpf(FAR_POWER, NEAR_POWER, share), fighter.center() - blow * 0.3, (blow + Vector3.UP * 0.42).normalized())
	for prop in props:
		var share := caught(prop.global_position + Vector3.UP * 0.3)
		if share > 0.0 and not prop.is_gone():
			prop.thrower = by
			prop.sleeping = false
			prop.apply_central_impulse((out + Vector3.UP * 0.35) * prop.mass * lerpf(5.0, 10.0, share))


## 0 out of the blast .. 1 right at the horn.
func caught(at: Vector3) -> float:
	var gap := at - global_position
	if absf(gap.y - 0.8) > 1.9:
		return 0.0
	gap.y = 0.0
	var far := gap.length()
	if far > reach or far < 0.2 or gap.normalized().dot(way()) < cos(CONE + 0.35 / maxf(far, 0.6)):
		return 0.0
	return 1.0 - far / reach * 0.9


func threatens(at: Vector3) -> bool:
	return _inhale >= 0.0 and caught(at + Vector3.UP * 0.8) > 0.0


## It keeps turning, so what counts is where the horn will point by the time somebody gets there.
func chances(map: GaleMap) -> Array[Chance]:
	var out: Array[Chance] = []
	if full < 1.0 or _inhale >= 0.0:
		return out
	for side in 3:
		var angle := yaw + PI + (side - 1) * 1.1
		var stand := global_position + Vector3(sin(angle), 0, cos(angle)) * 1.25
		if not map.is_floor(stand + Vector3.UP * 0.1, 1.5):
			continue
		var chance := Chance.make(StringName("cannon%d" % side), &"kick", stand, global_position)
		chance.delay = INHALE
		chance.catches = func(at: Vector3, after: float) -> float:
			var gap := (at - global_position).rotated(Vector3.UP, -turn_way * TURN * minf(after, 2.5))
			return minf(1.0, caught(global_position + gap) * 1.5)
		out.append(chance)
	return out
