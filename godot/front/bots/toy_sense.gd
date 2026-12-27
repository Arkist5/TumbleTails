class_name ToySense
extends RefCounted
## What a bot thinks about toys: which one to fetch, how to use the one in its paw, and when to get
## out from under somebody else's. Everything else it does the way bot.gd says.

## How far a bot goes out of its way for a toy.
const TEMPTED := 7.5
## The distance each toy is good at: nearest, best, furthest.
const REACH := {
	mallet = Vector3(0.8, 1.6, 2.05), glove = Vector3(1.5, 3.2, 4.6), wand = Vector3(1.4, 2.8, 4.6),
	umbrella = Vector3(0.7, 1.3, 1.9), chicken = Vector3(0.5, 1.1, 1.5), pie = Vector3(1.6, 3.4, 6.0),
	cushion = Vector3(1.8, 3.2, 5.0), magnet = Vector3(1.2, 3.6, 6.2), rocket = Vector3(2.4, 5.0, 9.0),
	freezer = Vector3(1.2, 3.4, 6.5), bowl = Vector3(1.2, 3.6, 7.0),
}

## Weak, because the bot holds this one: two strong ends would keep both alive for good.
var _bot_ref: WeakRef
var _bot: Bot:
	get:
		return _bot_ref.get_ref()
var _me: Fighter
var _now := 0.0
var _want: Toy
var _look_in := 0.0
var _passed_on: Array[int] = []
var _use_at := 0.0
var _had: Toy
var _hold_until := -1.0
var _throw_at := -1.0
var _run_from := Vector3.ZERO
var _run_at := -1.0
var _run_until := -1.0
var _back_off_until := -1.0


func _init(bot: Bot) -> void:
	_bot_ref = weakref(bot)
	_me = bot.me
	Bus.swung.connect(_on_swung)
	Bus.arena_moment.connect(_on_moment)


## The way to go this tick, buttons included.
func way(intent: Intent) -> Vector3:
	var delta := _bot._now - _now
	_now = _bot._now
	if delta < 0.0:
		_forget_round()
		delta = 0.0
	var out := _idea(intent, delta)
	if out == Vector3.INF:
		out = _bot._wanted_way(intent)
	return _round_cushions(out)


func _forget_round() -> void:
	_want = null
	_had = null
	_passed_on.clear()
	_run_until = -1.0
	_back_off_until = -1.0
	_look_in = 0.0


func _idea(intent: Intent, delta: float) -> Vector3:
	if _now > _run_at and _now < _run_until:
		intent.run = true
		return _run_from
	if _me.hand.creamed > 0.0:
		# Wipe, wipe, wipe.
		intent.punch = fmod(_now * _bot._skill.mash * 0.7, 1.0) < 0.3
	if _bot._carrying() or _bot.game.phase != Match.Phase.FIGHT:
		return Vector3.INF
	var toy := _me.hand.toy
	if toy != _had:
		_had = toy
		_hold_until = -1.0
		_throw_at = -1.0
		_use_at = _now + randf_range(0.25, 0.5) + _bot._skill.react
	if toy == null:
		return _fetch(intent, delta)
	var out := _play(toy, intent)
	# With a crown to keep, a bomb to pass on or a lever to pull, a toy is used in passing and decides nothing.
	return Vector3.INF if _on_errand() and not intent.punch and not toy.busy and _throw_at < 0.0 else out


func _on_errand() -> bool:
	return _bot.goal in [Bot.Goal.ERRAND, Bot.Goal.USE]


# ---- Getting one ------------------------------------------------------------------------

func _fetch(intent: Intent, delta: float) -> Vector3:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = randf_range(0.3, 0.5)
		_want = _tempting()
	if not is_instance_valid(_want) or not _want.is_free():
		return Vector3.INF
	var at := _want.global_position
	var gap := Bot._flat(at - _me.global_position)
	if gap.length() < 1.15 and at.y - _me.global_position.y < ToyTuning.REACH_UP:
		intent.grab = fmod(_now, 0.36) < 0.12
		return gap.normalized() * 0.5
	if gap.length() < 0.6:
		# Under it, paws up, not wandering off.
		return Vector3.ZERO
	intent.run = gap.length() > 2.4
	return _bot._toward(Vector3(at.x, _floor_under(at), at.z))


func _floor_under(at: Vector3) -> float:
	var hit := _me.driver.look(at + Vector3.UP * 0.3, at + Vector3.DOWN * 12.0)
	return hit.position.y if hit else at.y


