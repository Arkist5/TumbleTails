class_name CrownMode
extends Mode
## Crown Rush: wear the crown for twenty seconds in all. A knock-out sends it flying, and whoever falls
## comes back.

const Waypoint = preload("res://modes/waypoint.gd")
const GOAL := 20.0
const REACH := 1.15
## The crown is nobody's for this long after it came off, and not the last wearer's for longer.
const SHY := 0.35
const SHY_LAST := 1.3
const FIRST := 1.2
## Untouched for this long, or lying where nobody can stand, it goes back up and comes down elsewhere.
const BORED := 11.0
const LOST := 2.2
const CHASERS := 3
const GOLD: Array = [Color("ffd21f"), Color("fff2a8"), Color("ffffff")]

var crown := Crown.new()
var held: Array[float] = []

var _sparks := Bursts.new()
var _last: Fighter
var _next_in := FIRST
var _lost := 0.0
var _counted := 99
var _glint := 0.0
var _told := false


func _init() -> void:
	returns = true
	away = 2.0
	round_time = 100.0


func begin_match() -> void:
	add_child(crown)
	add_child(_sparks)
	Bus.knocked_out.connect(_on_knocked_out)
	Bus.thrown.connect(_on_thrown)


func begin_round() -> void:
	crown.hide_away()
	held.resize(game.fighters.size())
	held.fill(0.0)
	forget_floor()
	_next_in = FIRST
	_last = null
	_lost = 0.0
	_counted = 99
	_told = false


func end_round() -> void:
	# The winner keeps it on for the dance.
	if crown.wearer == null:
		crown.hide_away()


func tick(delta: float) -> void:
	look_around(delta)
	match crown.where:
		Crown.Where.AWAY:
			_next_in -= delta
			if _next_in <= 0.0:
				_drop()
		Crown.Where.LOOSE:
			_offer(delta)
		Crown.Where.WORN:
			_reign(delta)
	_glint -= delta
	if _glint <= 0.0 and crown.where != Crown.Where.AWAY:
		_glint = 0.16
		_sparks.one(Bursts.Kind.STAR, GOLD.pick_random(), crown.spot() + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.4), randf_range(-0.4, 0.4)), Vector3.UP * 0.7, 0.55, {size = randf_range(0.05, 0.1), spin = 3.0})


func fell(fighter: Fighter, _by: Fighter) -> void:
	if crown.wearer == fighter:
		_lose_it()


func time_up() -> void:
	var best: Fighter
	for fighter in game.fighters:
		if best == null or score(fighter.seat) > score(best.seat):
			best = fighter
	var level := game.fighters.any(func(other: Fighter) -> bool: return other != best and not game.allies(other, best) and is_equal_approx(score(other.seat), score(best.seat)))
	# Nobody has worn it yet: the next to put it on takes the round.
	if not level:
		game.finish_round(best)


## Seconds on this head, or on anybody's on the same side.
func score(seat: int) -> float:
	var sum := 0.0
	for fighter in game.fighters:
		if fighter.seat == seat or game.allies(fighter, game.fighters[seat]):
			sum += held[fighter.seat]
	return sum


func progress(seat: int) -> float:
	return score(seat) / GOAL if seat < held.size() else 0.0


func watch_points() -> PackedVector3Array:
	return PackedVector3Array([crown.spot()]) if crown.where == Crown.Where.LOOSE or crown.where == Crown.Where.COMING and crown.age > 0.5 else PackedVector3Array()


func wish(fighter: Fighter) -> Dictionary:
	if field == null or crown.where == Crown.Where.AWAY:
		return {}
	if crown.wearer == null:
		var at := crown.home if crown.where == Crown.Where.COMING else crown.global_position
		if fighter == _last and crown.age < SHY_LAST or _rank(fighter, at) > CHASERS:
			return {}
		return {spot = at, run = true, near = 0.25}
	if crown.wearer == fighter:
		var them := foes(fighter)
		var near := them.filter(func(other: Fighter) -> bool: return not other.is_limp() and other.center().distance_to(fighter.center()) < 1.9)
		# Cornered, or out of breath: hit back.
		if near and (fighter.stamina < 40.0 or randf() < 0.35):
			return {rival = near[0]}
		var spot := away_from(fighter, them)
		return {} if spot == Vector3.INF else {spot = spot, run = near.size() > 0 or fighter.stamina > 55.0, near = 0.8}
	if game.allies(crown.wearer, fighter):
		var threat := foes(fighter)
		threat.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.center().distance_to(crown.wearer.center()) < b.center().distance_to(crown.wearer.center()))
		return {rival = threat[0]} if threat else {}
	return {rival = crown.wearer} if _rank(fighter, crown.wearer.center()) <= CHASERS else {}


## 1 for the closest bot to a point, 2 for the next one.
func _rank(fighter: Fighter, at: Vector3) -> int:
	var mine := fighter.center().distance_to(at)
	var place := 1
	for bot in game.bots:
		if bot.me != fighter and bot.me != crown.wearer and not game.fallen.has(bot.me) and not bot.me.is_limp() and bot.me.center().distance_to(at) < mine:
			place += 1
	return place


