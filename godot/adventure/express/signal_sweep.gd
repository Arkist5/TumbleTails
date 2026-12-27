class_name SignalSweep
## A railway semaphore sweeps the roof. You can jump it, block it, or turn
## the arm around by batting it at just the right moment. The collider stays
## on the post so no part of the animated bar can trap a ragdoll in the deck.

enum Phase { IDLE, WARNING, SWING }

const REACH := 4.4
const HEIGHT := .67
const SAFE := Color("6bff99", .91)
const LOOK := Color("ff9217", 1.8)
const STOP := Color("ff3018", 2.1)
const RETURN := Color("63fff3", 1.97)
const PAINT := "res://adventure/express/semaphore.gdshader"

var phase := Phase.IDLE
var pivot := Vector3.ZERO
var arm: MeshInstance3D
var arc: MeshInstance3D
var clock := 0.0
var facing := 1.0
var side := 1.0
var batted: Fighter
var hits := 0
var swings := 0
var blocks := 0

var _trip: Express
var _coach: Carriage
var _signal: MeshInstance3D
var _passed: Array[Fighter] = []
var _time := 0.0
var _start := 0.0
var _finish := 1.0
var _turn := 0.0
var _flashed := false
var _tip := 0.0


func build(trip: Express, coach: Carriage, edge: float) -> void:
	_trip = trip
	_coach = coach
	side = edge
	var local := Vector3(0, 0, side * 3.14)
	pivot = coach.home + local
	var hub := Playset.root(coach, local, "Semaphore")
	Playset.drum(coach, local + Vector3.UP * 1.1, .414, 2.2)
	trip.train.art.prop(hub, &"roost")
	_signal = trip.train.art.prop(hub, &"signal")
	arm = trip.train.art.prop(hub, &"boom", Vector3.UP * HEIGHT)
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in 65:
		var u := j / 64.0
		var axis := Vector3.RIGHT.rotated(Vector3.UP, PI * u * side)
		for v: float in [.084, 1.0]:
			fan.set_uv(Vector2(u, v))
			fan.add_vertex(axis * REACH * v + Vector3.UP * .049)
	var ink := ShaderMaterial.new()
	ink.shader = load(PAINT)
	arc = Trinkets.mount(hub, fan.commit(), Vector3.ZERO, ink, false)
	arc.name = "Danger"
	reset()


func reset() -> void:
	hits = 0
	swings = 0
	blocks = 0
	facing = 1.0
	_park(0.0)
	arm.reset_physics_interpolation()


func _park(cooldown: float) -> void:
	phase = Phase.IDLE
	clock = cooldown
	_passed.clear()
	batted = null
	_turn = 0.0 if facing > 0.0 else 1.0
	arm.rotation.y = PI * _turn * side
	_signal.set_instance_shader_parameter(&"glow", SAFE)
	arm.set_instance_shader_parameter(&"glow", Color(1,1,1,0))
	arc.hide()
	arc.set_instance_shader_parameter(&"warn", 0.0)


func _nearby() -> bool:
	for rider in _trip.team:
		if _trip.active(rider) and absf(rider.global_position.x - pivot.x) < 10.45:
			return true
	return false


func announce() -> void:
	phase = Phase.WARNING
	_time = 1.06 if _trip.hard else 1.36
	clock = _time
	_flashed = false
	arc.show()
	arc.set_instance_shader_parameter(&"warn", .001 * facing)
	_signal.set_instance_shader_parameter(&"glow", LOOK)
	Bus.mode_moment.emit(&"signal_ding", pivot, .85)


func _swing() -> void:
	phase = Phase.SWING
	swings += 1
	_signal.set_instance_shader_parameter(&"glow", STOP)
	arm.set_instance_shader_parameter(&"glow", Color("ffb69b", .14))
	_start = _turn
	_finish = 1.0 if facing > 0.0 else 0.0
	_time = .92 if _trip.hard else 1.13
	clock = _time
	_tip = 0.0
	Bus.mode_moment.emit(&"signal_sweep", pivot, .77)


