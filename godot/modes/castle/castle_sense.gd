class_name CastleSense
extends RefCounted
## How bots play the castle battle. Twice a second each side deals out jobs from what is going on: who
## chases a thief, who raids, who stays at home, who bakes, who bombs. The job then steers its bot.

enum Job { RAID, FLY, GUARD, BAKE, BOMB, HELP, FETCH, CHASE }

const SORT_EVERY := 0.5
const REACH := 1.5

var mode: CastleMode
var jobs: Dictionary[Fighter, Job] = {}
## How often each job was dealt, for tests.
var dealt: Dictionary[Job, int] = {}

var _sorted: Array[float] = [-9.0, -9.0]
## Until when a bot sticks to what it is doing.
var _until: Dictionary[Fighter, float] = {}
## Has made up its mind to take the king home by air.
var _by_air: Dictionary[Fighter, bool] = {}
var _drop: Dictionary[Fighter, Vector3] = {}


func _init(for_mode: CastleMode) -> void:
	mode = for_mode


func reset() -> void:
	jobs.clear()
	dealt.clear()
	_until.clear()
	_by_air.clear()
	_drop.clear()
	_sorted = [-9.0, -9.0]


func wish(me: Fighter) -> Dictionary:
	if mode.played - _sorted[me.team] > SORT_EVERY or mode.played < _sorted[me.team] or not jobs.has(me):
		_sorted[me.team] = mode.played
		_deal(me.team)
	var job: Job = jobs.get(me, Job.RAID)
	# On a catapult there is nothing else to do.
	for catapult in mode.place.catapults:
		if catapult.rides(me):
			return {spot = me.global_position, steer = _sit}
	for king in mode.kings:
		if king.relay.target == me:
			return {spot = king.relay.landing, steer = _receive}
		if king.temper.warning > 0.22 and king.temper.threatened(me):
			return {spot = me.global_position, steer = _brace}
	if mode.place.pins[1 - me.team].threatened(me):
		return {spot = me.global_position, steer = _brace}
	if job == Job.CHASE:
		var thief := mode.kings[me.team].carrier()
		if thief and thief.team != me.team:
			return {rival = thief}
	# Somebody in my face comes first, unless there is a king to catch.
	var close := _in_my_face(me, 2.1 if job in [Job.FETCH, Job.HELP] else 3.0 if job != Job.GUARD else 6.5)
	if close:
		return {rival = close}
	var pin := mode.place.pins[me.team]
	if job in [Job.RAID, Job.FLY, Job.BOMB] and pin.ready_for(me) and not pin.wall.is_open() \
			and pin.global_position.distance_squared_to(me.global_position) < 38.0 and CastleMap.side_at(me.global_position) == 1 - me.team:
		return {spot = pin.global_position, steer = _roll_pin}
	var gun := mode.place.cannons[me.team]
	if job in [Job.GUARD, Job.RAID, Job.BOMB, Job.BAKE] and gun.ready_for(me) \
			and gun.global_position.distance_squared_to(me.global_position) < 30.0 and gun.pick():
		return {spot = gun.global_position, steer = _pipe}
	return {spot = me.global_position, steer = [_raid, _fly, _guard, _bake, _bomb, _help, _fetch, _fetch][job]}


func _in_my_face(me: Fighter, reach: float) -> Fighter:
	var best: Fighter
	var least := reach
	for other in mode.game.living():
		if other.team == me.team or absf(other.center().y - me.center().y) > 1.4:
			continue
		var far := other.center().distance_to(me.center())
		# Whoever has a king in their arms is worth going after.
		if other.holding() is CastleKing:
			far *= 0.4
		elif other.is_limp():
			far *= 2.2
		if far < least:
			least = far
			best = other
	return best


# ---- Who does what ----------------------------------------------------------------------

