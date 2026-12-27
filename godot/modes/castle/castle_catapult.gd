class_name CastleCatapult
extends Node3D
## Step on the spoon and you are what it throws. Step on the mat beside it and you do the aiming for
## whatever, or whoever, is on the spoon. The stick moves a ring over the ground on the far side, punch
## lets fly, guard or jump gets off again. A thing carried to the spoon is put down on it.

signal fired(catapult: CastleCatapult, who: Fighter, things: int)

enum Seat { SPOON, MAT }

const SPOON_WIDE := 0.8
const MAT_WIDE := 0.7
## How far from the middle somebody still counts as standing on it: anyone who looks to be on it is.
const CATCHES: Array[float] = [1.2, 0.9]
## Standing still on it for this long means you want it.
const SETTLES := 0.22
const AIM_SPEED := 15.0
const RELOAD := 1.7
const SWING := 0.32
## How far over the river the ring starts, and how close by it may come.
const NEAREST := 7.0
const FURTHEST := 35.5

var side := 0
var aim := Vector3.ZERO
## 1 ready, 0 just let go.
var full := 1.0
var riders: Array[Fighter] = [null, null]
## Where a bot on it wants to come down.
var wanted := Vector3.INF
## Who was on the spoon the last time it went off, or nobody.
var last_rider: Fighter
var in_air: Array[Dictionary] = []

var _on := [0.0, 0.0]
var _off: Dictionary[Fighter, float] = {}
var _was := [true, true]
var _age := [0.0, 0.0]
## Seconds since it let fly.
var _swing := 9.0


func setup(for_side: int) -> void:
	side = for_side
	position = CastleMap.at(side, CastleMap.CATAPULT)
	reset()


func reset() -> void:
	aim = CastleMap.at(1 - side, Vector3(18.6, CastleMap.HIGH, 0.0))
	full = 1.0
	riders = [null, null]
	in_air.clear()
	_off.clear()
	wanted = Vector3.INF


## The side the stick points it to: away from home.
func spoon() -> Vector3:
	return global_position


func mat() -> Vector3:
	return global_position + Vector3(0, 0, 2.1)


func seat_at(which: int) -> Vector3:
	return spoon() if which == Seat.SPOON else mat()


func is_busy() -> bool:
	return riders[0] != null or riders[1] != null


func rides(fighter: Fighter) -> bool:
	return riders.has(fighter)


## Something to throw?
func is_loaded() -> bool:
	return riders[Seat.SPOON] != null or not _load().is_empty()


func _load() -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	for group: StringName in [&"castle_cakes", &"castle_pumpkins", &"shared"]:
		for thing: RigidBody3D in get_tree().get_nodes_in_group(group):
			var gap := thing.global_position - spoon()
			if riders[Seat.SPOON] and Grip._who_holds(thing) == riders[Seat.SPOON]:
				out.append(thing)
			elif Vector2(gap.x, gap.z).length() < SPOON_WIDE and gap.y < 1.6 and gap.y > -0.3 and not thing.is_queued_for_deletion():
				if Grip._who_holds(thing) == null:
					out.append(thing)
	return out


# ---- Each tick, before the animals move -------------------------------------------------

func advance(delta: float, game: Match) -> void:
	_swing += delta
	if full < 1.0 and full + delta / RELOAD >= 1.0:
		Bus.mode_moment.emit(&"catapult_ready", spoon(), 0.7)
	full = minf(1.0, full + delta / RELOAD)
	for who: Fighter in _off.keys():
		_off[who] -= delta
		if _off[who] <= 0.0 or not is_instance_valid(who):
			_off.erase(who)
	for which in 2:
		_keep_seat(which, delta, game)
	_follow_flights(delta)


