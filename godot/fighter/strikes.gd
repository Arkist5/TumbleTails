class_name Strikes
extends RefCounted
## Attacks, the haymaker wind-up, the second punch and the block. Timing is Tuning.ATTACKS.

## A hit that only just misses is forgiven by this much, metres.
const FORGIVE := 0.14
const FORGIVE_BOT := 0.08
const CONE := 0.87
## How far apart two animals stand when each move lands squarely.
const REACH := {punch = 0.95, dash = 1.0, kick = 0.85, dropkick = 0.95, haymaker = 1.0, headbutt = 0.78}
const COMBO_STEP := 4.4

var move: StringName = &""
var time := 0.0
## 1 leads with the animal's left, -1 with its right.
var side := -1
var combo := false
var windup := 0.0
var guarding := false
var perfect := false

var _f: Fighter
var _tune: Dictionary = {}
var _energy := 100.0
var _bonus := 0.0
var _aim := NAN
var _mark: Fighter
var _hit: Array[Node3D] = []
var _opened: Array[Fighter] = []
var _landed: Array[Fighter] = []
var _queued := false
var _next: StringName = &""
var _punch_held := 0.0
var _guard_time := 0.0
var _guard_lock := 0.0
var _was_guarding := false
var _tips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ball := SphereShape3D.new()


func _init(fighter: Fighter) -> void:
	_f = fighter


func run_clocks(dt: float) -> void:
	if _guard_lock > 0.0:
		_guard_lock = maxf(0.0, _guard_lock - dt)
	if _f.state != Fighter.State.ACTIVE:
		cancel()


func cancel() -> void:
	move = &""
	windup = 0.0
	combo = false
	guarding = false
	perfect = false
	_was_guarding = false
	_queued = false
	_next = &""
	_mark = null
	_punch_held = 0.0


## The part that does the hitting.
func weapon() -> int:
	var right := 0 if side > 0 else 1
	match move:
		&"headbutt":
			return Ragdoll.HEAD
		&"kick", &"dropkick":
			return Ragdoll.FOOT_L + right
	return Ragdoll.PAW_L + right


## From the first twitch until the blow has done what it can. After that only the arm comes back.
func is_quick() -> bool:
	return move != &"" and time <= _tune.end


func is_spent() -> bool:
	return (move == &"dash" or move == &"dropkick") and time > _tune.end


func steering() -> float:
	if is_spent():
		return 4.6 if _f.driver.grounded else 2.2
	return 0.9 if move == &"dropkick" else Tuning.RATE_ATTACK


func tick(dt: float, stick: Vector3, running: bool) -> void:
	if _f.held == 0 and move == &"" and _next == &"" and windup <= 0.0 and not guarding and _f.grip.is_idle():
		_was_guarding = false
		_punch_held = 0.0
		return
	_brace(dt)
	_second_paw()
	_remember_next()
	_wind_up(dt, stick)
	if not guarding and _f.flinch <= 0.0 and move == &"" and _f.roll <= 0.0 and windup <= 0.0:
		var had := _f.grip.is_busy()
		_f.grip.tick(dt)
		if _f.state != Fighter.State.ACTIVE:
			return
		# The press that threw something is not also a punch.
		if not had and not _f.grip.is_busy():
			_choose(stick, running)
	if move != &"":
		_carry_on(dt, stick)


func _choose(stick: Vector3, running: bool) -> void:
	if _f.is_tapped(Fighter.HEADBUTT) and running and _f.driver.grounded and _f.stamina >= 15.0:
		_f.start_roll(8.9, 2.3, 15.0)
		return
	var tap := _next
	_next = &""
	if _f.is_tapped(Fighter.PUNCH):
		tap = &"punch"
	elif _f.is_tapped(Fighter.KICK):
		tap = &"kick"
	elif _f.is_tapped(Fighter.HEADBUTT):
		tap = &"headbutt"
	if tap == &"" or _f.stamina < 5.0:
		return
	if tap == &"punch" and running:
		tap = &"dash"
	elif tap == &"kick" and (running or not _f.driver.grounded):
		tap = &"dropkick"
	begin(tap, stick)


func begin(which: StringName, stick: Vector3) -> void:
	move = which
	_tune = Tuning.ATTACKS[which]
	time = 0.0
	side = -side
	combo = false
	_bonus = 0.0
	_queued = false
	_energy = _f.stamina
	_hit.clear()
	_landed.clear()
	_opened.clear()
	_aim = atan2(stick.x, stick.z) if stick.length() > 0.22 else NAN
	_f.spend(_tune.cost)
	_pick_mark(4.6 if which == &"dash" or which == &"dropkick" else 3.1)
	if which == &"dropkick" and _f.driver.grounded:
		_f.driver.leave_ground()
		_f.driver.flow.y = 4.45
	_f.motion.play(which, side)
	Bus.swung.emit(_f, which)