func _deal(team: int) -> void:
	var ours := mode.kings[team]
	var theirs := mode.kings[1 - team]
	var side := mode.side_members(team).filter(func(fighter: Fighter) -> bool: return not mode.game.fallen.has(fighter))
	var free := side.filter(mode.game.bot_drives)
	var give := func(job: Job, to: Vector3) -> void:
		if free.is_empty():
			return
		var best := _nearest(free, to, job)
		free.erase(best)
		if jobs.get(best, -1) != job:
			dealt[job] = dealt.get(job, 0) + 1
			_until[best] = mode.played + 9.0
		jobs[best] = job
	if not ours.is_home():
		var lead := ours.carrier()
		if lead and lead.team != team:
			give.call(Job.CHASE, ours.global_position)
			give.call(Job.CHASE, ours.global_position)
		elif lead == null:
			give.call(Job.FETCH, ours.global_position)
		elif ours.bites > 1:
			give.call(Job.HELP, ours.global_position)
	if theirs.carrier() and theirs.carrier().team == team:
		if theirs.bites > 0:
			give.call(Job.HELP, theirs.global_position)
	elif not theirs.is_home():
		give.call(Job.FETCH, theirs.global_position)
	# The rest keep what they have for a while, then somebody does what is needed most.
	for fighter: Fighter in free.duplicate():
		if jobs.has(fighter) and jobs[fighter] in [Job.RAID, Job.FLY, Job.GUARD, Job.BAKE, Job.BOMB] and mode.played < _until.get(fighter, 0.0):
			free.erase(fighter)
	var have := func(job: Job) -> int: return side.reduce(func(sum: int, fighter: Fighter) -> int: return sum + int(jobs.get(fighter, -1) == job and not free.has(fighter)), 0)
	while not free.is_empty():
		var who: Fighter = free[0]
		var raids: int = have.call(Job.RAID) + have.call(Job.FLY)
		if side.size() > 2 and have.call(Job.GUARD) == 0 and (mode.played < 0.8 or randf() < 0.7):
			give.call(Job.GUARD, ours.home)
		elif raids < maxi(1, side.size() / 2):
			give.call(Job.FLY if randf() < 0.5 else Job.RAID, who.center())
		elif have.call(Job.BAKE) == 0 and ours.bites < CastleKing.MOST and randf() < 0.75:
			give.call(Job.BAKE, who.center())
		elif have.call(Job.BOMB) == 0:
			give.call(Job.BOMB, who.center())
		else:
			give.call(Job.RAID, who.center())


func _nearest(list: Array, to: Vector3, job: Job) -> Fighter:
	var best: Fighter = list[0]
	var least := INF
	for fighter: Fighter in list:
		var cost := fighter.center().distance_to(to) + (12.0 if fighter.is_limp() else 0.0) - (3.0 if jobs.get(fighter, -1) == job else 0.0)
		if cost < least:
			least = cost
			best = fighter
	return best


func _done(me: Fighter) -> void:
	_until[me] = 0.0


# ---- The jobs ---------------------------------------------------------------------------

func _go(bot: Bot, intent: Intent, to: Vector3, near := 0.6, run := true) -> Vector3:
	var gap := Vector2(to.x - bot.me.global_position.x, to.z - bot.me.global_position.z).length()
	intent.run = run and gap > 3.0 and mode.place.look.flood.cover(bot.me.global_position) < 0.12
	bot._poke_in_passing()
	return bot._toward(to) if gap > near or absf(to.y - bot.me.global_position.y) > 1.0 else Vector3.ZERO


## Walk up to it and take hold.
func _take(bot: Bot, intent: Intent, thing: RigidBody3D) -> Vector3:
	var gap := thing.global_position - bot.me.global_position
	gap.y = 0.0
	if gap.length() > REACH or absf(thing.global_position.y - bot.me.center().y) > 1.5:
		return _go(bot, intent, thing.global_position, 0.3)
	var way := gap.normalized()
	intent.grab = bot._faces(way, 0.9)
	return way * (0.7 if gap.length() > 0.95 else 0.3)


