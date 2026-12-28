class_name Bot
extends RefCounted
## Plays one fighter by filling its Intent, the same way a controller does. It sees everything a
## little late, picks its own duel, and only knows about the floor what the arena tells it.

enum Goal { FIGHT, CARRY, WANDER, HIDE, GOOF, USE, ERRAND }

const NEAR := 1.6
const STALE := 9.0
## Out of breath below the first, ready again above the second.
const PUFFED := 24.0
const RESTED := 46.0
## No more than this many bots on one animal while there are plenty to go round.
const GANG := 2
## With this many others in arm's reach a fight has become a heap, and one of them backs out.
const HEAP := 3
const REACH := 2.5
## A thrown or drop-kicked animal needs this much floor to land on.
const TOSS := 6.0
## What a chance has to be worth before a bot bothers.
const TEMPTING := 0.32

var me: Fighter
var game: Match
var field: Field
var persona: StringName
var goal := Goal.FIGHT
var rival: Fighter
## The arena's offer this bot is working on.
var chance: StringName
## How often it has used each thing this round, for tests.
var used: Dictionary[StringName, int] = {}

var _style: Dictionary
var _skill: Dictionary
var _now := 0.0
var _think_in := 0.0
var _act_in := 0.0
var _goal_until := 0.0
var _spot := Vector3.INF
var _held_until: Dictionary[StringName, float] = {}
var _press_at: Array[Array] = []
var _rival_since := 0.0
var _bored_of: Fighter
var _bored_until := 0.0
var _stuck := 0.0
var _last_at := Vector3.ZERO
var _mash_in := 0.0
var _emote := 0
var _emote_until := 0.0
var _guard_until := 0.0
var _leaving_until := 0.0
var _swerve := 0.0
var _aim_off := 0.0
var _was_out := -99.0
# While a blow is on its way, keep facing the rival instead of circling.
var _commit_until := 0.0
# Where a jump across a gap is meant to land.
var _landing := Vector3.INF
# Searches of the whole floor, kept for a moment instead of repeated every tick.
var _drop := []
var _drop_until := -1.0
var _home := Vector3.INF
var _home_until := -1.0
var _carry_since := 0.0
var _was_carrying := false
var _tired := false
# Held up by a gap: how long, and the few steps back before running at it.
var _barred := 0.0
var _run_up_until := -1.0
var _charge_until := -1.0
var _pressed := false
## Height it last stood at.
var _ground := 0.0
var _chance_after := 0.0
var _mean_at := 0.0
## How cross it is with each of the others, by how much they have hurt it.
var _anger: Dictionary[Fighter, float] = {}
var _wish := {}
var _toys: ToySense


func _init(fighter: Fighter, in_game: Match, level: int) -> void:
	me = fighter
	game = in_game
	_skill = Persona.LEVELS[level]
	var others := game.bots.size()
	field = game.bots[0].field if others else Field.new(game)
	# Everybody gets a different character until they run out.
	var count := Persona.ORDER.size()
	persona = Persona.ORDER[randi() % count if others == 0 else (Persona.ORDER.find(game.bots[-1].persona) + 1) % count]
	_style = Persona.KINDS[persona]
	_toys = ToySense.new(self)
	Bus.charging.connect(_on_charging)
	Bus.hit.connect(_on_hit)
	Bus.swung.connect(_on_swung)
	Bus.fell_out.connect(_on_fell_out)


func begin_round() -> void:
	if game.bots[0] == self:
		field.begin_round()
	_now = 0.0
	goal = Goal.FIGHT
	rival = null
	_held_until.clear()
	_press_at.clear()
	_think_in = randf() * 0.3
	_act_in = randf_range(0.2, 0.9)
	_bored_of = null
	_guard_until = 0.0
	_leaving_until = 0.0
	_emote_until = 0.0
	_was_out = -99.0
	_commit_until = 0.0
	_was_carrying = false
	chance = &""
	used.clear()
	_pressed = false
	_chance_after = randf_range(1.0, 5.0)
	_mean_at = _skill.mean * randf_range(0.7, 1.3)
	for other: Fighter in _anger:
		# A grudge lasts into the next round.
		_anger[other] *= 0.5 if _style.grudge > 1.0 else 0.0
	_landing = Vector3.INF
	_drop_until = -1.0
	_home_until = -1.0
	_barred = 0.0
	_run_up_until = -1.0
	_charge_until = -1.0


## Put back into the round after a fall.
func back() -> void:
	goal = Goal.FIGHT
	rival = null
	_held_until.clear()
	_press_at.clear()
	_act_in = randf_range(0.2, 0.5)
	_guard_until = 0.0
	_leaving_until = 0.0
	_commit_until = 0.0
	_was_carrying = false
	_landing = Vector3.INF
	_drop_until = -1.0
	_home_until = -1.0