func _keep_seat(which: int, delta: float, game: Match) -> void:
	var who := riders[which]
	var at := seat_at(which)
	if who == null:
		var best: Fighter
		var closest := CATCHES[which]
		for fighter in game.living():
			if riders.has(fighter) or _off.has(fighter) or not fighter.is_grounded() or fighter.state != Fighter.State.ACTIVE:
				continue
			var gap := fighter.global_position - at
			var far := Vector2(gap.x, gap.z).length()
			if absf(gap.y) > 0.7 or far > closest:
				continue
			var thing := fighter.holding() as RigidBody3D
			if which == Seat.SPOON and thing and not thing is CastleKing and full >= 1.0:
				_put_down(fighter, thing)
				return
			if fighter.holding() is Fighter or fighter.velocity().length() > 2.6 or game.bot_drives(fighter) and wanted == Vector3.INF:
				continue
			best = fighter
			closest = far
		_on[which] = _on[which] + delta if best else 0.0
		if best and _on[which] > SETTLES and full > 0.5:
			riders[which] = best
			_was[which] = true
			_age[which] = 0.0
			_on[which] = 0.0
			Bus.mode_moment.emit(&"catapult_on", at, 0.5)
		return
	if not is_instance_valid(who) or game.fallen.has(who) or who.state != Fighter.State.ACTIVE or not who.is_grounded() or Vector2(who.global_position.x - at.x, who.global_position.z - at.z).length() > 1.4:
		_leave(which)
		return
	_age[which] += delta
	var intent := who.intent
	var stick := intent.move
	var fire := intent.punch
	var automatic := game.bot_drives(who)
	var out := (intent.guard or intent.jump) and not automatic
	var hold := intent.grab
	Players.clear(intent)
	# Whoever has the king in their arms keeps him there.
	intent.grab = hold and who.holding() != null
	# Both paws on it, facing the way it throws, right in the middle.
	var pull := at - who.global_position
	who.driver.flow.x = pull.x * 9.0
	who.driver.flow.z = pull.z * 9.0
	var line := aim - global_position
	who.turn_toward(atan2(line.x, line.z), delta)
	if which == Seat.SPOON and riders[Seat.MAT]:
		stick = Vector2.ZERO
		fire = false
	elif automatic and wanted != Vector3.INF:
		var left := wanted - aim
		stick = Vector2(left.x, left.z) * 0.6
		fire = _age[which] > 0.7 and Vector2(left.x, left.z).length() < 0.9 or _age[which] > 2.6
	_move_ring(stick.limit_length(1.0), delta)
	if automatic and (_age[which] > 5.0 or wanted == Vector3.INF and _age[which] > 0.6 or which == Seat.MAT and _age[which] > 0.9 and not is_loaded()):
		_leave(which)
		return
	if out and not _was[which]:
		who.driver.flow = Vector3(CastleMap.way(side) * 0.0, 0, 3.4 if which == Seat.MAT else 0.0) + (Vector3(CastleMap.way(side) * 3.4, 0, 0) if which == Seat.SPOON else Vector3.ZERO)
		_leave(which)
	elif fire and (automatic or not _was[which]) and full >= 1.0 and is_loaded():
		fire_now(who)
	_was[which] = fire or out


func _leave(which: int) -> void:
	if riders[which] and is_instance_valid(riders[which]):
		_off[riders[which]] = 1.1
	riders[which] = null
	_on[which] = 0.0


func _put_down(fighter: Fighter, thing: RigidBody3D) -> void:
	fighter.grip.let_go(0.6)
	_off[fighter] = 1.2
	thing.global_position = spoon() + Vector3.UP * 0.55
	thing.linear_velocity = Vector3.ZERO
	thing.angular_velocity = Vector3.ZERO
	thing.reset_physics_interpolation()
	Bus.mode_moment.emit(&"catapult_on", spoon(), 0.7)


func _move_ring(stick: Vector2, delta: float) -> void:
	var way := -CastleMap.way(side)
	aim.x += stick.x * AIM_SPEED * delta
	aim.z += stick.y * AIM_SPEED * delta
	# On the far side as a rule, but a thief at the other one's catapult throws the king home with it.
	aim.x = clampf(aim.x * way, global_position.x * way + NEAREST, CastleMap.LONG - 0.8) * way
	aim.z = clampf(aim.z, -CastleMap.DEEP + 0.8, CastleMap.DEEP - 0.8)
	# A king full of cake does not get far.
	var line := Vector2(aim.x - global_position.x, aim.z - global_position.z).limit_length(reach())
	aim.x = global_position.x + line.x
	aim.z = global_position.z + line.y
	var ground := CastleMap.floor_at(aim.x, aim.z)
	aim.y = ground if ground > -10.0 else 0.0


func reach() -> float:
	for thing in _load():
		if thing is CastleKing:
			return FURTHEST - 4.5 * (thing as CastleKing).bites
	return FURTHEST


