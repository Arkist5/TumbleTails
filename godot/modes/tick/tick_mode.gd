class_name TickMode
extends Mode
## Tick-Tock Tail: a bomb is tied to somebody's tail. Hit or grab another animal and it is theirs. When it
## goes off its carrier is out, and the last one left wins.

const Waypoint = preload("res://modes/waypoint.gd")
const FIRST := 1.4
const BETWEEN := 1.9
const LONG := 15.0
const SHORT := 10.0
## Nobody gives it straight back.
const NO_RETURNS := 0.9
## Every pass leaves at least this much on the clock, a little less each time.
const MERCY := 1.7
const BLAST := 3.4
const TWO_BOMBS := 6
const FLEE := 6.0
const FIRE: Array = [Color("ffd21f"), Color("ff7a2e"), Color("ff4f4f"), Color("fff6d0")]
const SMOKE: Array = [Color("4b5068"), Color("747a94"), Color("e9dcc4")]

var bombs: Array[TailBomb] = []

var _sparks := Bursts.new()
var _next_in := FIRST


func _init() -> void:
	round_time = 170.0


func begin_match() -> void:
	add_child(_sparks)
	Bus.hit.connect(func(target: Fighter, by: Fighter, _move: StringName, _power: float, _point: Vector3, _direction: Vector3) -> void: _touch(by, target))
	Bus.blocked.connect(func(target: Fighter, by: Fighter, _power: float, _point: Vector3, perfect: bool) -> void:
		# A perfect block hands it to nobody. An ordinary one is still a touch.
		if not perfect:
			_touch(by, target))
	Bus.grabbed.connect(func(fighter: Fighter, target: Node3D) -> void: _touch(fighter, target as Fighter))


func begin_round() -> void:
	_clear()
	forget_floor()
	_next_in = FIRST


func end_round() -> void:
	_clear()


func _clear() -> void:
	for bomb in bombs:
		bomb.queue_free()
	bombs.clear()


func tick(delta: float) -> void:
	look_around(delta)
	var living := game.living()
	if bombs.size() < (2 if living.size() >= TWO_BOMBS else 1) and living.size() > 1:
		_next_in -= delta
		if _next_in <= 0.0:
			_next_in = BETWEEN
			_send(living)
	for bomb in bombs.duplicate():
		if bomb.burn(delta, func() -> void: Bus.mode_moment.emit(&"bomb_tick", bomb.spot(), clampf(0.75 - bomb.left * 0.04, 0.3, 0.75))):
			_bang(bomb)
		elif bomb.left < 3.0 and bomb.landing <= 0.0 and randf() < delta * 26.0:
			_sparks.one(Bursts.Kind.STAR, FIRE.pick_random(), bomb.spot() + Vector3.UP * 0.6, Vector3(randf_range(-1, 1), 1.6, randf_range(-1, 1)), 0.35, {size = 0.09, gravity = 5.0, spin = 8.0})


func bomb_of(fighter: Fighter) -> TailBomb:
	for bomb in bombs:
		if bomb.carrier == fighter:
			return bomb
	return null


## Falling off is no way out for the bomb: it finds somebody else.
func fell(fighter: Fighter, _by: Fighter) -> void:
	var bomb := bomb_of(fighter)
	if bomb == null:
		return
	var free := game.living().filter(func(other: Fighter) -> bool: return other != fighter and bomb_of(other) == null)
	if free.is_empty():
		return
	bomb.pass_to(free.pick_random())
	bomb.left = maxf(bomb.left, 5.0)
	Bus.mode_moment.emit(&"bomb_tie", bomb.spot(), 0.7)


func progress(seat: int) -> float:
	var bomb := bomb_of(game.fighters[seat])
	return clampf(bomb.left / bomb.total, 0.0, 1.0) if bomb else -1.0


func wish(fighter: Fighter) -> Dictionary:
	if bombs.is_empty() or field == null:
		return {}
	var mine := bomb_of(fighter)
	if mine:
		var best: Fighter
		var least := INF
		for other in foes(fighter):
			if bomb_of(other):
				continue
			var far := other.center().distance_to(fighter.center()) + (3.0 if other == mine.last else 0.0) + absf(other.center().y - fighter.center().y) * 1.5
			if far < least:
				least = far
				best = other
		return {rival = best} if best else {}
	var near: Array = bombs.map(func(bomb: TailBomb) -> Fighter: return bomb.carrier).filter(func(other: Fighter) -> bool:
		return other != null and not other.is_limp() and not game.allies(other, fighter) and other.center().distance_to(fighter.center()) < FLEE)
	if near.is_empty():
		return {}
	var spot := away_from(fighter, near)
	return {} if spot == Vector3.INF else {spot = spot, run = fighter.stamina > 30.0, near = 0.8}


func _send(living: Array[Fighter]) -> void:
	var free := living.filter(func(fighter: Fighter) -> bool: return bomb_of(fighter) == null)
	if free.is_empty():
		return
	var bomb := TailBomb.new()
	add_child(bomb)
	bombs.append(bomb)
	var crowd := clampf(float(living.size() - 2) / 4.0, 0.0, 1.0)
	bomb.come_to(free.pick_random(), lerpf(SHORT, LONG, crowd) * randf_range(0.9, 1.12))
	Bus.mode_moment.emit(&"bomb_tie", bomb.carrier.center(), 0.8)