func think(delta: float) -> void:
	_now += delta
	if game.bots.filter(func(bot: Bot) -> bool: return not game.fallen.has(bot.me))[0] == self:
		field.advance(delta)
	var intent := me.intent
	Players.clear(intent)
	_act_in -= delta
	_think_in -= delta
	_tired = me.stamina < (RESTED if _tired else PUFFED)
	if game.is_over():
		_celebrate(intent)
		return
	match me.state:
		Fighter.State.KNOCKED_OUT, Fighter.State.HELD, Fighter.State.TUMBLING, Fighter.State.SNARED:
			_press_at.clear()
			_held_until.clear()
			_wriggle(intent, delta)
			return
		Fighter.State.HANGING:
			intent.grab = true
			intent.jump = fmod(_now, 0.7) > 0.45
			return
		Fighter.State.RECOVERING, Fighter.State.OUT:
			return
	if _think_in <= 0.0:
		_think_in = randf_range(0.16, 0.34)
		_choose()
	elif goal != Goal.CARRY and _carrying():
		goal = Goal.CARRY
	elif goal == Goal.CARRY and not _carrying():
		_choose()
	var way := _toys.way(intent)
	if game.clouds:
		way = game.clouds.steer(me, way, _skill.nous)
	if game.surprises:
		way = game.surprises.steer(me, way, _skill.nous)
	way = _keep_footing(way, intent, delta)
	intent.move = Vector2(way.x, way.z)
	# Running is for closing in, fleeing and leaping. A sprint everywhere leaves nothing to hit with.
	if _tired or me.stamina < 58.0 and goal != Goal.HIDE and _landing == Vector3.INF and _now > _charge_until:
		intent.run = false
	_work_buttons(intent)
	if game.surprises and fmod(_now, 0.42) < 0.1 and game.surprises.wants_to_hit(me):
		intent.punch = true
	if _now < _guard_until and me.is_grounded():
		intent.guard = true
		intent.run = false
	if _now < _emote_until and intent.move.length() < 0.1:
		intent.emote = _emote


# ---- What to do -------------------------------------------------------------------------

func _choose() -> void:
	_swerve = randf_range(-1.0, 1.0)
	if _carrying():
		goal = Goal.CARRY
		return
	_was_carrying = false
	if goal in [Goal.CARRY, Goal.ERRAND]:
		goal = Goal.FIGHT
	# The rules of the mode come before anybody's own plans.
	_wish = game.mode.wish(me)
	if _wish.has("spot"):
		goal = Goal.ERRAND
		_spot = _wish.spot
		return
	if goal == Goal.USE and _now < _goal_until:
		return
	for other: Fighter in _anger:
		_anger[other] *= 0.985 if _style.grudge > 1.0 else 0.9
	var before := rival
	rival = _wish.rival if _wish.has("rival") else _pick_rival()
	if rival != before:
		if before and _now - _rival_since > STALE:
			_bored_of = before
			_bored_until = _now + 7.0
		_rival_since = _now
	if rival == null:
		if _spy_chance():
			return
		goal = Goal.WANDER
		_spot = _quiet_spot()
		return
	if field.last_out > _was_out:
		_was_out = field.last_out
		if randf() < 0.25 + 0.6 * _style.goof and _distance(rival) > 3.0:
			_show_off(randf_range(0.9, 1.6))
			return
	if _now < _goal_until and goal != Goal.FIGHT:
		return
	goal = Goal.FIGHT
	if _spy_chance() or _frenzy():
		return
	if _near(me) >= HEAP and not _someone_leaves():
		goal = Goal.WANDER
		_goal_until = _now + randf_range(1.0, 1.8)
		_leaving_until = _goal_until
		_spot = _quiet_spot()
		return
	var far := _distance(rival)
	if _style.shy > 0.0 and not rival.is_limp() and far < 4.5 and randf() < (0.22 if me.stamina < 60.0 or _hunters() > 1 else 0.07):
		# Off it scampers. Whoever follows into a corner finds out that it kicks.
		goal = Goal.HIDE
		_goal_until = _now + randf_range(1.2, 2.6)
		_spot = _quiet_spot()
		me.skin.set_mood(&"scared", 1.6)
	elif randf() < 0.02 * _style.goof and far > 3.2:
		_show_off(randf_range(1.0, 2.2))
	elif randf() < 0.035 * _style.high and far > 3.0:
		var high := _high_ground()
		if high != Vector3.INF:
			goal = Goal.WANDER
			_goal_until = _now + randf_range(2.0, 4.0)
			_spot = high


