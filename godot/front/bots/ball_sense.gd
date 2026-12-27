class_name BallSense
extends RefCounted
## How bots play Paw Ball. A few times a second each side deals out jobs: one goes for the ball, one keeps
## goal, one makes trouble, the rest find space. The job then steers its bot every tick.

enum Job { ATTACK, KEEP, SUPPORT, BULLY }

const SORT_EVERY := 0.3
const REACH := 1.62

var mode: BallMode
var jobs: Dictionary[Fighter, Job] = {}

var _sorted := -9.0
## Each bot's own idea of where in the goal to shoot, and how wrong it is about it. [until, z, off]
var _aims: Dictionary[Fighter, Array] = {}
var _bully_until: Dictionary[Fighter, float] = {}


func _init(for_mode: BallMode) -> void:
	mode = for_mode


func reset() -> void:
	jobs.clear()
	_aims.clear()
	_bully_until.clear()
	_sorted = -9.0


func wish(me: Fighter) -> Dictionary:
	if mode.stage != BallMode.Stage.PLAY:
		return {spot = _place_at_kickoff(me), steer = _wait}
	var now := mode.ball.now
	if now - _sorted > SORT_EVERY or now < _sorted or not jobs.has(me):
		_sorted = now
		for team in 2:
			_deal(team)
	match jobs.get(me, Job.ATTACK):
		Job.KEEP:
			return {spot = me.global_position, steer = _keep}
		Job.SUPPORT:
			return {spot = me.global_position, steer = _support}
		Job.BULLY:
			var mark := _mark_of(me)
			if mark:
				return {rival = mark}
			return {spot = me.global_position, steer = _support}
	return {spot = me.global_position, steer = _attack}


# ---- Who does what ----------------------------------------------------------------------

func _deal(team: int) -> void:
	var side := mode.side_members(team).filter(func(fighter: Fighter) -> bool:
		return not mode.game.fallen.has(fighter) and fighter.state != Fighter.State.OUT)
	var free := side.filter(func(fighter: Fighter) -> bool: return fighter.is_bot and fighter.state != Fighter.State.KNOCKED_OUT and fighter.state != Fighter.State.TUMBLING)
	var way := ParkMap.goal_way(team)
	var best: Fighter
	var least := INF
	for fighter: Fighter in free:
		var cost := _cost(fighter, way) - (0.9 if jobs.get(fighter, Job.KEEP) == Job.ATTACK else 0.0)
		if cost < least:
			least = cost
			best = fighter
	# A person who goes for the ball is left to it. One who only stands there is not.
	var person := false
	for fighter: Fighter in side:
		if not fighter.is_bot and not fighter.is_limp() and _cost(fighter, way) < minf(least - 0.4, 4.0) and _goes_for_it(fighter):
			person = true
	var keeper: Fighter
	if side.size() >= 2:
		var near := INF
		for fighter: Fighter in free:
			if fighter == best and not (person and free.size() == 1):
				continue
			var gap := absf(fighter.center().x + way * ParkMap.line) - (2.5 if jobs.get(fighter, Job.ATTACK) == Job.KEEP else 0.0)
			if gap < near:
				near = gap
				keeper = fighter
	# Deep into a golden goal everybody goes forward.
	if mode.golden and mode.golden_age > 40.0:
		keeper = null
	var bully := false
	for fighter: Fighter in side:
		if not fighter.is_bot:
			continue
		if fighter == keeper:
			jobs[fighter] = Job.KEEP
		elif fighter == best and not person:
			jobs[fighter] = Job.ATTACK
		elif side.size() >= 3 and not bully and _wants_trouble(fighter):
			bully = true
			jobs[fighter] = Job.BULLY
		else:
			jobs[fighter] = Job.SUPPORT


func _goes_for_it(fighter: Fighter) -> bool:
	var gap := _flat(mode.ball.global_position - fighter.center())
	return fighter.strikes.move != &"" or fighter.velocity().dot(gap.normalized()) > 1.0


## Seconds of trouble, then seconds of football, so nobody spends the whole match fighting.
func _wants_trouble(fighter: Fighter) -> bool:
	var now := mode.ball.now
	var until: float = _bully_until.get(fighter, 0.0)
	if now > until + 6.0 or until == 0.0:
		until = now + randf_range(3.0, 6.0)
		_bully_until[fighter] = until
	return now < until


## How long until this one could hit it the right way, in metres of running.
func _cost(fighter: Fighter, way: float) -> float:
	var at := mode.ball.ahead(0.4)
	var gap := _flat(at - fighter.center())
	var cost := gap.length()
	if gap.x * way < 0.0:
		cost += 2.2 + absf(gap.x) * 0.4
	return cost + absf(fighter.center().y - 1.0)


## The rival who matters most: whoever is on the ball, or the keeper when we are close to scoring.
func _mark_of(me: Fighter) -> Fighter:
	var best: Fighter
	var least := INF
	var at := mode.ball.global_position
	var way := ParkMap.goal_way(me.team)
	for other in mode.game.living():
		if other.team == me.team or other.is_limp():
			continue
		var cost := _flat(other.center() - at).length() + _flat(other.center() - me.center()).length() * 0.6
		if at.x * way > 4.0 and other.center().x * way > 8.0:
			cost -= 5.0
		if cost < least:
			least = cost
			best = other
	return best