func _raid(bot: Bot, intent: Intent) -> Vector3:
	var king := mode.kings[1 - bot.me.team]
	var wall := mode.place.walls[king.side]
	var at := bot.me.global_position
	if not wall.is_open() and king.is_home() and at.y < 1.3 and at.x * CastleMap.way(king.side) > 7.6 \
			and absf(at.x) < CastleMap.BREACH[0] and absf(at.z - wall.entrance.start_position.z) < 3.0:
		return _breach(bot, intent, wall)
	if king.may_grab(bot.me):
		return _take(bot, intent, king)
	return _go(bot, intent, king.global_position, 2.0)


func _breach(bot: Bot, intent: Intent, wall: CastleWalls) -> Vector3:
	var mark := wall.entrance.start_position
	var gap := mark - bot.me.global_position
	if absf(gap.z) > 0.8 or absf(gap.x) > 1.0:
		return _go(bot, intent, mark, 0.3)
	var toward := Vector3(CastleMap.way(wall.side), 0, 0)
	if gap.dot(toward) < -0.07 and bot._faces(toward, 0.5) and bot._act_in <= 0.0 and not bot.me.strikes.move:
		bot._tap(&"kick" if bot.me.stamina > 40.0 else &"punch", 0.08)
		bot._rest(0.48)
	return toward * 0.48


func _brace(bot: Bot, intent: Intent) -> Vector3:
	var pin := mode.place.pins[1 - bot.me.team]
	if pin.threatened(bot.me):
		intent.guard = bot._faces(-pin.direction, 0.95)
		return Vector3.ZERO if intent.guard else -pin.direction * 0.42
	for king in mode.kings:
		if not king.temper.threatened(bot.me):
			continue
		var line := king.global_position - bot.me.center()
		line.y = 0.0
		if bot._faces(line, 1.0):
			intent.guard = true
			return Vector3.ZERO
		return line.normalized() * 0.38
	return Vector3.ZERO


func _roll_pin(bot: Bot, intent: Intent) -> Vector3:
	return _operate(bot, intent, mode.place.pins[bot.me.team])


func _pipe(bot: Bot, intent: Intent) -> Vector3:
	return _operate(bot, intent, mode.place.cannons[bot.me.team])


func _operate(bot: Bot, intent: Intent, machine: CastleLauncher) -> Vector3:
	if not machine.ready_for(bot.me):
		return Vector3.ZERO
	var gap := machine.global_position - bot.me.global_position
	gap.y = 0.0
	var toward := gap.normalized()
	if gap.length() > 1.85:
		return _go(bot, intent, machine.global_position - toward * 1.13, 0.2, false)
	var reach := 1.22 if machine.kind == &"pin" else 1.43
	if gap.length() < reach and bot._faces(toward, 0.53) and bot._act_in <= 0.0 and not bot.me.strikes.move:
		bot._tap(&"punch", 0.08)
		bot._rest(0.4)
	return toward * 0.5


func _receive(bot: Bot, intent: Intent) -> Vector3:
	for king in mode.kings:
		if king.relay.target != bot.me:
			continue
		var gap := king.relay.landing - bot.me.center()
		gap.y = 0.0
		intent.grab = king.relay.left < 0.54
		return gap.limit_length(1.0) if gap.length() > 0.22 else Vector3.ZERO
	return Vector3.ZERO


func _fetch(bot: Bot, intent: Intent) -> Vector3:
	var best: CastleKing
	for king in mode.kings:
		if not king.is_home() and king.carrier() == null and (best == null or king.global_position.distance_to(bot.me.center()) < best.global_position.distance_to(bot.me.center())):
			best = king
	if best == null:
		return _raid(bot, intent) if jobs.get(bot.me) != Job.CHASE else _guard(bot, intent)
	return _take(bot, intent, best)


func _help(bot: Bot, intent: Intent) -> Vector3:
	for king in mode.kings:
		if king.carrier() and king.carrier().team == bot.me.team:
			return _take(bot, intent, king)
	return _raid(bot, intent)