func _pick_rival() -> Fighter:
	var claims: Dictionary[Fighter, int] = {}
	for bot in game.bots:
		if bot != self and bot.rival and not game.fallen.has(bot.me) and not bot.me.is_limp():
			claims[bot.rival] = claims.get(bot.rival, 0) + 1
	var best: Fighter
	var least := INF
	for other in game.living():
		if other == me or game.allies(me, other):
			continue
		var far := _distance(other)
		var rivals: int = claims.get(other, 0)
		var cost := far + rivals * 9.0
		if rivals >= GANG and game.living().size() > 4:
			cost += 14.0
		if not _frenzy():
			cost += maxi(0, _near(other) - 1) * 3.0
		if not other.is_bot:
			if _now < _skill.grace and not _frenzy():
				cost += 30.0
			if rivals >= _skill.crowd:
				cost += 25.0
			# Somebody should come and play with a person nobody has picked.
			if rivals == 0:
				cost -= minf(9.0, maxf(0.0, _now - 5.0) * 0.6)
		if other == rival:
			cost -= 2.0 - maxf(0.0, _now - _rival_since - STALE) * 0.8
		if other == _bored_of and _now < _bored_until:
			cost += 7.0
		if other.is_limp():
			cost -= 2.5 * _style.prey
		else:
			# Some go for whoever is already puffed.
			cost -= (100.0 - other.stamina) * 0.03 * _style.prey
		cost -= minf(_anger.get(other, 0.0) * 0.4, 8.0) * _style.grudge
		cost -= game.wins[other.seat] * _style.leader
		# Somebody coming straight at me wants an answer.
		for bot in game.bots:
			if bot.me == other and bot.rival == me and far < 5.0:
				cost -= 3.0
		cost += absf(other.center().y - me.center().y) * 1.5
		if cost < least:
			least = cost
			best = other
	# Everyone is busy: hang back and let them, for a while.
	if best and least > 14.0 and game.living().size() > 3 and _style.chase < 0.9 and not _frenzy():
		return null
	return best


## How many others stand within reach of this one, not counting me.
func _near(who: Fighter) -> int:
	var count := 0
	for other in game.living():
		if other != who and other != me and other.center().distance_to(who.center()) < REACH:
			count += 1
	return count


func _someone_leaves() -> bool:
	return game.bots.any(func(bot: Bot) -> bool: return bot != self and _now < bot._leaving_until and _distance(bot.me) < REACH * 1.6)


func _frenzy() -> bool:
	return game.sudden or game.living().size() == 2 and _now > 20.0 or game.people_left() == 0 and game.setup.people.size() > 0


func _hunters() -> int:
	return game.bots.reduce(func(sum: int, bot: Bot) -> int: return sum + int(bot.rival == me and bot.goal == Goal.FIGHT and not game.fallen.has(bot.me)), 0)


## Early in a round bots spar. Later they mean it.
func _means_it() -> bool:
	return _frenzy() or _now > _mean_at


func _show_off(seconds: float) -> void:
	goal = Goal.GOOF
	_goal_until = _now + seconds
	_emote = [2, 3, 1, 2].pick_random()
	_emote_until = _goal_until


# ---- What the place offers --------------------------------------------------------------

## Is there something about that beats plain fists? Better players see it sooner, tricksters always.
func _spy_chance() -> bool:
	if _now < _chance_after or randf() > 0.55 * _skill.nous * maxf(0.4, _style.gadget):
		return false
	var best: Chance
	var top := TEMPTING
	for offer in field.chances():
		var value := _value_of(offer)
		if value > top:
			top = value
			best = offer
	if best == null:
		return false
	goal = Goal.USE
	chance = best.id
	_pressed = false
	_goal_until = _now + 1.6 + _way_to(best) / 4.0
	return true


func _value_of(offer: Chance) -> float:
	if offer.move == &"trap" or _taken(offer.id) or offer.only.is_valid() and not offer.only.call(me):
		return 0.0
	var way := _way_to(offer)
	if way > 9.0:
		return 0.0
	var love: float = _style.props if offer.move == &"grab" else 1.0 if offer.move == &"go" else _style.gadget
	var value := (_good_in_itself(offer) + _victims(offer, minf(way / 4.8, 1.6))) * love
	# Not with somebody breathing down my neck, unless it is right here.
	if rival and _distance(rival) < 2.0 and not rival.is_limp():
		value -= 0.12 * way
	if offer.move == &"grab" and (rival == null or _distance(rival) < 2.4 or way > 5.0):
		return 0.0
	if offer.move == &"kick" or offer.move == &"stomp":
		value *= field.fresh(_kind(offer))
	return value - 0.045 * way


func _good_in_itself(offer: Chance) -> float:
	return offer.worth * (offer.suits.call(me.global_position) if offer.suits.is_valid() else 1.0)


## How many would be sorry, seen late and guessed ahead like everything else.
func _victims(offer: Chance, walk: float) -> float:
	var sum := 0.0
	var after := walk + offer.delay
	for other in game.living():
		if other == me or game.allies(me, other):
			continue
		var at: Vector3 = field.seen(other, _skill.react)
		var guess: Vector3 = at + _flat(other.velocity()).limit_length(5.0) * minf(after, 0.5) * _skill.lead
		guess.y = at.y - 0.75
		if offer.catches.is_valid():
			sum += offer.catches.call(guess, after)
		elif offer.stand == Vector3.INF and guess.distance_to(me.global_position) < 2.2 and other.is_grounded():
			sum += 0.6
	return minf(sum, 2.2)