# ---- Every tick -------------------------------------------------------------------------

func _place_at_kickoff(me: Fighter) -> Vector3:
	var side := mode.side_members(me.team)
	return mode.park.kickoff(me.team, side.find(me), side.size()).origin


## Between goals: the ones who scored show off, the others trudge back. Then everybody lines up.
func _wait(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	if mode.stage == BallMode.Stage.GOAL and me.team == mode.goal_team and mode.goal_age > 0.35:
		if me.is_grounded():
			intent.emote = 2 if me.seat % 3 else 1
			bot._emote = intent.emote
			bot._emote_until = bot._now + 0.3
		return Vector3.ZERO
	var spot := _place_at_kickoff(me)
	var gap := _flat(spot - me.global_position)
	if gap.length() < 0.6:
		return Vector3(ParkMap.goal_way(me.team), 0, 0) * 0.05
	intent.run = gap.length() > 4.0 and mode.stage == BallMode.Stage.DROP
	return bot._toward(spot) * (0.75 if mode.stage == BallMode.Stage.GOAL else 1.0)


func _aim_of(bot: Bot) -> Array:
	var now := mode.ball.now
	var held: Array = _aims.get(bot.me, [-9.0, 0.0, 0.0])
	if now > float(held[0]):
		var room := ParkMap.mouth - 0.6
		var z := randf_range(-room, room)
		if randf() < 0.3 + 0.6 * float(bot._skill.lead):
			# Where the keeper is not.
			var keeper := _keeper_at(ParkMap.goal_way(bot.me.team))
			if keeper < INF:
				z = -signf(keeper) * room * randf_range(0.6, 1.0) if absf(keeper) > 0.3 else signf(z) * room
		held = [now + randf_range(1.2, 2.4), z, randfn(0.0, float(bot._skill.aim) * 0.35)]
		_aims[bot.me] = held
	return held


## How far from the middle of the goal at that end the nearest rival stands. INF: nobody home.
func _keeper_at(way: float) -> float:
	for other in mode.game.living():
		if ParkMap.goal_way(other.team) != way and other.global_position.x * way > ParkMap.line - 2.6 and absf(other.global_position.z) < 2.6:
			return other.global_position.z
	return INF


func _attack(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	var ball := mode.ball
	var way := ParkMap.goal_way(me.team)
	var aim := _aim_of(bot)
	var here := me.global_position
	var reach := _flat(ball.global_position - here).length()
	var at := ball.ahead(clampf(reach / 8.0, 0.0, 0.6) * (0.35 + 0.65 * float(bot._skill.lead)))
	var goal := Vector3(way * (ParkMap.line + 0.6), 0, aim[1])
	if absf(at.z) > 4.6 and at.x * way > 7.5:
		# From the corner there is no goal to see: put it in front of the mouth.
		goal = Vector3(way * 8.2, 0, 0)
	var line := _flat(goal - at).normalized()
	var to := _flat(at - here)
	var far := to.length()
	var straight := to / maxf(far, 0.01)
	var lined_up := straight.dot(line)
	if me.strikes.move != &"" and far < 2.6 and lined_up > 0.2:
		# The blow is on its way. The ball goes where the stick points.
		return line.rotated(Vector3.UP, aim[2])
	intent.run = far > 1.9 and float(bot._skill.run) > 0.3
	if ball.global_position.y > 2.6 and ball.linear_velocity.y < 6.0:
		# Wait under it, a step behind.
		var land := at - line * 1.15
		return bot._toward(land) if _flat(land - here).length() > 0.35 else straight * 0.1
	if lined_up > 0.74 and far < 3.0:
		if far < REACH and bot._act_in <= 0.0 and bot._faces(straight, 0.6):
			_shoot(bot, intent, far, absf(goal.x - at.x))
		# Come at it so that the push goes along the line.
		return (straight * 0.75 + (straight - line) * 0.55 + line * 0.25).normalized()
	if far < 1.5 and bot._act_in <= 0.0 and lined_up > 0.1 and bot._faces(straight, 0.5) and _is_crowded(me, 2.0):
		# No time to line it up: get it away from them.
		_shoot(bot, intent, far, 9.0)
	bot._poke_in_passing()
	if lined_up > 0.15:
		return bot._toward(at - line * 1.75)
	# On the wrong side of it. Round, never through: that would be an own goal.
	var aside := line.cross(Vector3.UP)
	if aside.dot(here - at) < 0.0:
		aside = -aside
	if ParkMap.room(at + aside * 1.8) < 0.6:
		aside = -aside
	return bot._toward(at + aside * 1.75 - line * (0.9 if far < 2.4 else 0.2))


func _shoot(bot: Bot, intent: Intent, far: float, range_: float) -> void:
	var skill := bot._skill
	if randf() < float(skill.slip):
		bot._rest(0.7)
		return
	var style: Dictionary = bot._style
	var high := mode.ball.global_position.y > 1.5
	var free := not _is_crowded(bot.me, 3.2)
	var move := bot._weighted({
		&"kick": 3.0 + float(style.kick),
		&"fly": (1.0 + float(style.dropkick)) * (1.0 if range_ > 5.0 and far > 1.25 and not bot._tired else 0.0),
		&"punch": 1.0 + float(style.punch) * 0.4,
		&"headbutt": 4.0 if high else 0.5 + float(style.headbutt) * 0.5,
		&"haymaker": (0.6 + float(style.haymaker)) * (1.0 if free and mode.ball.linear_velocity.length() < 3.0 else 0.0),
	})
	match move:
		&"fly":
			intent.run = true
			bot._tap(&"kick", 0.08)
		&"haymaker":
			intent.run = false
			bot._tap(&"punch", randf_range(0.5, 0.75))
		_:
			intent.run = false
			bot._tap(move, 0.08)
	bot._rest(0.12)


func _is_crowded(me: Fighter, within: float) -> bool:
	for other in mode.game.living():
		if other.team != me.team and not other.is_limp() and _flat(other.center() - me.center()).length() < within:
			return true
	return false


## On the line, between the ball and the middle of the goal. Dives, blocks, and boots it clear.
func _keep(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	var ball := mode.ball
	var way := ParkMap.goal_way(me.team)
	var here := me.global_position
	var at := ball.global_position
	var speed := ball.linear_velocity
	var line := -way * (ParkMap.line - 0.75)
	var closing := -speed.x * way
	var gap := (at.x - line) * way
	var to_ball := _flat(at - here)
	if closing > 4.5 and gap > 0.0:
		var left := gap / closing
		var cross := at.z + speed.z * left
		if absf(cross) > ParkMap.side - 1.0:
			cross = signf(cross) * (ParkMap.side - 1.0) * 2.0 - cross
		if left < 0.55 + 0.7 * (1.0 - float(bot._skill.react)) and absf(cross) < ParkMap.wide + 0.5:
			cross = clampf(cross, -ParkMap.wide + 0.5, ParkMap.wide - 0.5)
			var off := cross - here.z
			if absf(off) > 0.75:
				intent.run = true
				var dash := Vector3((line - here.x) * 0.4, 0, off).normalized()
				if left < 0.5 and absf(off) > 1.1 and bot._act_in <= 0.0 and bot._faces(dash, 0.5) and me.is_grounded() and randf() < 0.25 + float(bot._skill.guard) * 0.3:
					# The dive.
					bot._tap(&"headbutt", 0.08)
					bot._rest(0.5)
				return dash
			if left < 0.45 and bot._act_in <= 0.0 and randf() < float(bot._skill.guard) * 0.35:
				bot._guard_until = bot._now + 0.35
			return to_ball.normalized() * 0.08
	var near := to_ball.length()
	# Loose near the goal: get rid of it. Not when that would mean kicking it into our own net.
	if gap < 5.2 and near < 4.2 and closing < 6.0 or gap < 3.0:
		return _attack(bot, intent)
	var spot := Vector3(line + way * clampf(gap * 0.12, 0.0, 1.4), 0, clampf(at.z * 0.42, -ParkMap.mouth + 0.3, ParkMap.mouth - 0.3))
	var off_spot := _flat(spot - here)
	bot._poke_in_passing()
	if off_spot.length() < 0.3:
		return to_ball.normalized() * 0.06
	intent.run = off_spot.length() > 2.5
	return (bot._toward(spot) if off_spot.length() > 1.0 else off_spot.normalized()) * clampf(off_spot.length() * 1.6, 0.25, 1.0)


## Somewhere useful: ahead of the ball for a rebound, or behind it in case it is lost.
func _support(bot: Bot, intent: Intent) -> Vector3:
	var me := bot.me
	var way := ParkMap.goal_way(me.team)
	var at := mode.ball.ahead(0.3)
	var here := me.global_position
	if _flat(at - here).length() < 2.8 and _flat(at - here).x * way > -0.2:
		return _attack(bot, intent)
	var forward := at.x * way > -2.0 and me.seat % 2 == 0
	var aside := -1.0 if at.z > 0.4 else 1.0 if at.z < -0.4 else (1.0 if me.seat % 2 else -1.0)
	var spot := Vector3(clampf(at.x + way * (4.2 if forward else -3.6), -8.6, 8.6), 0, clampf(aside * (2.4 if forward else 1.6), -4.4, 4.4))
	for mate in mode.side_members(me.team):
		var gap := _flat(spot - mate.global_position)
		if mate != me and gap.length() < 1.8:
			spot += (gap.normalized() if gap.length() > 0.1 else Vector3.FORWARD) * (1.8 - gap.length())
	var off := _flat(spot - here)
	bot._poke_in_passing()
	if off.length() < 0.5:
		return _flat(at - here).normalized() * 0.06
	intent.run = off.length() > 3.0
	return bot._toward(spot)


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0, vector.z)