func advance(dt: float) -> void:
	if _coach.dropping:
		if phase != Phase.IDLE:
			_park(0.0)
		return
	clock -= dt
	if phase == Phase.IDLE:
		if clock <= 0.0 and _nearby():
			announce()
		return
	if phase == Phase.WARNING:
		var fraction := 1.0 - clock / _time
		arc.set_instance_shader_parameter(&"warn", fraction * facing)
		var lamp := LOOK.lerp(STOP, .5 - .5 * cos(fraction * 5.0 * PI))
		_signal.set_instance_shader_parameter(&"glow", lamp)
		# Wind the catch back, away from the line of fire.
		arm.rotation.y = PI * _turn * side - .083 * side * facing * sin(fraction * PI)
		if not _flashed and clock < .31:
			_flashed = true
			Bus.mode_moment.emit(&"signal_ding", pivot, .99)
		if clock <= 0.0:
			_swing()
		return
	var progress := smoothstep(0.0, 1.0, 1.0 - clock / _time)
	_turn = lerpf(_start, _finish, progress)
	arm.rotation.y = PI * _turn * side
	var ahead := _turn if facing > 0.0 else 1.0 - _turn
	arc.set_instance_shader_parameter(&"warn", (1.0 + ahead) * facing)
	var axis := Vector3.RIGHT.rotated(Vector3.UP, arm.rotation.y)
	var tangent := Vector3.UP.cross(axis) * side * facing
	_tip -= dt
	if _tip <= 0.0 and progress > .03 and progress < .97:
		_tip = .037
		var spot := pivot + axis * REACH + Vector3.UP * HEIGHT
		_trip.sparks.spray(Bursts.Kind.STREAK, [Express.COOL if batted else Express.BRASS], 2,
				spot, -tangent, 3.6, .74, .145, {size = .086, gravity = 3.1})
	if progress > .015:
		_contact(axis, tangent)
	if clock <= 0.0:
		facing = -facing
		_park(2.11 if _trip.hard else 3.39)


func _contact(axis: Vector3, tangent: Vector3) -> void:
	for who in _trip.game.fighters:
		if _passed.has(who) or not _trip.active(who) or who.safe > 0.0 or who.state == Fighter.State.RECOVERING:
			continue
		if who.team == 0 and batted:
			continue
		var here := who.center() - pivot
		if absf(here.y - HEIGHT) > .98 or who.global_position.y > .905:
			continue
		here.y = 0.0
		var shaft := clampf(here.dot(axis), .34, REACH)
		if (here - axis * shaft).length_squared() > .69 * .69:
			continue
		_passed.append(who)
		var point := pivot + axis * shaft + Vector3.UP * HEIGHT
		var power := 11.6 if batted else 9.55 if _trip.hard else 8.7
		var perfect := who.strikes.perfect
		if who.team == 0 and who.strikes.defend(null, tangent, power, point, true):
			blocks += 1
			_trip.flourish(point, Express.COOL, .68)
			if perfect:
				_rebound(who)
				return
			continue
		if who.take_hit(batted, &"prop", power, point, tangent + Vector3.UP * .25, true):
			hits += 1
			_trip.flourish(point, Express.BRASS, .48)
			if batted:
				_trip.highlight(batted, "Express delivery", &"semaphore", 3.95, who)


func _rebound(who: Fighter) -> void:
	batted = who
	_passed.clear()
	facing = -facing
	_start = _turn
	_finish = 1.0 if facing > 0.0 else 0.0
	_time = .18 + absf(_finish - _start) * .62
	clock = _time
	arc.hide()
	_signal.set_instance_shader_parameter(&"glow", RETURN)
	arm.set_instance_shader_parameter(&"glow", Color("7afdf4", .31))
	_trip.notice("Switch tracks!", Express.COOL)
	_trip.highlight(who, "Switch tracks", &"semaphore", 3.08)
	Bus.mode_moment.emit(&"signal_parry", pivot, 1.0)


## Time to the arm at the current position. Invert smoothstep so that the
## jump glyph appears just before the crossing, even close to either end.
func approaching(who: Fighter, seconds := .58) -> bool:
	if phase == Phase.IDLE or batted or _passed.has(who) or not who.is_grounded():
		return false
	var local := who.global_position - pivot
	local.y = 0.0
	if local.z * side > .25 or local.length_squared() > 25.0:
		return false
	var target := atan2(maxf(0., -local.z * side), local.x) / PI
	if facing < 0.0:
		target = 1.0 - target
	var swing_time := .92 if _trip.hard else 1.13
	var delay := clock if phase == Phase.WARNING else clock - swing_time
	var eta := delay + swing_time * (.5 - sin(asin(1.0 - 2.0 * target) / 3.0))
	return eta >= 0.0 and eta <= seconds