func _drop() -> void:
	var middle := game.arena.focus().get_center()
	var spread := 1.0 if _last == null else 7.0
	var spot := field.best_spot(func(at: Vector3) -> float: return -Vector2(at.x - middle.x, at.z - middle.z).length() + randf() * spread)
	if spot == Vector3.INF:
		_next_in = 0.5
		return
	crown.drop_in(spot)
	Bus.mode_moment.emit(&"crown_drop", spot, 0.7)


func _offer(delta: float) -> void:
	if crown.global_position.y < game.arena.kill_height or crown.age > BORED:
		_lose_it()
		return
	var ground := crown.global_position + Vector3.DOWN * 0.4
	_lost = _lost + delta if crown.age > 0.8 and not game.arena.is_safe(ground, 0.3) else 0.0
	if _lost > LOST:
		_lose_it()
		return
	if crown.age < SHY and _last:
		return
	var best: Fighter
	var least := REACH
	for fighter in game.living():
		if fighter.is_limp() or fighter.held_by() or fighter == _last and crown.age < SHY_LAST:
			continue
		var far := minf(fighter.center().distance_to(crown.global_position), (fighter.center() + Vector3.DOWN * 0.5).distance_to(crown.global_position))
		if far < least:
			least = far
			best = fighter
	if best:
		_give(best)


func _give(fighter: Fighter) -> void:
	crown.put_on(fighter)
	fighter.skin.set_mood(&"smug", 1.5)
	_last = fighter
	_counted = 99
	_sparks.spray(Bursts.Kind.STAR, GOLD, 14, crown.spot() + Vector3.UP * 0.3, Vector3.ZERO, 3.6, 3.4, 0.6, {size = 0.13, gravity = 7.0, spin = 8.0})
	_sparks.one(Bursts.Kind.RING, GOLD[0], crown.spot(), Vector3.ZERO, 0.35, {size = 0.35, growth = 3.4})
	Bus.mode_moment.emit(&"crown_get", crown.spot(), 0.8)
	if not fighter.is_bot and not _told:
		_told = true
		Bus.mode_moment.emit(&"crown_yours", crown.spot(), 0.8)


func _reign(delta: float) -> void:
	var king := crown.wearer
	held[king.seat] += delta
	var total := score(king.seat)
	if total >= GOAL or game.clock <= 0.0:
		game.finish_round(king)
		return
	var left := ceili(GOAL - total)
	if left <= 5 and left < _counted:
		_counted = left
		if left == 5:
			Bus.mode_moment.emit(&"crown_five", crown.spot(), 0.8)
		Bus.mode_moment.emit(&"crown_near", crown.spot(), 0.8)


func _lose_it() -> void:
	_sparks.spray(Bursts.Kind.STAR, GOLD, 8, crown.spot(), Vector3.ZERO, 2.5, 2.5, 0.5, {size = 0.12, gravity = 5.0, spin = 8.0})
	crown.hide_away()
	_lost = 0.0
	_next_in = 0.7


func _knock_off(way: Vector3) -> void:
	if crown.wearer and game.tally and GOAL - score(crown.wearer.seat) < 2.0:
		game.tally._add(crown.wearer, "robbed")
	crown.pop_off(way)
	Bus.mode_moment.emit(&"crown_loose", crown.spot(), 0.8)


func _on_knocked_out(target: Fighter, by: Fighter, _seconds: float) -> void:
	if crown.wearer == target and game.phase == Match.Phase.FIGHT:
		# Up and toward the middle of the floor, so it seldom follows its king over the edge.
		var middle := game.arena.focus().get_center() - target.center()
		_knock_off(middle.limit_length(3.0) + (target.center() - by.center()).limit_length(1.0) if by else middle.limit_length(3.0))


func _on_thrown(_fighter: Fighter, target: Node3D, _power: float) -> void:
	if target == crown.wearer and target != null and game.phase == Match.Phase.FIGHT:
		_knock_off(Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))


func tag_lift(fighter: Fighter) -> float:
	return 0.42 if fighter == crown.wearer else 0.0


func draw_in(hud: Hud, _seat: int) -> void:
	if game.phase != Match.Phase.FIGHT or crown.where == Crown.Where.AWAY:
		return
	var pins := Waypoint.new(hud)
	# While it's coming down, race to the beam on the floor.
	var point := crown.home if crown.where == Crown.Where.COMING else crown.spot()
	var at := pins.visible_at(point)
	var left := GOAL - score(crown.wearer.seat) if crown.wearer else GOAL
	if not at.is_finite():
		pins.point_to(point, "crown", Look.SUN, maxi(1, ceili(left)) if left <= 5.0 else 0)
	elif left <= 5.0:
		var beat := 1.0 + 0.26 * maxf(0.0, 1.0 - (ceilf(left) - left) * 4.0)
		var here := pins.caption(at, 156.0, Vector2(64, 76))
		hud.draw_set_transform(here, 0.0, Vector2.ONE * beat)
		hud.outlined(Look.title, Vector2.ZERO, str(maxi(1, ceili(left))), 80, Look.CORAL, 22)
		hud.draw_set_transform(Vector2.ZERO)
	elif not crown.wearer:
		var hop := absf(sin(crown.age * 5.0)) * 12.0
		var here := pins.caption(at, 84.0 + hop, Vector2(30, 30))
		pins.chevron(here, (at - here).normalized())