## The rival nearest the way we are pointing. People are also turned toward them.
func _pick_mark(range_: float) -> void:
	_mark = null
	var least := INF
	for b in Fighter.all:
		if b == _f or b.state == Fighter.State.OUT or _f.is_ally(b):
			continue
		var gap := b.global_position - _f.global_position
		if absf(gap.y) > 1.6:
			continue
		var distance := Vector2(gap.x, gap.z).length()
		var angle := _off(b)
		if distance > range_ or distance < 0.2 or angle > CONE:
			continue
		var score := distance + angle * 2.4
		if score < least:
			least = score
			_mark = b
	_track_mark()


func _off(b: Fighter) -> float:
	var gap := b.center() - _f.center()
	return absf(angle_difference(_f.facing if is_nan(_aim) else _aim, atan2(gap.x, gap.z)))


func _track_mark() -> void:
	if _f.is_bot or _mark == null or not is_instance_valid(_mark) or _off(_mark) > CONE:
		return
	var gap := _mark.center() - _f.center()
	_aim = atan2(gap.x, gap.z)


func _carry_on(dt: float, stick: Vector3) -> void:
	if time < _tune.load and stick.length() > 0.22 and not combo:
		_aim = atan2(stick.x, stick.z)
		_track_mark()
	if time >= _tune.start or combo:
		return
	if not is_nan(_aim):
		var rate: float = angle_difference(_f.facing, _aim) / maxf(dt, _tune.load - time)
		_f.facing = wrapf(_f.facing + clampf(rate, -38.0, 38.0) * dt, -PI, PI)
	if time < _tune.load and time + dt >= _tune.load:
		var way := _f.forward() if is_nan(_aim) else Vector3(sin(_aim), 0, cos(_aim))
		_f.driver.flow += way * (_tune.step + _step_in(way))


## A little extra on the step so the paw arrives on the rival, not just short of them.
func _step_in(way: Vector3) -> float:
	if _mark == null or not is_instance_valid(_mark):
		return 0.0
	var gap := _mark.center() - _f.center()
	gap.y = 0.0
	var room: float = gap.dot(way) - REACH[move]
	var seconds: float = (_tune.extend + _tune.end) * 0.5 - _tune.load
	var closing: float = (_f.driver.flow - _mark.velocity()).dot(way) + _tune.step
	return clampf(room / seconds - closing, 0.0, 3.4)


# --- second punch, haymaker, queue ---

func _second_paw() -> void:
	if move != &"punch" or combo or _f.flinch > 0.0 or _f.stamina < 13.0:
		return
	if _f.is_tapped(Fighter.PUNCH):
		_queued = true
	if not _queued or time < 0.23:
		return
	var opened := _landed.duplicate()
	side = -side
	time = 0.0
	combo = true
	_queued = false
	_opened = opened
	_energy = _f.stamina
	_hit.clear()
	_landed = []
	_f.spend(13.0)
	_track_mark()
	if not is_nan(_aim) and _mark:
		_f.facing = _aim
	_f.driver.flow += _f.forward() * COMBO_STEP
	_f.motion.play(&"punch", side)
	Bus.swung.emit(_f, &"punch")


func _remember_next() -> void:
	if move != &"" and not _queued and _f.flinch <= 0.0 and _tune.recover - time <= 0.11:
		if _f.is_tapped(Fighter.KICK):
			_next = &"kick"
		elif _f.is_tapped(Fighter.PUNCH):
			_next = &"punch"
	if _f.is_held(Fighter.GUARD | Fighter.GRAB) or _f.roll > 0.0 or _f.flinch > 0.0:
		_next = &""