func _way_to(offer: Chance) -> float:
	return 0.0 if offer.stand == Vector3.INF else offer.stand.distance_to(me.global_position)


func _taken(id: StringName) -> bool:
	return game.bots.any(func(bot: Bot) -> bool: return bot != self and bot.goal == Goal.USE and bot.chance == id and not game.fallen.has(bot.me))


func _use_way(intent: Intent) -> Vector3:
	var offer := field.chance(chance)
	if _pressed:
		# In the air above a rune, or watching what the kick did.
		if _now > _goal_until or offer == null and me.is_grounded():
			_done_using()
		return _flat(offer.stand - me.global_position).limit_length(0.8) if offer and offer.stand != Vector3.INF and offer.move == &"stomp" else Vector3.ZERO
	if offer == null or _now > _goal_until:
		_done_using()
		return Vector3.ZERO
	var gap := Vector3.ZERO if offer.stand == Vector3.INF else offer.stand - me.global_position
	if _flat(gap).length() > (0.9 if offer.move == &"grab" else 0.45) or absf(gap.y) > 1.0:
		intent.run = gap.length() > 2.5
		return _toward(offer.stand)
	if offer.move == &"go":
		_count_use(offer)
		_done_using()
		goal = Goal.WANDER
		_goal_until = _now + 1.4
		_spot = offer.stand
		return Vector3.ZERO
	# Here. Wait for somebody to step into it; a beginner just hits it.
	var worth_it := offer.move == &"grab" or _good_in_itself(offer) > 0.24 or _victims(offer, 0.12) > 0.3
	var facing := _flat(offer.aim - me.global_position).normalized() if offer.aim != Vector3.INF and offer.move != &"stomp" else me.forward()
	if not worth_it and randf() > (1.0 - _skill.nous) * 0.05:
		return facing * (0.0 if _faces(facing, 0.3) else 0.25)
	if not _faces(facing, 0.35):
		return facing * 0.3
	_pressed = true
	_count_use(offer)
	match offer.move:
		&"stomp":
			_tap(&"jump", 0.24)
			_goal_until = _now + 1.0
		&"rescue":
			# Up, and pull them down on the way.
			_tap(&"jump", 0.2)
			_tap(&"grab", 0.1, 0.16)
			_goal_until = _now + 0.8
		&"grab":
			_tap(&"grab", 0.9)
			_goal_until = _now + 0.7
		_:
			_tap(offer.move, 0.08)
			_goal_until = _now + 0.45
	_rest(0.35)
	return facing * 0.3


func _count_use(offer: Chance) -> void:
	var kind := _kind(offer)
	field.pulled(kind)
	used[kind] = used.get(kind, 0) + 1


func _kind(offer: Chance) -> StringName:
	return StringName(String(offer.id).rstrip("-_0123456789"))


func _done_using() -> void:
	goal = Goal.FIGHT
	chance = &""
	_goal_until = 0.0
	_chance_after = _now + randf_range(1.5, 4.0) / maxf(0.3, _style.gadget * _skill.nous)


# ---- Where to go ------------------------------------------------------------------------

func _wanted_way(intent: Intent) -> Vector3:
	match goal:
		Goal.GOOF:
			return Vector3.ZERO
		Goal.CARRY:
			return _carry_way(intent)
		Goal.WANDER, Goal.HIDE:
			if _spot == Vector3.INF or _flat(_spot - me.global_position).length() < 0.8:
				if goal == Goal.HIDE:
					_guard_until = maxf(_guard_until, _now + 0.2)
				_poke_whoever_is_close()
				return Vector3.ZERO
			intent.run = goal == Goal.HIDE or _flat(_spot - me.global_position).length() > 4.0
			_poke_whoever_is_close()
			return _toward(_spot) * 0.9
		Goal.USE:
			return _use_way(intent)
		Goal.ERRAND:
			return _errand_way(intent)
	return _fight_way(intent)


func _errand_way(intent: Intent) -> Vector3:
	# A mode that wants the wheel every tick.
	if _wish.has("steer"):
		return _wish.steer.call(self, intent)
	var gap := _flat(_spot - me.global_position).length()
	intent.run = _wish.get("run", gap > 3.0)
	if gap > float(_wish.get("near", 0.7)):
		_poke_in_passing()
		return _toward(_spot)
	var toward: Vector3 = _wish.get("toward", Vector3.ZERO)
	if _wish.has("press") and _act_in <= 0.0 and (toward == Vector3.ZERO or _faces(toward, 0.4)):
		_tap(_wish.press, 0.08)
		_rest(0.2)
	return toward * 0.5


## Somebody in the way on an errand gets a quick one.
func _poke_in_passing() -> void:
	if _act_in > 0.0:
		return
	for other in game.living():
		if other != me and not other.is_limp() and not game.allies(me, other) and me.center().distance_to(other.center()) < 1.3 and _faces(_flat(other.center() - me.center()).normalized(), 0.6):
			_tap([&"punch", &"kick", &"headbutt"].pick_random(), 0.08)
			_rest(0.5)
			return