func _touch(by: Fighter, target: Fighter) -> void:
	if by == null or target == null or by == target or game.phase != Match.Phase.FIGHT:
		return
	var bomb := bomb_of(by)
	if bomb == null or bomb.landing > 0.0 or bomb_of(target) or game.fallen.has(target) or game.allies(by, target) or target == bomb.last and bomb.since < NO_RETURNS:
		return
	bomb.pass_to(target)
	bomb.left = maxf(bomb.left, MERCY - 0.12 * bomb.passes)
	target.skin.set_mood(&"scared", 1.4)
	by.skin.set_mood(&"smug", 1.4)
	_sparks.one(Bursts.Kind.RING, FIRE[0], bomb.spot(), Vector3.ZERO, 0.3, {size = 0.4, growth = 2.6})
	Bus.mode_moment.emit(&"bomb_pass", target.center(), 0.7)


func _bang(bomb: TailBomb) -> void:
	bombs.erase(bomb)
	_next_in = BETWEEN
	var at := bomb.spot()
	var who := bomb.carrier
	var by := bomb.last if is_instance_valid(bomb.last) else null
	bomb.queue_free()
	_sparks.one(Bursts.Kind.FLASH, Color("fff6d0"), at, Vector3.ZERO, 0.22, {size = 3.0})
	_sparks.one(Bursts.Kind.RING, Color.WHITE, at, Vector3.ZERO, 0.45, {size = 0.8, growth = 6.0})
	_sparks.spray(Bursts.Kind.STAR, FIRE, 34, at, Vector3.ZERO, 8.0, 5.0, 0.8, {size = 0.24, gravity = 9.0, drag = 1.2, spin = 9.0})
	_sparks.spray(Bursts.Kind.PUFF, SMOKE, 22, at, Vector3.ZERO, 5.0, 2.2, 0.9, {size = 0.6, drag = 3.0, growth = 2.0})
	_sparks.spray(Bursts.Kind.STREAK, FIRE, 14, at, Vector3.ZERO, 13.0, 4.0, 0.3, {size = 0.1, drag = 2.5, stretch = 7.0})
	Bus.mode_moment.emit(&"bomb_bang", at, 1.0)
	Bus.arena_moment.emit(&"bomb", at, 1.4)
	if game.tempo:
		game.tempo.hit_stop(0.09)
	for other in game.living():
		if other == who:
			continue
		var gap := other.center() - who.center()
		if gap.length() < BLAST and not game.allies(other, who):
			var near := 1.0 - gap.length() / BLAST
			gap.y = 0.0
			other.take_hit(null, &"prop", lerpf(5.0, 12.5, near), other.center(), (gap.normalized() + Vector3.UP * 0.5).normalized())
	# Straight up, legs in the air, and gone with a puff.
	who.hurt.thrown(by, Vector3(randf_range(-2.5, 2.5), 13.0, randf_range(-2.5, 2.5)), Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9)), 3.0)
	game.put_out(who)


## The bomb's face is half the fun: keep it in the picture.
func watch_points() -> PackedVector3Array:
	var points := PackedVector3Array()
	for bomb in bombs:
		if bomb.landing <= 0.0:
			points.append(bomb.spot())
	return points


func draw_in(hud: Hud, seat: int) -> void:
	if game.phase != Match.Phase.FIGHT or bombs.is_empty():
		return
	var pins := Waypoint.new(hud)
	var me := game.fighters[seat] if seat >= 0 else null
	var mine := bomb_of(me) if me else null
	for bomb in bombs:
		if bomb.landing > 0.0:
			continue
		var own := not bomb.carrier.is_bot and (seat < 0 or bomb == mine)
		var point := bomb.spot()
		var at := pins.visible_at(point)
		var urgent := bomb.left <= 3.0
		if not at.is_finite():
			if own or me == null or not game.allies(me, bomb.carrier) and (urgent or mine == null):
				pins.point_to(point, "bomb", Look.CORAL, maxi(1, ceili(bomb.left)) if urgent else 0)
			continue
		if urgent:
			var here := pins.caption(at, 124.0, Vector2(58, 70))
			var beat := 1.0 + 0.28 * maxf(0.0, 1.0 - (ceilf(bomb.left) - bomb.left) * 4.0)
			hud.draw_set_transform(here, 0.0, Vector2.ONE * beat)
			hud.outlined(Look.title, Vector2.ZERO, str(maxi(1, ceili(bomb.left))), 76, Look.CORAL, 22)
			hud.draw_set_transform(Vector2.ZERO)
		elif own and bomb.since > 0.7 and bomb.since < 3.4:
			var here := pins.caption(at, 104.0, Vector2(132, 42))
			hud.outlined(Look.title, here, "Pass it on!", 42, Look.SUN, 18)
	if mine and not me.is_bot and mine.landing <= 0.0:
		var other := _receiver(me, mine, pins)
		if other:
			pins.point_to(other.center(), "paw", Look.SUN)


## If there's nobody in sight to pass to, find the closest eligible rival.
## Don't direct anyone back to a previous holder during the no-returns window.
func _receiver(me: Fighter, mine: TailBomb, pins: Waypoint) -> Fighter:
	var best: Fighter
	var least := INF
	for other in game.living():
		if other == me or game.allies(me, other) or bomb_of(other) or (other == mine.last and mine.since < NO_RETURNS):
			continue
		if pins.visible_at(other.center()).is_finite():
			return null
		var far := other.center().distance_squared_to(me.center())
		if far < least:
			least = far
			best = other
	return best
