class_name GaleWind
extends Node
## The weather. Calm, then a tell, then a gust: it pushes animals and loose things, except in the
## lee of something solid. What the floor and the bots are told comes from the same sums.

enum Phase { CALM, TELL, BLOW }

const TELL := 2.0
const RISE := 0.45
const FADE := 0.7
## Metres per second squared at strength 1. Walking friction eats most of it, the air none.
const ON_FOOT := 25.0
const IDLE := 13.0
const BRACED := 7.0
const IN_AIR := 9.0
const LIMP := 10.5
const LIMP_LIFT := 5.0
const LOOSE := 14.5
## Nothing is blown faster than the air itself, metres per second.
const AIR_SPEED := 9.0
## Pockets of calm are worked out again this often, in ticks.
const LOOK_EVERY := 6
const WAYS := [0.0, PI, 0.42, PI - 0.42, -0.35, PI + 0.35]

## A pocket of still air behind something: x, z, half width across the wind, length downwind.
class Lee:
	var at := Vector2.ZERO
	var half := 0.5
	var long := 2.0
	var low := 0.0
	var high := 1.0
	var prop: RuinsProp
	var chunk: StringName


var arena: Arena
var map: GaleMap
var phase := Phase.CALM
## Where it blows to, flat. During a tell it is already the way it is going to blow.
var way := Vector3.RIGHT
## 0 still .. 1 a full gust .. 1.5 late in the round.
var strength := 0.0
var power := 1.0
var time := 0.0
var length := 3.6
var count := 0
var lees: Array[Lee] = []
var _solid: Array[Lee] = []
var _chance := RandomNumberGenerator.new()
var _last := -1
var _tick := 0


func setup(in_arena: Arena, floors: GaleMap) -> void:
	arena = in_arena
	map = floors
	for block: Dictionary in map.data.blocks:
		var lee := Lee.new()
		lee.at = Vector2(block.x, block.z)
		lee.low = block.y
		lee.high = block.y + block.size[1]
		lee.chunk = block.chunk
		_solid.append(lee)


func reset(seed_from: int) -> void:
	phase = Phase.CALM
	strength = 0.0
	power = 1.0
	time = 8.0
	count = 0
	_last = -1
	_chance.seed = seed_from
	way = Vector3.RIGHT
	lees.clear()


func calm_for() -> float:
	return clampf(9.5 - map.clock * 0.055, 5.0, 9.5)


## Seconds until it blows, 0 while it does.
func due() -> float:
	match phase:
		Phase.CALM:
			return time + TELL
		Phase.TELL:
			return time
	return 0.0


func advance(delta: float, props: Array[RuinsProp]) -> void:
	time -= delta
	_tick += 1
	match phase:
		Phase.CALM:
			strength = 0.0
			if time <= 0.0:
				call_gust()
		Phase.TELL:
			if time <= 0.0:
				phase = Phase.BLOW
				time = length
				Bus.arena_moment.emit(&"gust", arena.focus().get_center() - way * 5.0, 0.7 * power)
		Phase.BLOW:
			strength = power * smoothstep(0.0, RISE, length - time) * smoothstep(0.0, FADE, time)
			if time <= 0.0:
				phase = Phase.CALM
				time = calm_for()
				lees.clear()
			else:
				_push(props)
	if phase != Phase.CALM and (_tick % LOOK_EVERY == 0 or lees.is_empty()):
		_find_lees(props)


func call_gust(to := NAN) -> void:
	count += 1
	var pick := _chance.randi_range(0, WAYS.size() - 1)
	# Never the same way twice, and mostly there and back again.
	if _last >= 0 and pick % 2 == _last % 2:
		pick = (pick + 1) % WAYS.size()
	_last = pick
	var angle: float = WAYS[pick] if is_nan(to) else to
	way = Vector3(cos(angle), 0, sin(angle))
	power = lerpf(1.0, 1.5, smoothstep(30.0, 85.0, map.clock))
	length = lerpf(3.4, 4.6, smoothstep(20.0, 80.0, map.clock))
	phase = Phase.TELL
	time = TELL
	var from := "left" if way.x > 0.0 else "right"
	if count == 1 or power > 1.12:
		Bus.arena_warning.emit(&"gust", ("Gust from the %s! Get behind something!" if power < 1.2 else "Huge gust from the %s! Hold on!") % from)
	Bus.arena_moment.emit(&"wind_chime", arena.focus().get_center() - way * 9.0, 0.5 * power)