func _fight_way(intent: Intent) -> Vector3:
	if rival == null:
		return Vector3.ZERO
	# Seen late, but like a person it guesses where the rival is heading.
	var at: Vector3 = field.seen(rival, _skill.react) + _flat(rival.velocity()).limit_length(5.0) * _skill.react * _skill.lead
	var gap := _flat(at - me.center())
	var far := gap.length()
	var straight := gap / maxf(far, 0.01)
	var level := absf(at.y - me.center().y) < 1.2
	if _now < _commit_until:
		return straight.rotated(Vector3.UP, _aim_off) * (0.85 if far > 0.95 else 0.4)
	if not level or far > 5.0:
		intent.run = _skill.run > 0.5 and far > 3.0
		return _toward(at)
	if _tired and far < 3.4 and not rival.is_limp():
		# Get the breath back at arm's length, still facing the rival.
		_guard_until = 0.0
		var aside := straight.cross(Vector3.UP) * (1.0 if _swerve > 0.0 else -1.0)
		return aside * 0.45 - straight * clampf((2.7 - far) * 0.7, -0.2, 0.7)
	if far > NEAR:
		intent.run = far > 4.2 and _skill.run > 0.3
		_approach(far, straight, intent)
		# Come in on a curve now and then instead of on rails.
		return (straight + straight.cross(Vector3.UP) * _swerve * 0.35 * clampf(far - 1.5, 0.0, 1.0)).normalized()
	_strike(far, straight)
	if _act_in > 0.25:
		# Between blows: give ground and circle, do not stand nose to nose.
		var side := straight.cross(Vector3.UP) * signf(_swerve)
		return (side * 0.6 - straight * clampf((1.3 - far) * 3.0, -0.5, 0.8)).limit_length(0.75)
	return straight.rotated(Vector3.UP, _aim_off) * 0.8


func _carry_way(intent: Intent) -> Vector3:
	intent.grab = true
	if not _was_carrying:
		_was_carrying = true
		_carry_since = _now
	var ready := _now - _carry_since > 0.62
	if not me.holding() is Fighter:
		var errand := game.mode.haul(self, intent)
		return errand if errand != Vector3.INF else _hurl_way(ready)
	if _now > _drop_until:
		_drop = field.nearest_drop(me.global_position) + field.widest(me.global_position, TOSS)
		_drop_until = _now + 0.12
	var way: Vector3 = _drop[0]
	var room: float = _drop[1]
	var trap := _trap_near() if _means_it() else Vector3.INF
	if trap != Vector3.INF:
		# Something nasty is closer than the edge.
		way = _flat(trap - me.global_position).normalized()
		room = maxf(0.0, _flat(trap - me.global_position).length() - 1.4)
	if not _means_it():
		# Still sparring: a toss to where there is plenty of floor. None of that here: just let go.
		way = _drop[2]
		if ready and _drop[3] < TOSS:
			intent.grab = false
			_rest(0.4)
			return Vector3.ZERO
	elif room > 2.6 and _now - _carry_since < 2.1:
		return way
	# Close enough: a short swing makes the throw carry further, then let fly over the edge.
	intent.run = ready and _style.grab > 1.8
	var swung := 0.3 if intent.run else 0.0
	if ready and _now - _carry_since > 0.62 + swung and _faces(way, 0.35):
		_tap(&"punch", 0.08)
		_rest(0.3)
	# At the rim, only turn: do not carry both of us over.
	return way * (0.3 if room < 1.6 else 0.8)


## A lit grate, a falling hammer, a star: a place to throw somebody.
func _trap_near() -> Vector3:
	var least := minf(4.2, float(_drop[1]) + 0.5)
	var best := Vector3.INF
	for offer in field.chances():
		if offer.move == &"trap" and randf() < _skill.nous:
			var far := _flat(offer.stand - me.global_position).length()
			if far < least and far > 1.0:
				least = far
				best = offer.stand
	return best


## Something loose in the paws goes at the rival's head.
func _hurl_way(ready: bool) -> Vector3:
	if rival == null:
		return Vector3.ZERO
	var gap := _flat(field.seen(rival, _skill.react) - me.center())
	var way := gap.normalized()
	var fair := _means_it() or field.room(rival.global_position, way, 4.2) >= 4.2
	if ready and fair and gap.length() < 5.5 and _faces(way, 0.25) or _now - _carry_since > 4.0:
		_tap(&"punch", 0.08)
		_rest(0.3)
	return way * (0.3 if gap.length() < 2.5 else 0.9)


func _faces(way: Vector3, within: float) -> bool:
	return absf(angle_difference(me.facing, atan2(way.x, way.z))) < within


