class_name ClawMachine
extends Node3D
## The claw. A light on the floor says where it will drop, it closes on whoever is still in the light,
## and carries them to the nearest hole. Jump to wriggle free, or have somebody hit it. By itself it
## picks its own prizes. Once there are animals on the clouds they take turns to steer.

signal caught(who: Fighter)
signal let_go(who: Fighter, helper: Fighter, escaped: bool)
signal missed
signal turn_began(rider: CloudRider)

enum Move { REST, HUNT, LOCK, DROP, CLOSE, LIFT, CARRY, OPEN, RISE }

const REACH := 1.42
const HANGS := 2.42
const TOP := 8.3
## The light stands still this long, and then the claw falls.
const LOCK := 0.72
const DROP := 0.5
const CLOSE := 0.42
const LIFT := 0.85
const OPEN := 0.34
const RISE := 0.8
const FIRST := 5.0
## Rest between grabs, early and late in a round.
const PAUSE := Vector2(4.4, 2.0)
const RIDER_PAUSE := Vector2(1.7, 1.1)
const HUNTS := Vector2(2.2, 1.5)
const TURN := 7.0
const CARRY_SPEED := Vector2(4.1, 5.0)
## What one jump is worth, early and late.
const TUG := Vector2(0.088, 0.068)
const HOLD := 0.10
## Computer players notice the falling claw this long before it lands, and not a moment sooner.
const NOTICE := 0.36
## Feet of somebody in the claw hang this far above the floors on the way.
const CLEAR := 1.3
const HELP := 1.9
## How fast to leave, for each metre there is to go.
const AWAY := 1.35

var arena: ClawCabinet
var move := Move.REST
## Where the light is, on the floor.
var aim := Vector3.ZERO
var prize: Fighter
var loot: ClawProp
var driver: CloudRider
var progress := 0.0
## 0 shut .. 1 wide open.
var opening := 0.5
## Where the hub hangs.
var hub := Vector3(0, TOP, 0)
var turn := 0.0
var grabs := 0
var escapes := 0
var rescues := 0
var _time := 0.0
var _span := 1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _open_from := 0.5
var _mark: Fighter
var _last_mark: Fighter
var _held := 0.0
## Picked once, before it lifts: the height to fly at depends on the way there.
var _hole := Vector3.ZERO
var _shake := 0.0
var _touch := Vector3.ZERO
var _knocks := 0
var _on := false
var _drove := {}
var _turns := 0
var _latch := StrikeTarget.new()
var _swing := Vector2.ZERO
var _swing_speed := Vector2.ZERO
var _hub_was := Vector3.ZERO


func setup(of_arena: ClawCabinet) -> void:
	arena = of_arena
	_latch.name = "Latch"
	_latch.hostiles = true
	_latch.size_disc(0.95, 2.5)
	add_child(_latch)
	_latch.collision_layer = 0
	_latch.pressed.connect(_struck)
	arena.look.dress_claw(self)


func reset() -> void:
	_release_quietly()
	_on = true
	driver = null
	_mark = null
	_last_mark = null
	_drove.clear()
	_turns = 0
	grabs = 0
	escapes = 0
	rescues = 0
	opening = 0.5
	hub = Vector3(0, TOP, -1.0)
	_hub_was = hub
	_swing = Vector2.ZERO
	_swing_speed = Vector2.ZERO
	aim = Vector3.ZERO
	_change(Move.REST, FIRST)


func retire() -> void:
	_release_quietly()
	_give_back()
	_on = false
	_change(Move.RISE, RISE)


func is_lit() -> bool:
	return move in [Move.HUNT, Move.LOCK, Move.DROP]


## 0 as the light comes on, 1 when the claw lands.
func heat() -> float:
	match move:
		Move.HUNT:
			return 0.0
		Move.LOCK:
			return _time / (LOCK + DROP)
		Move.DROP:
			return (LOCK + _time) / (LOCK + DROP)
	return 0.0


func threatens(at: Vector3, ahead: float) -> bool:
	if move != Move.LOCK and move != Move.DROP:
		return false
	var left := LOCK + DROP - _time if move == Move.LOCK else DROP - _time
	return left < minf(NOTICE, ahead) and Vector2(at.x - aim.x, at.z - aim.z).length() < REACH + 0.25


## For friends of whoever is up there.
func rescue() -> Chance:
	if prize == null or move == Move.OPEN:
		return null
	var floor_at := arena.map.claw_spot(hub + Vector3(0, 0, 0.0))
	var chance := Chance.make(&"claw_rescue", &"rescue", floor_at, floor_at)
	chance.worth = 1.6
	var who := prize
	chance.only = func(other: Fighter) -> bool: return is_instance_valid(who) and who.is_ally(other)
	return chance