func _find_lees(props: Array[RuinsProp]) -> void:
	lees.clear()
	var across := Vector2(-way.z, way.x)
	for i in _solid.size():
		var lee := _solid[i]
		if not _stands(lee.chunk):
			continue
		var block: Dictionary = map.data.blocks[i]
		var yaw: float = block.yaw
		var side := Vector2(cos(yaw), -sin(yaw))
		var deep := Vector2(sin(yaw), cos(yaw))
		lee.half = absf(side.dot(across)) * block.size[0] / 2.0 + absf(deep.dot(across)) * block.size[2] / 2.0
		lee.long = 1.5 + (lee.high - lee.low) * 1.35
		lees.append(lee)
	for prop in props:
		if prop.kind != "crate" and prop.kind != "barrel" or prop.is_gone() or prop.linear_velocity.length_squared() > 9.0:
			continue
		var lee := Lee.new()
		lee.prop = prop
		var at := prop.global_position
		lee.at = Vector2(at.x, at.z)
		lee.half = 0.46
		lee.long = 1.75
		lee.low = at.y - 0.1
		lee.high = at.y + 0.8
		lees.append(lee)


func _stands(chunk: StringName) -> bool:
	for s in map.surfaces:
		if s.id == chunk:
			return map.stands(s)
	return false


## 1 in the open, down to 0.06 tucked in behind something.
func exposure(at: Vector3, but: RuinsProp = null) -> float:
	var out := 1.0
	for lee in lees:
		var x := at.x - lee.at.x
		var z := at.z - lee.at.y
		var down := x * way.x + z * way.z
		if down < 0.1 or down > lee.long or at.y < lee.low - 0.4 or at.y > lee.high + 0.1 or lee.prop and lee.prop == but:
			continue
		var side := absf(x * way.z - z * way.x)
		var still := smoothstep(lee.half + 0.3, lee.half - 0.1, side) * smoothstep(lee.long, lee.long * 0.65, down)
		out = minf(out, 1.0 - still * 0.94)
	return out


func _push(props: Array[RuinsProp]) -> void:
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT or not fighter.is_node_ready():
			continue
		var open := exposure(fighter.global_position + Vector3.UP * 0.15 if not fighter.is_limp() else fighter.center() - Vector3.UP * 0.3)
		var blow := strength * open
		if blow < 0.02:
			continue
		if not fighter.in_control():
			fighter.push(way * LIMP * blow * _drag(fighter.velocity()) + Vector3.UP * LIMP_LIFT * minf(blow, 1.3))
		elif not fighter.is_grounded():
			fighter.push(way * IN_AIR * blow * _drag(fighter.velocity() * 0.8))
		else:
			fighter.push(way * (BRACED if fighter.is_guarding() else IDLE if fighter.intent.move.length_squared() < 0.04 else ON_FOOT) * blow)
	# Loose things take turns: a third of them each tick, three times as hard.
	for i in range(_tick % 3, props.size(), 3):
		var prop := props[i]
		if prop.is_gone():
			continue
		var blow := strength * exposure(prop.global_position + Vector3.UP * 0.2, prop)
		var size: float = {crate = 0.95, barrel = 1.0, jug = 1.05}.get(prop.kind, 1.0)
		if blow > 0.05:
			prop.sleeping = false
			prop.apply_central_force((way * LOOSE * size * _drag(prop.linear_velocity * 1.6) + Vector3.UP * 4.0) * prop.mass * blow * 3.0)


func _drag(speed: Vector3) -> float:
	return clampf(1.0 - speed.dot(way) / (AIR_SPEED * power), 0.0, 1.3)


## Would the wind have you off the edge from here within `ahead` seconds?
func threatens(at: Vector3, ahead: float) -> bool:
	if phase == Phase.CALM or due() > ahead or phase == Phase.BLOW and time < 0.5:
		return false
	return map.room(at, way, 1.6 + 0.5 * power) < 1.5 + 0.5 * power and exposure(at + Vector3.UP * 0.15) > 0.5


## Places out of the wind that is about to come.
func shelters() -> Array[Chance]:
	var out: Array[Chance] = []
	for i in lees.size():
		var lee := lees[i]
		var at := Vector3(lee.at.x, lee.low + 0.1, lee.at.y) + way * 0.95
		if not map.is_floor(at, 4.0):
			continue
		var chance := Chance.make(StringName("lee%d" % i), &"go", at)
		chance.worth = 0.75 * minf(power, 1.3)
		chance.suits = func(me_at: Vector3) -> float: return 1.0 if exposure(me_at + Vector3.UP * 0.15) > 0.5 and map.room(me_at, way, 5.0) < 4.5 else 0.0
		out.append(chance)
	return out