func _toward(to: Vector3) -> Vector3:
	var step := game.arena.path_step(me.global_position, to - Vector3.UP * 0.8 if to.y > me.global_position.y + 0.6 and rival and goal == Goal.FIGHT else to)
	var way := _flat(step - me.global_position)
	# The next point is up on a ledge: hop, and hold on.
	if step.y > me.global_position.y + 0.55 and way.length() < 2.0 and _stuck > 0.12:
		_tap(&"jump", 0.2)
		_held_until[&"grab"] = _now + 0.6
	return way.normalized() if way.length() > 0.15 else Vector3.ZERO


func _quiet_spot() -> Vector3:
	var others := game.living()
	return field.best_spot(func(spot: Vector3) -> float:
		var close := 99.0
		for other in others:
			if other != me:
				close = minf(close, _flat(other.global_position - spot).length())
		return minf(close, 7.0) - _flat(spot - me.global_position).length() * 0.45 + (2.0 * _style.high if field.is_high(spot) else 0.0) + randf())


func _high_ground() -> Vector3:
	var spot := field.best_spot(func(at: Vector3) -> float:
		return (20.0 if field.is_high(at) else 0.0) - _flat(at - me.global_position).length() + randf() * 2.0)
	return spot if spot != Vector3.INF and field.is_high(spot) else Vector3.INF


## The last word on movement: never walk off, get out of the way of trouble, get unstuck.
func _keep_footing(way: Vector3, intent: Intent, delta: float) -> Vector3:
	var at := me.global_position
	var arena := game.arena
	if not me.is_grounded():
		if _landing != Vector3.INF and me.velocity().y > -7.0:
			return _flat(_landing - at).limit_length(1.0)
		return _fly(at, way, intent)
	_ground = at.y
	if _landing != Vector3.INF and _now > _held_until.get(&"jump", 0.0):
		_landing = Vector3.INF
	if not arena.is_safe(at, 0.9):
		# This very spot is about to go, or the bell is coming through.
		_press_at.clear()
		intent.run = true
		_guard_until = 0.0
		var home := _refuge(at)
		return _flat(home - at).normalized() if home != Vector3.INF else way
	if way.length() < 0.05:
		_stuck = 0.0
		_last_at = at
		# Sliding toward the rim after a push: dig in.
		var drift := _flat(me.velocity())
		return -drift.normalized() * 0.8 if drift.length() > 1.5 and not arena.is_safe(at + drift * 0.45, 0.5) else way
	if _now < _run_up_until:
		way = -way
	elif _now < _charge_until:
		intent.run = true
	var moved := _flat(at - _last_at).length()
	_last_at = at
	_stuck = _stuck + delta if moved < 0.9 * delta else maxf(0.0, _stuck - delta * 2.0)
	var look := 0.75 + _flat(me.velocity()).length() * 0.2
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3]:
		var try := way.rotated(Vector3.UP, turn if _swerve > 0.0 else -turn)
		if arena.is_safe(at + try.normalized() * look, 0.8) and arena.is_safe(at + try.normalized() * 0.5, 0.8):
			if _stuck > 0.45 and field.room(at, try.normalized(), 2.6) >= 2.6:
				_tap(&"jump", 0.2)
				_held_until[&"grab"] = _now + 0.4
				_stuck = 0.0
			return try
		if turn == 0.0 and _can_leap(at, way):
			intent.run = true
			_tap(&"jump", 0.25)
			_held_until[&"grab"] = _now + 0.7
			return way
		if turn == 0.0 and _now > _charge_until and not _tired:
			_barred += delta
			if _barred > 0.5 and _gap_ahead(at, way.normalized()):
				_barred = 0.0
				_run_up_until = _now + 0.8
				_charge_until = _now + 2.2
				return -way if arena.is_safe(at - way.normalized() * look, 0.8) else Vector3.ZERO
	return Vector3.ZERO


## In the air: look where this jump comes down, and pull back if that is nowhere.
func _fly(at: Vector3, way: Vector3, intent: Intent) -> Vector3:
	var arena := game.arena
	var flow := me.velocity()
	var time := (flow.y + sqrt(maxf(0.0, flow.y * flow.y + 2.0 * Tuning.GRAVITY * (at.y - _ground)))) / Tuning.GRAVITY
	var down := at + _flat(flow) * clampf(time, 0.05, 1.3)
	if arena.is_safe(at, 0.2):
		if arena.is_safe(down, 0.3) and arena.is_safe(down + _flat(flow).limit_length(0.5), 0.3):
			_swoop(at)
			return way if arena.is_safe(down + way * 0.7, 0.3) else Vector3.ZERO
	else:
		# Out over the edge: reach for the ledge as well.
		intent.grab = true
		intent.jump = flow.y < 0.0
	var home := _refuge(at)
	return _flat(home - at).normalized() if home != Vector3.INF else way