func _wind_up(dt: float, stick: Vector3) -> void:
	var pressing := _f.is_held(Fighter.PUNCH)
	_punch_held = _punch_held + dt if pressing else 0.0
	var stopped := _f.flinch > 0.0 or _f.grip.is_busy() or _f.roll > 0.0 or not _f.driver.grounded or _f.is_held(Fighter.GUARD | Fighter.GRAB)
	if windup > 0.0:
		if stopped or _f.stamina <= 1.0:
			windup = 0.0
			return
		if pressing and windup < 1.1:
			var before := windup
			windup += dt
			if before < Tuning.HAYMAKER_FULL and windup >= Tuning.HAYMAKER_FULL:
				Bus.charging.emit(_f, true)
			return
		var held := windup
		windup = 0.0
		if held < 0.2:
			return
		var share := minf(1.0, (held - 0.2) / (Tuning.HAYMAKER_FULL - 0.2))
		var stamina := maxf(_f.stamina, 60.0)
		begin(&"haymaker", stick)
		_energy = stamina
		_bonus = Tuning.HAYMAKER_BONUS if held >= Tuning.HAYMAKER_FULL else 1.6 * share
		_f.spend(13.0 + 9.0 * share)
	elif pressing and _punch_held >= Tuning.HAYMAKER_AFTER and move == &"" and not stopped and not _f.intent.run and _f.stamina >= 20.0:
		windup = dt
		Bus.charging.emit(_f, false)


# --- block ---

func _brace(dt: float) -> void:
	_was_guarding = guarding
	guarding = false
	if not _f.driver.grounded or move != &"" or _f.roll > 0.0 or _f.grip.is_busy() or _f.flinch > 0.0 or _f.is_held(Fighter.GRAB):
		return
	if not _f.is_held(Fighter.GUARD):
		# A quick tap stays up for its whole perfect window.
		if not _was_guarding or not perfect or _f.is_held(Fighter.PUNCH | Fighter.KICK | Fighter.HEADBUTT):
			return
		_guard_time += dt
		guarding = _guard_time <= Tuning.PARRY
		return
	if not _was_guarding and _f.stamina >= 12.0:
		# Held through a stumble it still comes up, but only a fresh press can be perfect.
		_f.spend(5.0)
		_guard_time = 0.0
		perfect = _guard_lock <= 0.0 and _f.is_tapped(Fighter.GUARD)
		if perfect:
			_guard_lock = 0.58
	elif not _was_guarding:
		return
	_f.spend(8.0 * dt)
	_guard_time += dt
	guarding = _f.stamina > 0.0
	if _guard_time > Tuning.PARRY:
		perfect = false


## Face the incoming object. A parry can send a brawler flying, but
## cannot knock down the person who fired a cannon across the river.
func defend(by: Fighter, direction: Vector3, power: float, point: Vector3, ranged := false) -> bool:
	if not guarding or not _f.driver.grounded:
		return false
	var gap := -direction if ranged else by.center() - _f.center()
	gap.y = 0.0
	if gap.dot(_f.forward()) < 0.46 * gap.length():
		return false
	if perfect:
		perfect = false
		_f.spend(6.0)
		_f.driver.flow += direction * 0.65
		if not ranged:
			by.strikes.cancel()
		Bus.blocked.emit(_f, by, power, point, true)
		if not ranged:
			by.hurt.bounce(_f, -direction, minf(12.0, 6.2 + 0.45 * power))
		return true
	_f.spend(power * 1.7)
	if _f.stamina <= 0.0:
		guarding = false
		return false
	_f.driver.flow += direction * power * 0.23
	if not ranged:
		by.driver.flow -= direction * power * 0.24
	_f.body.strike(Ragdoll.CHEST, point, direction * power * 0.3)
	for part: int in [Ragdoll.CHEST, Ragdoll.HEAD, Ragdoll.PAW_L, Ragdoll.PAW_R]:
		_f.body.slack[part] = maxf(_f.body.slack[part], 0.55)
	Bus.blocked.emit(_f, by, power, point, false)
	return true


# --- contact ---

## Guide the striking limb onto the rival once it is thrown.
func bend() -> void:
	if move == &"" or move == &"headbutt" or _mark == null or not is_instance_valid(_mark):
		return
	var weight: float = smoothstep(_tune.load, _tune.extend, time) * (1.0 - smoothstep(_tune.end, _tune.end + 0.1, time)) * 0.85
	if weight <= 0.0:
		return
	var body := _f.body
	var foot := move == &"kick" or move == &"dropkick"
	var limbs: Array[int] = [weapon()]
	if move == &"dropkick":
		limbs = [Ragdoll.FOOT_L, Ragdoll.FOOT_R]
	for limb in limbs:
		var upper := limb - 2
		var root := body.wanted[upper].origin
		var part := _mark.body.nearest_part(root + _f.forward() * 0.4 + Vector3.UP * (0.0 if foot else 0.1))
		var core := _mark.body.core_point(part, root)
		var gap := core - root
		if gap.length() > 1.5 or gap.dot(_f.forward()) < 0.0:
			continue
		body.reach(upper, core - gap.normalized() * _mark.body.radius(part) * 0.7, weight, _f.forward() if foot else Vector3.DOWN - _f.forward() * 0.4)