## The nearest toy worth the trip. Not everybody goes for the same one, and people get first pick
## from gentle bots.
func _tempting() -> Toy:
	var best: Toy
	var least := TEMPTED * (0.4 if _on_errand() else 1.0)
	for toy in Toy.all:
		if not toy.is_free() or toy.where == Toy.Where.LOOSE and toy.linear_velocity.length() > 6.0:
			continue
		var at := toy.global_position
		at.y = _floor_under(at)
		var far := Bot._flat(at - _me.global_position).length() + absf(at.y - _me.global_position.y) * 1.5
		if far >= least or _passed_on.has(toy.get_instance_id()):
			continue
		if toy != _want and randf() < 0.12:
			_passed_on.append(toy.get_instance_id())
			continue
		if not _bot.game.arena.is_safe(at + Vector3.UP * 0.05, 1.0) or _is_taken_care_of(at, far):
			continue
		least = far
		best = toy
	return best


func _is_taken_care_of(at: Vector3, far: float) -> bool:
	var closer := 0
	for other in _bot.game.living():
		if other == _me or other.is_limp() or other.hand.toy:
			continue
		var theirs := Bot._flat(other.global_position - at).length()
		if theirs > far:
			continue
		closer += 1
		if not other.is_bot and theirs < 4.0 and randf() > _bot._skill.guard:
			return true
	return closer >= 2


# ---- Using it ---------------------------------------------------------------------------

func _play(toy: Toy, intent: Intent) -> Vector3:
	if toy.kind == &"skates":
		# On wheels a bot fights as it always does, only sooner.
		return Vector3.INF
	if toy.kind == &"rocket" and not toy.busy and not _me.is_grounded() and _me.velocity().y < -4.0:
		intent.punch = true
		return Vector3.INF
	if toy.kind == &"umbrella" and not _me.is_grounded() and _me.velocity().y < -1.5:
		intent.punch = true
		return Vector3.INF
	var other := _target()
	if other == null:
		return Vector3.INF
	var at: Vector3 = _bot.field.seen(other, _bot._skill.react) + Bot._flat(other.velocity()).limit_length(5.0) * _bot._skill.react * _bot._skill.lead
	var gap := Bot._flat(at - _me.center())
	var far := gap.length()
	var straight := gap / maxf(far, 0.01)
	if toy.busy:
		return _keep_at_it(toy, intent, far, straight)
	if _throw_at > 0.0:
		# Grab first, then punch: away it goes.
		intent.grab = true
		intent.punch = _now > _throw_at + 0.08
		return straight * 0.4
	if absf(at.y - _me.center().y) > 1.1:
		return Vector3.INF
	if other.is_limp() and toy.kind != &"mallet":
		# Somebody lying there is worth more than any toy.
		return Vector3.INF
	var reach: Vector3 = REACH[toy.kind]
	if toy.left < 1.7 and toy.kind in [&"mallet", &"chicken", &"umbrella"] and far > reach.z and far < 5.5 and _bot._faces(straight, 0.3):
		_throw_at = _now
		return straight * 0.4
	if other.hand.trap:
		return _bat(intent, far, straight, other)
	if _now > _use_at and far > reach.x and far < reach.z and _bot._faces(straight, _steady(toy.kind)) and _is_fair(other, straight) and _is_wise(toy, straight, far):
		intent.punch = true
		_hold_until = _now + (randf_range(0.5, 1.1) if toy.kind == &"umbrella" else 0.05)
		_use_at = _now + _pause(toy)
		return straight * 0.6
	return _get_in_range(intent, far, straight, reach, toy)


func _target() -> Fighter:
	var other := _bot.rival
	if other and not _bot.game.fallen.has(other) and other.state != Fighter.State.OUT:
		return other
	var least := 6.0
	other = null
	for each in _bot.game.living():
		if each != _me and not _bot.game.allies(_me, each) and _bot._distance(each) < least:
			least = _bot._distance(each)
			other = each
	return other


## Longer between uses for gentle bots. Slaps come in strings.
func _pause(toy: Toy) -> float:
	if toy.kind == &"chicken":
		return randf_range(0.16, 0.24) if randf() < 0.85 else randf_range(0.5, 1.0)
	var wait: Vector2 = _bot._skill.wait
	return 0.75 + randf_range(wait.x, wait.y) * (1.4 if toy.kind == &"mallet" else 1.0)


func _steady(kind: StringName) -> float:
	return (0.12 if kind in [&"glove", &"pie", &"wand", &"freezer", &"bowl", &"rocket"] else 0.35) + _bot._skill.aim * 0.4