func _change(next: Move, seconds: float) -> void:
	move = next
	_time = 0.0
	_span = maxf(seconds, 0.001)
	_from = hub
	_open_from = opening


func advance(dt: float) -> void:
	_time += dt
	var t := clampf(_time / _span, 0.0, 1.0)
	var ease_by := smoothstep(0.0, 1.0, t)
	var done := _time >= _span
	if _on and not arena.running and move != Move.REST:
		done = done and move != Move.HUNT
	match move:
		Move.REST:
			hub.y = move_toward(hub.y, TOP, dt * 3.0)
			opening = move_toward(opening, 0.45 + 0.06 * sin(turn * 3.0), dt)
			if _on and arena.running and done:
				_begin()
		Move.HUNT:
			opening = lerpf(_open_from, 1.0, smoothstep(0.0, 0.4, _time))
			_hunt(dt)
		Move.LOCK:
			_over(aim, dt, 14.0)
			hub.y = TOP + 0.22 * sin(PI * t)
			if done:
				_change(Move.DROP, DROP)
		Move.DROP:
			hub = Vector3(aim.x, lerpf(_from.y, aim.y + HANGS, t * t), aim.z)
			if done:
				Bus.arena_moment.emit(&"claw_lock", aim, 0.6)
				_change(Move.CLOSE, CLOSE)
		Move.CLOSE:
			opening = 1.0 - smoothstep(0.0, 0.5, t)
			if _time >= 0.07 and _time - dt < 0.07:
				_snap()
			if done:
				if prize or loot:
					_change(Move.LIFT, LIFT)
					_hole = arena.map.hole_for(aim)
					_to = Vector3(hub.x, _ride_height(aim, _hole) + HANGS, hub.z)
				else:
					_give_back()
					_change(Move.RISE, RISE)
		Move.LIFT:
			hub = _from.lerp(_to, ease_by)
			if done:
				var pace := lerpf(CARRY_SPEED.x, CARRY_SPEED.y, arena.eagerness())
				_change(Move.CARRY, maxf(0.8, Vector2(_hole.x - hub.x, _hole.z - hub.z).length() / pace))
				_to = Vector3(_hole.x, hub.y, _hole.z)
		Move.CARRY:
			# Slow away, then steady: the whole way there is time to be saved.
			hub = _from.lerp(_to, lerpf(t, ease_by, 0.6))
			if done:
				_drop()
		Move.OPEN:
			opening = lerpf(_open_from, 1.0, smoothstep(0.0, 0.6, t))
			if done:
				_give_back()
				_change(Move.RISE, RISE)
		Move.RISE:
			opening = lerpf(_open_from, 0.45, ease_by)
			hub.y = lerpf(_from.y, TOP, ease_by)
			if done:
				var pause := RIDER_PAUSE if _next_driver() else PAUSE
				_change(Move.REST, lerpf(pause.x, pause.y, arena.eagerness()))
	_sway(dt)
	if prize:
		_carry(dt)
	elif loot:
		_carry_loot(dt)
	arena.look.show_claw(self, dt)


# ---- Whose turn -------------------------------------------------------------------------

func _begin() -> void:
	driver = _next_driver()
	if driver:
		_turns += 1
		_drove[driver] = _turns
		driver.take_claw()
		aim = arena.map.claw_spot(driver.aim)
		turn_began.emit(driver)
		_change(Move.HUNT, TURN)
	else:
		_mark = _pick()
		if _mark == null:
			_change(Move.REST, 0.5)
			return
		aim = arena.map.claw_spot(_mark.driver.global_position)
		_change(Move.HUNT, lerpf(HUNTS.x, HUNTS.y, arena.eagerness()))
	Bus.arena_moment.emit(&"claw_light", aim, 0.35)


## Whoever has waited longest. People come before computer players.
func _next_driver() -> CloudRider:
	if arena.club == null or not is_instance_valid(arena.club):
		return null
	var best: CloudRider
	var least := INF
	for rider: CloudRider in arena.club.riders.values():
		if not rider.is_up() or rider.age < 0.6 or arena.club.foes(rider.me).is_empty():
			continue
		var cost := float(_drove.get(rider, -9)) + (2.5 if rider.me.is_bot else 0.0)
		if cost < least:
			least = cost
			best = rider
	return best


func _give_back() -> void:
	if driver and is_instance_valid(driver):
		driver.give_claw()
	driver = null


func _pick() -> Fighter:
	var best: Fighter
	var most := -INF
	for who in Fighter.all:
		if who.state == Fighter.State.OUT or who.safe > 0.0:
			continue
		var score := randf() * 4.0 - (3.0 if who == _last_mark else 0.0)
		if arena.map.surface_under(who.driver.global_position + Vector3.UP * 0.2) < 0:
			score -= 6.0
		if score > most:
			most = score
			best = who
	_last_mark = best
	return best


