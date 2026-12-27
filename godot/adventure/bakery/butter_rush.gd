class_name ButterRush
## Two pastry chutes cover the approaches to the bells. Either character
## can send a roll back through the cooks with a well-timed guard.

enum Phase { SHELF, SIZZLE, ROLL }

const CRUMB := [Color("ffe99c"), Color("f69345"), Color("fff7df")]

var phase := Phase.SHELF
var x := 0.0
var direction := 1.0
var clock := 0.0
var at := Vector3.ZERO
var speed := 0.0
var batted: Fighter

var _trip: Expedition
var _map: Bakery
var _light: RushLane
var _axle: Node3D
var _roll: MeshInstance3D
var _ready := 0.0
var _hit: Array[Fighter] = []
var _crumbs := 0.0


func build(trip: Expedition, side: float) -> void:
	_trip = trip
	_map = trip.game.arena
	x = 4.42 * side
	_axle = Playset.root(_map, Vector3.ZERO, "ButterWheel")
	_roll = _map.art.prop(_axle, &"croissant", Vector3.DOWN * 0.78, 0.0, 1.13, false)
	_light = RushLane.new()
	_map.add_child(_light)
	var line := PackedVector3Array()
	for z: float in [-_map.layout.deep, -_map.layout.shoulder, -_map.layout.rise, _map.layout.rise, _map.layout.shoulder, _map.layout.deep]:
		var p := Vector3(0.0, 0.0, z)
		p.y = _map.ground(p)
		line.append(p)
	_light.lay(line, 1.25)
	_light.position.x = x
	reset()


func reset() -> void:
	phase = Phase.SHELF
	_axle.hide()
	_light.hide()
	clock = 0.0
	batted = null
	_crumbs = 0.0
	_hit.clear()


func send(signum: float) -> void:
	if phase != Phase.SHELF:
		return
	direction = signum
	_ready = 1.14 if _trip.hard else 1.68
	phase = Phase.SIZZLE
	clock = _ready
	speed = 11.8 if _trip.hard else 8.9
	_light.visible = true
	_light.rotation.y = PI if signum < 0 else 0.0
	_light.forecast(0.0)
	at = Vector3(x, 1.46, -direction * 9.4)
	_axle.position = at + Vector3.UP * 1.8
	_axle.rotation = Vector3.ZERO
	_axle.reset_physics_interpolation()
	Bus.mode_moment.emit(&"bake_incoming", at, 0.82)


func advance(dt: float) -> void:
	if phase == Phase.SHELF:
		return
	if phase == Phase.SIZZLE:
		clock -= dt
		_light.forecast(1.0 - clock / _ready)
		if clock <= 0.51:
			_axle.visible = true
			_axle.position = at + Vector3.UP * 1.8 * clampf(clock / 0.51, 0.0, 1.0)
			_axle.rotation.x += dt * direction * 7.0
		if clock <= 0.0:
			phase = Phase.ROLL
			_light.hide()
			Bus.mode_moment.emit(&"bake_roll", at, 0.93)
		return
	at.z += direction * speed * dt
	if absf(at.z) > 9.7:
		_flour(10)
		reset()
		return
	at.y = 0.77 + _map.ground(Vector3(x, 0, clampf(at.z, -9.39, 9.39)))
	_axle.position = at
	_axle.rotation.x += dt * speed * direction * 1.34
	_crumbs -= dt
	if _crumbs <= 0:
		_crumbs = 0.044
		_flour(1)
	for who in _trip.game.fighters:
		if _hit.has(who) or not _trip.active(who) or who.safe > 0.0 or who.state == Fighter.State.RECOVERING:
			continue
		var diff := at - who.center()
		if absf(diff.x) > 1.25 or absf(diff.z) > 1.02 or absf(diff.y) > 1.27:
			continue
		_hit.append(who)
		var strength := 11.2 if batted else (9.5 if _trip.hard else 8.65)
		var way := Vector3(0, 0, direction)
		var perfect := who.strikes.perfect
		if who.team == 0 and batted:
			continue
		if who.team == 0 and who.strikes.defend(null, way, strength, who.center(), true):
			_flour(9)
			if perfect:
				batted = who
				speed = 15.0
				direction *= -1
				_hit.clear()
				_hit.append(who)
				_trip.flourish(at, Look.SUN)
				_trip.notice("Return to baker!")
				_trip.highlight(who, "Return to baker", &"butter_block", 3.1)
			else:
				reset()
			return
		if who.take_hit(batted, &"prop", strength, who.center(), way + Vector3.UP * 0.26, true):
			_flour(7)
			if batted:
				_trip.highlight(batted, "A buttery double", &"butter_hit", 3.63, who)


func _flour(count: int) -> void:
	_trip.sparks.spray(Bursts.Kind.PUFF, CRUMB, count, at + Vector3.DOWN * 0.38,
			Vector3(0, 0.75, -direction).normalized(), 2.15, 1.46, 0.49, {size = 0.16, growth = 1.33, gravity = 3.8})


func approaching(who: Fighter) -> bool:
	if phase == Phase.SHELF or batted:
		return false
	var diff := who.center() - at
	return absf(diff.x) < 1.48 and diff.z * direction >= -0.35 and diff.z * direction < 7.8 and (phase == Phase.ROLL or clock < 0.46)