## Speed to come down on `to`, and the seconds it takes.
static func arc(from: Vector3, to: Vector3) -> Array:
	var gap := to - from
	var flat := Vector3(gap.x, 0, gap.z)
	var seconds := clampf(flat.length() / 17.0, 0.95, 2.3)
	return [flat / seconds + Vector3.UP * (gap.y / seconds + 0.5 * Tuning.GRAVITY * seconds), seconds]


func fire_now(who: Fighter) -> void:
	if full < 1.0:
		return
	full = 0.0
	_swing = 0.0
	var rider := riders[Seat.SPOON]
	last_rider = rider
	var things := _load()
	var from := spoon() + Vector3.UP * 0.5
	for index in things.size():
		var thing := things[index]
		if rider and Grip._who_holds(thing) == rider:
			continue
		var shot := arc(thing.global_position, aim + Vector3(0, 0.3, 0) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)) * minf(index, 1.0))
		thing.sleeping = false
		thing.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		thing.linear_damp = 0.0
		thing.linear_velocity = shot[0]
		if thing is CastlePumpkin:
			(thing as CastlePumpkin).light(who)
		elif thing is CastleKing:
			(thing as CastleKing).by = who
			(thing as CastleKing).fly(shot[1])
		in_air.append({thing = thing, left = shot[1]})
	if rider:
		var shot := arc(rider.global_position, aim)
		rider.driver.leave_ground()
		rider.driver.fastest = 34.0
		rider.driver.flow = shot[0]
		rider.glide = shot[1] + 0.3
		rider.facing = atan2(shot[0].x, shot[0].z)
		if rider.holding() is CastleKing:
			(rider.holding() as CastleKing).fly(shot[1])
		in_air.append({who = rider, left = shot[1] + 0.6, fast = 0.0, thumb = true})
		_leave(Seat.SPOON)
	wanted = Vector3.INF
	Bus.mode_moment.emit(&"catapult_fire", from, 1.0)
	Bus.arena_moment.emit(&"catapult", from, 0.7)
	fired.emit(self, who, things.size() + int(rider != null))


## Whoever comes down out of the sky lands on somebody's toes, and is on their feet at once.
func _follow_flights(delta: float) -> void:
	for flight in in_air.duplicate():
		flight.left -= delta
		if flight.has("thing"):
			if flight.left <= 0.0 or not is_instance_valid(flight.thing):
				in_air.erase(flight)
			continue
		var who: Fighter = flight.who
		if not is_instance_valid(who) or who.state != Fighter.State.ACTIVE:
			in_air.erase(flight)
			continue
		# The press that fired is not a punch as well.
		flight.thumb = flight.thumb and who.intent.punch or flight.fast == 0.0
		if flight.thumb:
			who.intent.punch = false
		flight.fast = maxf(flight.fast, -who.driver.flow.y)
		if who.driver.grounded:
			who.glide = 0.0
			who.driver.flow *= 0.3
			in_air.erase(flight)
			_thump(who)
		elif flight.left <= 0.0:
			who.glide = 0.0
			in_air.erase(flight)


func _thump(who: Fighter) -> void:
	var at := who.global_position
	Bus.mode_moment.emit(&"catapult_land", at, 0.8)
	Bus.arena_moment.emit(&"catapult_land", at, 0.6)
	ToyFx.poof(at + Vector3.UP * 0.2)
	for other: Fighter in Fighter.all.duplicate():
		if other == who or other.is_ally(who) or other.state == Fighter.State.OUT:
			continue
		var gap: Vector3 = other.global_position - at
		if Vector2(gap.x, gap.z).length() < 1.9 and absf(gap.y) < 1.2:
			other.take_hit(who, &"prop", 8.4, other.center(), (Vector3(gap.x, 0, gap.z).normalized() + Vector3.UP * 0.4).normalized())


## Is this one still up there because of a catapult?
func is_flying(who: Fighter) -> bool:
	return in_air.any(func(flight: Dictionary) -> bool: return flight.get("who") == who)


# ---- Look -------------------------------------------------------------------------------

func _ready() -> void:
	var look := CastleCatapultLook.new()
	look.name = "Look"
	add_child(look)
	look.setup(self)