func _hunt(dt: float) -> void:
	if driver:
		if not is_instance_valid(driver) or not driver.is_up():
			_give_back()
			_change(Move.RISE, RISE)
			return
		aim = arena.map.claw_spot(driver.aim)
		_over(aim, dt, 9.0)
		if driver.pulled and _time > 0.3 or _time > _span:
			_lock()
		return
	if is_instance_valid(_mark) and _mark.state != Fighter.State.OUT:
		var want := _mark.driver.global_position + _mark.velocity().slide(Vector3.UP).limit_length(5.0) * 0.3
		var spot := arena.map.claw_spot(want)
		aim = aim.lerp(spot, 1.0 - exp(-lerpf(3.4, 5.4, arena.eagerness()) * dt))
		aim.y = spot.y
	_over(aim, dt, 7.0)
	if _time > _span:
		_lock()


func _lock() -> void:
	aim = arena.map.claw_spot(aim)
	Bus.arena_moment.emit(&"claw_ready", aim, 0.5)
	_change(Move.LOCK, LOCK)


func _over(at: Vector3, dt: float, speed: float) -> void:
	var gap := Vector2(at.x - hub.x, at.z - hub.z)
	var step := gap.limit_length(minf(gap.length(), maxf(speed, gap.length() * 5.0) * dt))
	hub.x += step.x
	hub.z += step.y
	hub.y = move_toward(hub.y, TOP, dt * 4.0)


# ---- Catching ---------------------------------------------------------------------------

func _in_reach(at: Vector3) -> float:
	return INF if absf(at.y - aim.y) > 0.9 else Vector2(at.x - aim.x, at.z - aim.z).length()


func _snap() -> void:
	var near := REACH
	var found: Fighter
	for who in Fighter.all:
		if who.state in [Fighter.State.OUT, Fighter.State.SNARED, Fighter.State.HANGING] or who.safe > 0.0 or who.hand.trap:
			continue
		var limp := who.is_limp()
		var gap := _in_reach(who.center() + Vector3.DOWN * 0.3 if limp else who.driver.global_position)
		if gap < near:
			near = gap
			found = who
	if found:
		_catch(found)
		return
	for prop in arena.props:
		if prop.is_gone():
			continue
		var gap := _in_reach(prop.global_position)
		if gap < near:
			near = gap
			loot = prop
	if loot:
		loot.freeze = true
		loot.collision_layer = 0
		_touch = loot.global_position
		_held = 0.0
		Bus.arena_moment.emit(&"claw_loot", aim, 0.5)
	else:
		missed.emit()
		Bus.arena_moment.emit(&"claw_miss", aim, 0.4)


func _catch(who: Fighter) -> void:
	if who.is_limp():
		who.hurt.reset()
		who.regain(0.3, Vector3.ZERO)
	if who.grip.holder:
		who.grip.holder.grip.let_go()
	grabs += 1
	prize = who
	progress = 0.0
	_held = 0.0
	_knocks = 0
	_touch = who.driver.global_position
	who.snare()
	_latch.collision_layer = Layers.TARGET
	caught.emit(who)
	Bus.arena_moment.emit(&"claw_catch", aim, 0.8)
	if driver and not driver.me.is_ally(who):
		driver.scored(who)


## High enough for their feet to clear every tray on the way.
func _ride_height(from: Vector3, to: Vector3) -> float:
	var top := from.y
	for i in 9:
		var at := from.lerp(to, i / 8.0)
		var s := arena.map.surface_under(Vector3(at.x, 9.0, at.z))
		if s >= 0:
			top = maxf(top, arena.map.surfaces[s].height(Vector2(at.x, at.z)))
	return top + CLEAR


func _carry(dt: float) -> void:
	if prize.state != Fighter.State.SNARED:
		_free(null, true)
		return
	_held += dt
	_shake = maxf(0.0, _shake - dt * 4.0)
	prize.safe = 0.2
	if arena.running or not _on:
		if prize.is_tapped(Fighter.JUMP):
			progress += lerpf(TUG.x, TUG.y, arena.eagerness())
			_shake = 1.0
		if prize.is_held(Fighter.JUMP):
			progress += HOLD * dt
	var feet := hub + _tilt() * (Vector3.DOWN * HANGS)
	feet.x += 0.07 * sin(_held * 34.0) * _shake
	var was := prize.driver.global_position
	var now := _touch.lerp(feet, smoothstep(0.0, 0.26, _held))
	prize.driver.flow = (now - was) / maxf(dt, 0.0001)
	prize.driver.global_position = now
	prize.facing = lerp_angle(prize.facing, turn + PI / 3.0, 1.0 - exp(-9.0 * dt))
	_latch.position = hub + _tilt() * (Vector3.DOWN * 1.7)
	if progress >= 1.0:
		_free(null, true)
		return
	for who in Fighter.all:
		if who != prize and who.is_ally(prize) and who.is_tapped(Fighter.GRAB):
			if _can_reach(who):
				_free(who, true)
				return