## Up above somebody, on an updraft or a lucky throw: come down feet first.
func _swoop(at: Vector3) -> void:
	if rival == null or rival.is_limp() or me.velocity().y > 1.5 or randf() > 0.12 * _style.dropkick * _skill.nous:
		return
	var gap := field.seen(rival, _skill.react) - at
	if gap.y < -0.2 and _flat(gap).length() < 2.4 and _faces(_flat(gap).normalized(), 0.4):
		_tap(&"kick", 0.08)


## Is there floor to land on beyond the hole in front?
func _gap_ahead(at: Vector3, way: Vector3) -> bool:
	for reach: float in [2.0, 2.8, 3.6, 4.4]:
		if game.arena.is_safe(at + way * reach, 1.5):
			return true
	return false


## The nearest floor that will still be there in a moment.
func _refuge(at: Vector3) -> Vector3:
	if _now > _home_until:
		_home = field.best_spot(func(spot: Vector3) -> float: return -spot.distance_to(at))
		_home_until = _now + 0.15
	return _home


func _can_leap(at: Vector3, way: Vector3) -> bool:
	if _flat(me.velocity()).length() < 3.5 or _flat(me.velocity()).normalized().dot(way.normalized()) < 0.9:
		return false
	for jump: float in [2.4, 3.0, 3.5]:
		if game.arena.is_safe(at + way.normalized() * jump, 1.5) and game.arena.is_safe(at + way.normalized() * (jump + 0.6), 1.5):
			_landing = at + way.normalized() * (jump + 0.5)
			return true
	return false


# ---- What to press ----------------------------------------------------------------------

## Medium range: a flying kick, a charged punch, or nothing yet.
func _approach(far: float, straight: Vector3, _intent: Intent) -> void:
	if _act_in > 0.0 or not me.is_grounded() or not _means_it() and field.room(rival.global_position, straight, TOSS) < TOSS:
		return
	if far < 3.4 and far > 2.2 and randf() < 0.012 * _style.dropkick and _landing_is_safe(straight, 3.2) and me.stamina > 45.0:
		_tap(&"jump", 0.1)
		_tap(&"kick", 0.08, 0.17)
		_commit(0.6)
		_rest(0.7)
	elif far < 3.8 and randf() < 0.009 * _style.haymaker * (3.0 if rival.state == Fighter.State.RECOVERING else 1.0):
		_tap(&"punch", randf_range(0.45, 0.75))
		_commit(1.0)
		_rest(0.9)


func _strike(far: float, straight: Vector3) -> void:
	if _act_in > 0.0:
		return
	_aim_off = randfn(0.0, _skill.aim)
	if rival.is_limp():
		if not _means_it() and not rival.is_bot and _skill.react > 0.3:
			# Gentle bots let a person get up.
			_show_off(0.8)
			return
		if far < 1.35:
			_tap(&"grab", 1.2)
			_commit(0.3)
			_rest(0.6)
		return
	if randf() < _skill.slip:
		# A fluffed attack: swing at air, or hop for no reason.
		_tap([&"punch", &"jump", &"kick"].pick_random(), 0.08)
		_rest(1.0)
		return
	var room := field.room(rival.global_position, straight, TOSS)
	var rim := room < 3.0
	# The big shoves wait until there is floor behind the rival, or until it is time to be rid of it.
	var shove := 1.0 if _means_it() or room >= TOSS else 0.15
	if rim and not _means_it():
		# Do not shove somebody off in the opening seconds. Step around instead.
		_act_in = 0.35
		_swerve = signf(_swerve) if _swerve else 1.0
		return
	var safe := _landing_is_safe(straight, 1.6)
	var options := {
		&"punch": _style.punch,
		&"kick": _style.kick * shove * (3.0 if rim else 1.0) * (1.0 if safe else 0.2),
		&"headbutt": _style.headbutt * shove * (2.0 if rim else 1.0) * (1.0 if safe else 0.3),
		# Beat them silly first, haul them off after. Grabbing somebody awake is a gamble.
		&"grab": _style.grab * (0.6 if rim else 0.3),
		&"guard": _style.guard * (0.3 if rim else 0.7),
	}
	match _weighted(options):
		&"punch":
			# One, two, and sometimes three.
			var blows := randi_range(1, 3)
			for blow in blows:
				_tap(&"punch", 0.07, blow * randf_range(_skill.combo.x, _skill.combo.y))
			_commit(0.4 * blows)
			_rest(0.38 * blows)
		&"kick":
			_tap(&"kick", 0.08)
			_commit(0.3)
			_rest(0.42)
		&"headbutt":
			_tap(&"headbutt", 0.08)
			_commit(0.3)
			_rest(0.42)
		&"grab":
			_tap(&"grab", 1.4)
			_commit(0.3)
			_rest(0.42)
		&"guard":
			_guard_until = _now + randf_range(0.35, 0.9)
			_rest(0.5)


func _poke_whoever_is_close() -> void:
	if _act_in > 0.0:
		return
	for other in game.living():
		if other != me and not game.allies(me, other) and me.center().distance_to(field.seen(other, _skill.react)) < NEAR:
			rival = other
			goal = Goal.FIGHT
			_goal_until = 0.0
			return


