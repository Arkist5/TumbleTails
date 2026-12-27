class_name TideMap
extends RuinsMap
## Where you can stand, what the tide is doing and which way the water pulls. A pure function of the clock.

enum Phase { LOW, WARNING, RISING, HIGH, FALLING }

## Water this deep still lets you keep your feet.
const WADE := 0.62
## Outside these lines the lagoon runs past the temple in deep channels.
const WEST := -9.4
const EAST := 7.4

var brink: float
var low: float
var rafts: Array[Node3D] = []
## The answers for this moment. Everybody in the water asks, many times a tick.
var _read_at := -INF
var _level := 0.0
var _index := 0
var _phase := Phase.LOW


func _init() -> void:
	super("res://levels/water/layout.json")
	brink = data.brink
	low = data.low


func _prepare() -> void:
	for ramp: Dictionary in data.ramps:
		var slope: float = (ramp.y1 - ramp.y0) / (ramp.high - ramp.low)
		_add(ramp.id, ramp.id, points(ramp.poly), ramp.y0 - slope * ramp.low, ramp.fall, slope)
	super()


func tide_at(time: float) -> float:
	for tide: Dictionary in data.tides:
		if time < tide.rise:
			return low
		if time < tide.full:
			return lerpf(low, tide.level, smoothstep(0.0, 1.0, inverse_lerp(tide.rise, tide.full, time)))
		if time < tide.turn:
			# The last tide never turns: in the end it takes the temple too.
			var flood: Dictionary = data.flood
			return maxf(tide.level, lerpf(tide.level, flood.level, clampf(inverse_lerp(flood.from, flood.to, time), 0.0, 1.0)))
		if time < tide.gone:
			return lerpf(tide.level, low, smoothstep(0.0, 1.0, inverse_lerp(tide.turn, tide.gone, time)))
	return low


func level() -> float:
	_read()
	return _level


func tide_index() -> int:
	_read()
	return _index


func phase() -> Phase:
	_read()
	return _phase


func _read() -> void:
	if clock == _read_at:
		return
	_read_at = clock
	_level = tide_at(clock)
	_index = _find_index()
	_phase = _find_phase()


func _find_index() -> int:
	for i in data.tides.size():
		if clock < data.tides[i].gone:
			return i
	return data.tides.size() - 1


func _find_phase() -> Phase:
	var tide: Dictionary = data.tides[_index]
	if clock < tide.warn:
		return Phase.LOW
	if clock < tide.rise:
		return Phase.WARNING
	if clock < tide.full:
		return Phase.RISING
	return Phase.HIGH if clock < tide.turn else Phase.FALLING


## How high this tide or the next one comes.
func high_mark() -> float:
	return data.tides[tide_index()].level


## Metres per second of water at a spot. Everything ends up at the brink.
func current(at: Vector3) -> Vector3:
	if at.z > brink:
		return Vector3(0, 0, 4.0)
	var speed := 1.4 + 0.55 * tide_index()
	# In the end nobody can swim against it.
	var flood: float = data.flood.pull * clampf(inverse_lerp(data.flood.from, data.flood.to, clock), 0.0, 1.0)
	speed += flood
	match phase():
		Phase.RISING:
			speed *= 0.55
		Phase.FALLING:
			speed *= 1.4
	if at.z < -8.6 and at.x > -11.0 and at.x < 11.4:
		return Vector3(2.4 * (1.0 if at.x > 0.0 else -1.0), 0, 0.5 + flood)
	if at.x < WEST or at.x > EAST:
		return Vector3(0, 0, 2.7 + flood)
	return Vector3(0, 0, speed + 1.5 * smoothstep(3.0, brink, at.z))


func is_dry(at: Vector3, ahead := 0.0) -> bool:
	var i := surface_under(at)
	if i < 0:
		return false
	var height := surfaces[i].height(Vector2(at.x, at.z))
	return maxf(tide_at(clock + ahead), level()) - height < WADE


func on_raft(at: Vector3) -> bool:
	for raft in rafts:
		var away := at - raft.global_position
		if absf(away.y - 0.15) < 0.5 and Vector2(away.x, away.z).length() < 1.05:
			return true
	return false


func is_floor(at: Vector3, ahead := 0.0) -> bool:
	return super(at, ahead) and (is_dry(at, ahead + 0.7) or on_raft(at))


## Floors the coming tide will leave dry.
func heights() -> Array[Chance]:
	var out: Array[Chance] = []
	var mark := high_mark()
	for s in surfaces:
		if s.is_block or s.fall - clock < 6.0 or s.height(s.middle) < mark - WADE + 0.05 or s.b != 0.0:
			continue
		var chance := Chance.make(StringName("high_" + s.id), &"go", _lift(s.middle, surfaces.find(s)))
		chance.worth = 0.95
		chance.suits = func(from: Vector3) -> float: return 1.0 if from.y < mark - WADE else 0.0
		out.append(chance)
	return out