func _can_reach(who: Fighter) -> bool:
	var gap := prize.driver.global_position - who.driver.global_position
	return gap.y < 1.15 and Vector2(gap.x, gap.z).length() < HELP


## What a friend underneath should press: up first, then grab.
func help_from(who: Fighter) -> StringName:
	if prize == null or who == prize or not who.is_ally(prize) or not who.in_control():
		return &""
	if _can_reach(who):
		return &"grab"
	var gap := prize.driver.global_position - who.driver.global_position
	return &"jump" if gap.y < 3.2 and Vector2(gap.x, gap.z).length() < HELP and who.is_grounded() else &""


## A friend needs one good hit, a rival two.
func _struck(who: Fighter, _move: StringName, _power: float, _point: Vector3, _way: Vector3) -> void:
	if prize == null or who == prize:
		return
	_shake = 1.0
	_knocks += 2 if who.is_ally(prize) else 1
	if _knocks >= 2:
		_free(who, true)


func _drop() -> void:
	if loot:
		loot.freeze = false
		loot.collision_layer = Layers.PROP
		loot.linear_velocity = Vector3.DOWN
		loot = null
		Bus.arena_moment.emit(&"claw_drop", hub, 0.4)
		_change(Move.OPEN, OPEN)
		return
	_free(null, false)


func _free(helper: Fighter, escaped: bool) -> void:
	var who := prize
	prize = null
	_latch.collision_layer = 0
	if who.state == Fighter.State.SNARED:
		if escaped:
			var flow := who.driver.flow.limit_length(2.4)
			flow.y = 2.2
			# Loose right over the hole still counts as loose: hop to the nearest edge.
			var home := arena.map.way_home(who.driver.global_position)
			if home == Vector3.ZERO:
				flow += who.stick() * 2.8
			else:
				flow = home * AWAY + Vector3.UP * 4.2
			who.regain(0.22, flow)
			who.safe = 0.5
		else:
			if driver and not driver.me.is_ally(who) and driver.me != who:
				who.note_hit(driver.me)
				Bus.dared.emit(driver.me, &"claw_winner")
			who.hurt.tumble(0.7)
			who.body.fling(Vector3.DOWN * 3.0, Vector3(1.6, 0.8, 0.0))
			who.safe = 0.1
	if escaped:
		escapes += 1
		if helper:
			rescues += 1
			if helper.is_ally(who):
				Bus.dared.emit(helper, &"claw_friend")
		elif arena.running:
			Bus.dared.emit(who, &"claw_loose")
	_shake = 0.0
	let_go.emit(who, helper, escaped)
	Bus.arena_moment.emit(&"claw_save" if helper else &"claw_free" if escaped else &"claw_drop", hub + Vector3.DOWN * HANGS, 0.8)
	_change(Move.OPEN, OPEN)


func _carry_loot(dt: float) -> void:
	_held += dt
	var at := _touch.lerp(hub + _tilt() * (Vector3.DOWN * 1.75), smoothstep(0.0, 0.26, _held))
	loot.global_position = at


func _release_quietly() -> void:
	_latch.collision_layer = 0
	if prize and is_instance_valid(prize) and prize.state == Fighter.State.SNARED:
		prize.regain(0.2, Vector3.ZERO)
		prize.safe = 0.6
	prize = null
	if loot:
		loot.freeze = false
		loot.collision_layer = Layers.PROP
	loot = null
	_shake = 0.0
	progress = 0.0


# ---- Hanging about ----------------------------------------------------------------------

## The hub lags behind its trolley like anything on a cable.
func _sway(dt: float) -> void:
	turn = wrapf(turn + dt * (0.5 if prize else 0.35), -PI, PI)
	var speed := (hub - _hub_was) / maxf(dt, 0.0001)
	_hub_was = hub
	var pull := Vector2(speed.x, speed.z).limit_length(9.0) * -0.018
	_swing_speed += ((pull - _swing) * 34.0 - _swing_speed * 4.4) * dt
	_swing += _swing_speed * dt
	_swing = _swing.limit_length(0.32)


func _tilt() -> Basis:
	return Basis(Vector3.BACK, -_swing.x) * Basis(Vector3.RIGHT, _swing.y)


func pose() -> Transform3D:
	return Transform3D(_tilt() * Basis(Vector3.UP, turn + 0.05 * _shake * sin(_held * 24.0)), hub)