func _wriggle(intent: Intent, delta: float) -> void:
	_mash_in -= delta
	if _mash_in <= 0.0:
		_mash_in = 1.0 / _skill.mash * randf_range(0.7, 1.4)
	intent.jump = _mash_in < 0.05
	# Flying but awake: any of the fighting buttons takes over in the air.
	intent.guard = me.state == Fighter.State.TUMBLING and _mash_in < 0.05
	intent.move = Vector2(sin(_now * 9.0), cos(_now * 7.0)) * 0.6


func _celebrate(intent: Intent) -> void:
	if not me.is_limp() and me.is_grounded():
		intent.emote = 2 if me.seat % 2 == 0 else 3


func _tap(button: StringName, hold: float, delay := 0.0) -> void:
	_press_at.append([_now + delay, button, hold])


func _work_buttons(intent: Intent) -> void:
	for press in _press_at.duplicate():
		if _now >= press[0]:
			_held_until[press[1]] = _now + press[2]
			_press_at.erase(press)
	for button in _held_until:
		if _now < _held_until[button]:
			intent.set(button, true)


func _commit(seconds: float) -> void:
	_commit_until = _now + seconds


func _rest(extra: float) -> void:
	_act_in = extra + randf_range(_skill.wait.x, _skill.wait.y) * (0.6 if _frenzy() else 1.0)
	# Two bots go at it hammer and tongs. A person gets the gaps their level promises.
	if rival and rival.is_bot:
		_act_in *= 0.6


## A long wind-up next to me: brace, step out, or get in first.
func _on_charging(fighter: Fighter, _full: bool) -> void:
	if fighter == me or not _sees(fighter, 3.6) or randf() > _skill.guard:
		return
	if randf() < 0.35 + 0.2 * _style.guard:
		_guard_until = _now + _skill.react + randf_range(0.5, 0.9)
	elif _act_in < 0.4:
		_tap(&"kick", 0.08, _skill.react)


## The first blow of a string is too fast to see; the second is not.
func _on_hit(target: Fighter, by: Fighter, _move: StringName, _power: float, _point: Vector3, _direction: Vector3) -> void:
	if target != me or by == null:
		return
	_press_at.clear()
	_commit_until = 0.0
	if randf() < _skill.guard * 0.5 * (1.0 + _style.guard):
		_guard_until = _now + _skill.react + randf_range(0.25, 0.5)
	_anger[by] = _anger.get(by, 0.0) + _power
	if goal == Goal.USE and _pressed:
		return
	# Hit back, unless there is a queue for that one already.
	if by != rival and randf() < 0.6 and not game.allies(me, by) and (_style.grudge > 1.0 or _claims_on(by) < GANG):
		rival = by
		_rival_since = _now
		goal = Goal.FIGHT
		_goal_until = 0.0


## Rubbing it in is a matter of character.
func _on_fell_out(fighter: Fighter, by: Fighter) -> void:
	_anger.erase(fighter)
	if by == me and fighter != me and not _carrying() and me.in_control() and randf() < _style.taunt and (rival == null or _distance(rival) > 2.6):
		_show_off(randf_range(0.7, 1.2))
		_emote = 3
		me.skin.set_mood(&"smug", 2.0)


func _claims_on(fighter: Fighter) -> int:
	return game.bots.reduce(func(sum: int, bot: Bot) -> int: return sum + int(bot != self and bot.rival == fighter and not game.fallen.has(bot.me)), 0)


func _on_swung(fighter: Fighter, move: StringName) -> void:
	if fighter == me or move not in [&"dropkick", &"haymaker", &"dash"] or not _sees(fighter, 4.0):
		return
	if randf() < _skill.guard * 0.6 and me.is_grounded():
		if randf() < 0.5:
			_guard_until = _now + 0.4
		else:
			_tap(&"jump", 0.12, _skill.react * 0.4)


# ---- Small helpers ----------------------------------------------------------------------

func _carrying() -> bool:
	return me.holding() != null


func _sees(fighter: Fighter, within: float) -> bool:
	if game.fallen.has(me) or game.fallen.has(fighter) or game.allies(me, fighter):
		return false
	var to := _flat(me.center() - fighter.center())
	return to.length() < within and absf(angle_difference(fighter.facing, atan2(to.x, to.z))) < 0.9


func _landing_is_safe(way: Vector3, reach: float) -> bool:
	return field.room(me.global_position, way, reach + 0.6) >= reach


func _distance(other: Fighter) -> float:
	return me.center().distance_to(field.seen(other, _skill.react))


func _weighted(options: Dictionary) -> StringName:
	var total := 0.0
	for weight: float in options.values():
		total += weight
	var roll := randf() * total
	for option: StringName in options:
		roll -= options[option]
		if roll <= 0.0:
			return option
	return options.keys()[0]


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0, vector.z)