func _fly(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	var catapult := mode.place.catapults[me.team]
	var theirs := mode.kings[1 - me.team]
	# Over there already: on with the raid.
	if CastleMap.side_at(me.global_position) != me.team or CastleMap.in_castle(me.global_position, 1 - me.team) or catapult.is_busy() or not theirs.is_home():
		return _raid(bot, intent)
	var way := _go(bot, intent, catapult.spoon(), 0.35)
	if way == Vector3.ZERO:
		catapult.wanted = CastleMap.at(1 - me.team, Vector3(randf_range(19.5, 24.5), CastleMap.HIGH, randf_range(-6.0, 1.0)))
	return way * (0.6 if me.global_position.distance_to(catapult.spoon()) < 1.6 else 1.0)


## On the spoon or the mat. The catapult reads where I want to land and does the rest.
func _sit(bot: Bot, _intent: Intent) -> Vector3:
	for catapult in mode.place.catapults:
		if catapult.rides(bot.me) and catapult.wanted == Vector3.INF:
			catapult.wanted = _drop.get(bot.me, CastleMap.at(1 - catapult.side, Vector3(21.5, CastleMap.HIGH, -2.4)))
	return Vector3.ZERO


## In front of the throne, going for whoever comes up.
func _guard(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	var home := CastleMap.at(me.team, Vector3(23.4, CastleMap.HIGH, -3.2))
	for other in mode.game.living():
		if other.team != me.team and CastleMap.in_castle(other.global_position, me.team):
			return _go(bot, intent, other.global_position, 1.0)
	# A guard has time to feed the king before the first raid. Leave the
	# slice for a human moving in to take it. Never chase a stolen slice.
	var slice := mode.first_slices[me.team]
	if is_instance_valid(slice) and not slice.gone and slice.by == null and not slice.carrier() \
			and mode.kings[me.team].is_home() and me.global_position.distance_squared_to(slice.global_position) < 81.0 \
			and not _save_for_player(slice, me.team):
		return _take(bot, intent, slice)
	# Walk the short beat between the throne and the approach from the gate.
	home.z += 1.55 * sin(mode.played * 0.94)
	var way := _go(bot, intent, home, 1.0)
	if way == Vector3.ZERO and not bot._faces(Vector3(-CastleMap.way(me.team), 0, 0), 0.4):
		return Vector3(-CastleMap.way(me.team), 0, 0) * 0.15
	return way


func _save_for_player(slice: CastleCake, team: int) -> bool:
	for friend in mode.game.fighters:
		if friend.team == team and not mode.game.bot_drives(friend) and not mode.game.fallen.has(friend):
			if mode.played < 1.45 or friend.global_position.distance_squared_to(slice.global_position) < 6.25:
				return true
	return false


func _bake(bot: Bot, intent: Intent) -> Vector3:
	var best := _closest(bot.me, mode.cakes())
	if best == null or mode.kings[bot.me.team].bites >= CastleKing.MOST:
		_done(bot.me)
		return _guard(bot, intent)
	return _take(bot, intent, best)


func _bomb(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	var catapult := mode.place.catapults[me.team]
	# One is lying on the spoon: over to the mat and let them have it.
	if not catapult._load().is_empty() and catapult.riders[CastleCatapult.Seat.MAT] == null and catapult.riders[CastleCatapult.Seat.SPOON] == null:
		_drop[me] = _crowded(1 - me.team)
		catapult.wanted = _drop[me]
		return _go(bot, intent, catapult.mat(), 0.35, false)
	var best := _closest(me, mode.pumpkins())
	if best == null:
		_done(me)
		return _raid(bot, intent)
	return _take(bot, intent, best)


## Where most of them stand on their own side. Or their gate.
func _crowded(team: int) -> Vector3:
	var best := CastleMap.at(team, Vector3(18.6, CastleMap.HIGH, 0.0))
	var most := 0
	for one in mode.side_members(team):
		if mode.game.fallen.has(one) or CastleMap.side_at(one.global_position) != team:
			continue
		var near := 0
		for other in mode.side_members(team):
			near += int(not mode.game.fallen.has(other) and other.global_position.distance_to(one.global_position) < 3.0)
		if near > most:
			most = near
			best = one.global_position + one.velocity() * Vector3(0.8, 0, 0.8)
	return best


func _closest(me: Fighter, list: Array) -> RigidBody3D:
	var best: RigidBody3D
	var least := INF
	for thing: RigidBody3D in list:
		if Grip._who_holds(thing) or CastleMap.side_at(thing.global_position) == 1 - me.team or thing is CastlePumpkin and (thing as CastlePumpkin).live:
			continue
		if thing is CastleCake and (thing as CastleCake).spot < 0 and _save_for_player(thing, me.team):
			continue
		var far := thing.global_position.distance_to(me.global_position)
		if far < least:
			least = far
			best = thing
	return best


# ---- With something in the paws ---------------------------------------------------------

func haul(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	var what := me.holding()
	for catapult in mode.place.catapults:
		if catapult.rides(me):
			_sit(bot, intent)
			return Vector3.ZERO
	if what is CastleKing:
		return _haul_king(bot, intent, what as CastleKing)
	if what is CastleCake:
		var king := mode.kings[me.team]
		return bot._toward(king.global_position)
	if what is CastlePumpkin:
		return _haul_pumpkin(bot, intent)
	_by_air.erase(me)
	return Vector3.INF


func _haul_king(bot: Bot, intent: Intent, king: CastleKing) -> Vector3:
	var me := bot.me
	var cushion := CastleMap.at(me.team, CastleMap.CUSHION)
	var home := king.home if king.side == me.team else cushion
	if not me.grip.helping and me.grip.age > 0.65 and absf(me.global_position.x) < CastleMap.WALL:
		var goal := home - me.center()
		goal.y = 0.0
		var friend := king.relay.aim(me, goal)
		# Don't throw at a human with their paws down. A bot will answer the call.
		if friend and (mode.game.bot_drives(friend) or friend.is_held(Fighter.GRAB)) and absf(friend.global_position.x) < CastleMap.WALL:
			var line := friend.center() - me.center()
			line.y = 0.0
			if line.dot(goal.normalized()) > 5.0 and goal.length() > 8.0:
				intent.punch = bot._faces(line.normalized(), 0.82)
				return line.normalized()
	if king.side == me.team:
		return bot._toward(king.home)
	if me.grip.helping:
		return bot._toward(cushion)
	var catapult := mode.place.catapults[1 - me.team]
	if not _by_air.has(me):
		_by_air[me] = king.bites < 2 and randf() < 0.4
	# From their own catapult straight home, while they are still looking for him.
	if _by_air[me] and CastleMap.side_at(me.global_position) == 1 - me.team and not catapult.is_busy():
		_drop[me] = cushion
		catapult.wanted = cushion if me.global_position.distance_to(catapult.spoon()) < 1.5 else Vector3.INF
		return bot._toward(catapult.spoon()) * (0.6 if me.global_position.distance_to(catapult.spoon()) < 1.2 else 1.0)
	return bot._toward(cushion)


func _haul_pumpkin(bot: Bot, _intent: Intent) -> Vector3:
	var me := bot.me
	var catapult := mode.place.catapults[me.team]
	var foe := _in_my_face(me, 7.5)
	if foe and not foe.is_limp():
		var gap := foe.center() - me.center()
		gap.y = 0.0
		var way := gap.normalized()
		if gap.length() > 3.0 and bot._faces(way, 0.2) and me.grip.age > 0.5:
			bot._tap(&"punch", 0.08)
			bot._rest(0.4)
		return way * (0.3 if gap.length() > 3.0 else -0.9)
	if catapult.riders[0] or catapult.riders[1] or catapult.full < 1.0:
		return bot._toward(catapult.spoon()) if me.global_position.distance_to(catapult.spoon()) > 3.0 else Vector3.ZERO
	return bot._toward(catapult.spoon())