func sweep(dt: float) -> void:
	if move == &"":
		return
	var limb := weapon()
	var limbs: Array[int] = [limb]
	if move == &"dropkick":
		limbs = [Ragdoll.FOOT_L, Ragdoll.FOOT_R]
	time += dt
	if time > _tune.recover:
		move = &""
		combo = false
		return
	for i in limbs.size():
		var tip := _f.body.tip(limbs[i])
		var from := _tips[i]
		_tips[i] = tip
		if time < _tune.start + dt or time > _tune.end:
			continue
		if from.distance_squared_to(tip) > 1.0:
			from = tip
		_sweep_rivals(limbs[i], from, tip)
		if move == &"":
			return
		_sweep_things(limbs[i], from, tip)


func _sweep_rivals(limb: int, from: Vector3, tip: Vector3) -> void:
	var body := _f.body
	var room := body.tip_radius(limb) + (FORGIVE_BOT if _f.is_bot else FORGIVE)
	for b in Fighter.all:
		if b == _f or b.state == Fighter.State.OUT or _hit.has(b) or _f.is_ally(b) or b == _f.grip.prey:
			continue
		if b.center().distance_squared_to(tip) > 4.0:
			continue
		var gap := b.center() - _f.center()
		gap.y = 0.0
		if gap.dot(_f.forward()) < -0.04 * gap.length():
			continue
		var best := -1
		var least := room
		for part in Ragdoll.COUNT:
			var distance := b.body.sweep(part, from, tip)
			if distance < least:
				least = distance
				best = part
		if best < 0:
			continue
		_hit.append(b)
		_land(b, best, limb, tip, gap)
		if move == &"":
			return


func _land(b: Fighter, part: int, limb: int, tip: Vector3, gap: Vector3) -> void:
	var foot := limb >= Ragdoll.FOOT_L
	var ahead := _f.forward()
	var way := gap.normalized().lerp(ahead, 0.44).normalized()
	var closing := clampf((_f.velocity() - b.velocity()).dot(way), -2.0, 7.0)
	var follow := _opened.has(b)
	var snap := clampf((_f.body.bodies[limb].linear_velocity - _f.driver.flow).dot(way) * 0.06, 0.0, 0.85)
	var power: float = _tune.power + _bonus + 0.45 * closing + snap
	if follow:
		power += 1.9
	if part == Ragdoll.HEAD:
		power += 0.85
	power *= (0.66 + 0.0034 * _energy) * clampf(way.dot(ahead), 0.6, 1.0)
	if move == &"punch" and not combo:
		_landed.append(b)
	var core := b.body.core_point(part, tip)
	var point := core + (tip - core).limit_length(b.body.radius(part))
	b.hurt.combo = combo
	var went := b.take_hit(_f, move, power, point, way)
	b.hurt.combo = false
	if not went:
		return
	_f.driver.flow -= way * power * (0.24 if foot else 0.16)


## Balls, crates and bells. Anything with a struck() method is told as well.
func _sweep_things(limb: int, from: Vector3, tip: Vector3) -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	_ball.radius = _f.body.tip_radius(limb) + 0.08
	query.shape = _ball
	query.collision_mask = Layers.PROP | Layers.WORLD | Layers.TARGET
	query.exclude = [_f.driver.get_rid()]
	query.transform = Transform3D(Basis.IDENTITY, (from + tip) * 0.5)
	for found in _f.get_world_3d().direct_space_state.intersect_shape(query, 6):
		var thing := found.collider as Node3D
		if thing == null or _hit.has(thing) or thing == _f.grip.prop:
			continue
		var loose := thing as RigidBody3D
		if loose == null and not thing.has_method(&"struck"):
			continue
		_hit.append(thing)
		var way := _f.forward()
		var power: float = (_tune.power + _bonus + 0.45 * clampf(_f.driver.flow.dot(way), 0.0, 7.0)) * (0.66 + 0.0034 * _energy)
		if loose and not loose.freeze:
			loose.sleeping = false
			var weight := minf(loose.mass, 14.0)
			loose.apply_impulse((way * power * 1.1 + Vector3.UP * minf(3.0, power * 0.3)) * weight, (tip - loose.global_position) * 0.6)
			Crowd.launch(loose, _f)
		if thing.has_method(&"struck"):
			thing.call(&"struck", _f, move, power, tip, way)