## In the opening seconds bots do not send anybody over the edge.
func _is_fair(other: Fighter, straight: Vector3) -> bool:
	return _bot._means_it() or _bot.field.room(other.global_position, straight, 3.6) > 3.0


## A rocket needs a run-up with a floor under it. Falling off a rocket is what people are for.
func _is_wise(toy: Toy, straight: Vector3, far: float) -> bool:
	return toy.kind != &"rocket" or _bot.field.room(_me.global_position, straight, far + 1.5) > far


func _keep_at_it(toy: Toy, intent: Intent, far: float, straight: Vector3) -> Vector3:
	match toy.kind:
		&"chicken":
			intent.punch = fmod(_now, 0.2) < 0.09
			return straight * (1.0 if far > 0.9 else 0.3)
		&"umbrella":
			intent.punch = _now < _hold_until or not _me.is_grounded()
			return straight * (0.9 if far > 1.1 else 0.2)
		&"mallet":
			return straight * (1.0 if far > 1.3 else 0.2)
		&"magnet":
			# Reel them in, then let them have it.
			intent.punch = far > 1.7
			return straight * 0.3
		&"rocket":
			var ahead := _me.forward()
			var room: float = _bot.field.room(_me.global_position, ahead, 4.0)
			var wall := _me.driver.look(_me.center(), _me.center() + ahead * 3.2, Layers.WORLD)
			if toy.clock > ToyTuning.ROCKET.load + 0.25:
				intent.punch = (room < 3.0 or not wall.is_empty()) and fmod(_now, 0.2) < 0.1
			return straight
		&"cushion":
			_back_off_until = _now + 1.2
			return Vector3.ZERO
	return straight * 0.25


## Keep the distance the toy likes, coming in on a curve.
func _get_in_range(intent: Intent, far: float, straight: Vector3, reach: Vector3, toy: Toy) -> Vector3:
	var side := straight.cross(Vector3.UP) * (1.0 if _bot._swerve > 0.0 else -1.0)
	if _now < _back_off_until:
		return (side * 0.3 - straight).normalized()
	if far > reach.z:
		intent.run = far > reach.z + 1.5
		return _bot._toward(_me.global_position + straight * far) if far > 5.0 else (straight + side * 0.3).normalized()
	if _now < _use_at and far < reach.y and toy.kind != &"chicken":
		return (side * 0.7 - straight * 0.6).limit_length(0.85)
	if far < reach.x:
		return -straight * 0.8
	return straight * (0.8 if far > reach.y else 0.35)


## A rival in a bubble: line up and send them off.
func _bat(intent: Intent, far: float, straight: Vector3, _other: Fighter) -> Vector3:
	if far < 1.7 and _now > _use_at and _bot._faces(straight, 0.5):
		intent.kick = true
		_use_at = _now + 0.6
	intent.run = far > 2.5
	return straight


# ---- Other people's toys ----------------------------------------------------------------

## The cushion on the floor is seen, unless the bot is too busy. Gentle bots are busier.
func _round_cushions(going: Vector3) -> Vector3:
	if going.length() < 0.1 or going == Vector3.INF:
		return going
	for pad in ToyPad.all:
		var gap := Bot._flat(pad.global_position - _me.global_position)
		if gap.length() > 1.7 or gap.normalized().dot(going.normalized()) < 0.55:
			continue
		if hash(pad.get_instance_id() + _me.seat * 31) % 100 > 25 + _bot._skill.guard * 70.0:
			continue
		var side := 1.0 if gap.cross(going).y > 0.0 else -1.0
		return going.rotated(Vector3.UP, side * 0.95)
	return going


func _on_swung(by: Fighter, move: StringName) -> void:
	if by == _me or move != &"toy_mallet" or not _bot._sees(by, 3.0) or randf() > _bot._skill.guard + 0.15:
		return
	var away := Bot._flat(_me.center() - by.center()).normalized()
	if randf() < 0.3:
		_bot._guard_until = _bot._now + 0.75
		return
	var side := away.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	_run_from = (away * 0.7 + side).normalized()
	_run_at = _now + _bot._skill.react
	_run_until = _run_at + 0.45


## Here comes the big one.
func _on_moment(id: StringName, at: Vector3, _power: float) -> void:
	if id == &"toy_chicken_wind" and _me.center().distance_to(at) < 2.2 and _me.hand.toy == null and randf() < _bot._skill.guard:
		_bot._guard_until = _bot._now + 0.5
