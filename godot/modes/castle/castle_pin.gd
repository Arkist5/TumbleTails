class_name CastlePin
extends CastleLauncher
## The battering ram opposite each entrance. A guarded hit sends it
## back. Once the shortcut is open, the next charge goes up the ramp.

const SPEED := 11.6
const RETURN := 1.08
const THROUGH := 21.8
const FOOTPRINT := Vector2(0.52, 1.07)

var wall: CastleWalls
var moving := false
var distance := 0.0
var direction := Vector3.RIGHT
var arrows := WarningLane.new()
var _hit: Array[Fighter] = []
var _speed := 0.0
var _end := 0.0
var _turn := 0.0
var _back := 0.0
var _arriving := false
var _grow := 1.0


func setup(gate: CastleWalls) -> void:
	wall = gate
	windup = 0.70
	refill = 8.0
	position = CastleMap.at(wall.side, CastleMap.PIN)
	direction = Vector3.RIGHT * CastleMap.way(wall.side)
	rotation.y = atan2(direction.x, direction.z)
	var box := BoxShape3D.new()
	box.size = Vector3(2.0 * FOOTPRINT.y, 1.1, 2.0 * FOOTPRINT.x)
	mount(&"pin", 1 - wall.side, box, 0.56)
	add_child(arrows)


func reset() -> void:
	super()
	_hit.clear()
	distance = 0.0
	moving = false
	_back = 0.0
	_arriving = false
	_grow = 1.0
	arrows.hide()
	collision_layer = Layers.WORLD
	look.transform = Transform3D.IDENTITY


func _lock_on() -> void:
	_end = (THROUGH if wall.is_open() else CastleMap.BREACH[0] - SiegeLook.ROLLER) - absf(position.x)


func _fire() -> void:
	_hit.clear()
	moving = true
	_speed = 4.3
	collision_layer = 0


func _floor(at: Vector3) -> float:
	return CastleMap.floor_at(at.x, at.z)


func front() -> Vector3:
	var at := global_position + direction * distance
	at.y = _floor(at) + SiegeLook.AXLE
	return at


func threatened(who: Fighter) -> bool:
	if who.team == team or not (moving or running):
		return false
	var gap := who.center() - global_position
	return absf(gap.z) < 1.56 and gap.dot(direction) > distance - 0.15 and gap.dot(direction) < _end + 0.8


func _step(delta: float) -> void:
	if moving:
		_speed = minf(SPEED, _speed + delta * 22.0)
		distance = minf(_end, distance + _speed * delta)
		_sweep()
		if moving and distance >= _end:
			if not wall.is_open():
				wall.hit(0, CastleWalls.CAKE, front() + direction * SiegeLook.ROLLER, &"ram", by)
			_turn_back()
	elif _back > 0.0:
		_back = maxf(0.0, _back - delta)
		distance = _turn * smoothstep(0.0, RETURN, _back)
		if _back <= 0.0:
			_arriving = true
	elif _arriving:
		# Let someone who ran onto the vacated coaster step off first.
		if _occupied():
			full = minf(full, 0.94)
			return
		collision_layer = Layers.WORLD
		_arriving = false
		_grow = 0.0
	if _grow < 1.0:
		_grow = minf(1.0, _grow + delta * 4.5)
		look.scale = Vector3.ONE * lerpf(0.22, 1.0, Look.ease_back(_grow))
	if (running or moving) and _end - distance > 1.5:
		arrows.trace(global_position + direction * (distance + 0.98), global_position + direction * _end, Look.SUN if running else Look.CORAL, charge + distance * 0.12, _floor)
	else:
		arrows.hide()
	if moving or _back > 0.0 or _arriving:
		var at := front()
		var before := _floor(at - direction * 0.34)
		var after := _floor(at + direction * 0.34)
		var pitch := atan2(after - before, 0.68)
		var scale_ := lerpf(0.22, 1.0, smoothstep(0.0, RETURN, _back)) if not moving else 1.0
		var up := at.y - SiegeLook.AXLE + 0.24 * kick
		look.transform = Transform3D(Basis(Vector3.RIGHT, -pitch).scaled(Vector3.ONE * scale_), Vector3(0, up, distance))
	look.pose(full, charge, distance, kick)


func _occupied() -> bool:
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT:
			continue
		var feet := fighter.driver.global_position if fighter.in_control() else fighter.global_position
		var gap := feet - global_position
		var nearest := (Vector2(absf(gap.x), absf(gap.z)) - FOOTPRINT).max(Vector2.ZERO)
		if gap.y < 1.12 and gap.y > -1.5 and nearest.length_squared() < (FighterDriver.RADIUS + 0.01) ** 2:
			return true
	return false


func _sweep() -> void:
	var at := front()
	for fighter in Fighter.all:
		if fighter.team == team or fighter.state == Fighter.State.OUT or fighter in _hit or fighter.safe > 0.0:
			continue
		var gap := fighter.center() - at
		if absf(gap.z) > 1.46 or absf(gap.y) > 1.0 or absf(gap.x) > 0.84:
			continue
		_hit.append(fighter)
		var braced := fighter.is_guarding() and fighter.forward().dot(direction) < -0.46
		var push := direction + Vector3.UP * 0.48 + Vector3.BACK * signf(gap.z) * 0.26
		if fighter.take_hit(by, &"ram", 9.6, at + direction * 0.54, push, true):
			fighter.hand.flatten(0.38)
			landed.emit(kind, by, fighter)
		elif braced:
			ToyFx.glint(at, Look.SUN)
			_turn_back()
			break


func _turn_back() -> void:
	moving = false
	kick = 1.0
	_turn = distance
	_back = RETURN
	ToyFx.poof(front())
	Bus.mode_moment.emit(&"pin_thump", front(), 1.0)
