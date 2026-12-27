class_name BossMode
extends Mode
## Boss Bash: everybody against Grumblegear. The people share their hearts, friends lend a paw.

## [setting][people - 1]
const HEARTS := [[10, 8], [8, 6], [6, 5]]
## Hearts back when he goes down a phase.
const GIFT: Array[int] = [2, 1, 1]
const LONG := 900.0
## Off the edge while flying from the blow that already cost a heart.
const SAME_FALL := 6.0
const HELP := 1.7

var boss: Boss
var friends: BossFriends
var hearts := 8
var most := 8
var time := 0.0
var won := false
var record := false
## The time that was to beat, or 0.
var best_time := 0.0
var show := BossHud.new(self)
## Who is being helped up right now.
var helped: Dictionary[Fighter, bool] = {}
var _paid: Dictionary[Fighter, float] = {}
var _over := false


func side_of(_seat: int, _setup: MatchSetup) -> int:
	return 0


func begin_match() -> void:
	round_time = LONG
	returns = true
	away = 1.6
	own_score = true
	headline_high = 0.72
	count_high = 0.58
	game.setup.wins = 1
	var place := game.arena as BossArena
	boss = place.boss
	boss.prepare(game, game.setup.level, game.setup.people.size(), game.setup.bots.size())
	friends = BossFriends.new(boss, self)
	boss.shout.connect(show.shout)
	boss.ouch.connect(show.ouch)
	boss.spoke.connect(show.speak)
	boss.phase_over.connect(_on_phase_over)
	boss.beaten.connect(_on_beaten)
	Bus.knocked_out.connect(_on_knocked_out)


func begin_round() -> void:
	most = HEARTS[game.setup.level][clampi(game.setup.people.size(), 1, 2) - 1]
	hearts = most
	time = 0.0
	won = false
	record = false
	best_time = Settings.record(_record_name())
	_over = false
	_paid.clear()
	helped.clear()
	show.reset()


func _record_name() -> String:
	return "boss_%d" % game.setup.level


func tick(delta: float) -> void:
	boss.awake = not _over
	if not boss.done:
		time += delta
	friends.tick(delta)
	_help_up(delta)
	for fighter: Fighter in _paid.keys():
		_paid[fighter] -= delta
		if _paid[fighter] <= 0.0:
			_paid.erase(fighter)


func time_up() -> void:
	game.clock = LONG


## Lying there alone takes its time. With a friend beside you it does not.
func _help_up(delta: float) -> void:
	helped.clear()
	for fighter in game.living():
		if fighter.state != Fighter.State.KNOCKED_OUT:
			continue
		for other in game.living():
			if other != fighter and not other.is_limp() and other.center().distance_to(fighter.center()) < HELP:
				helped[fighter] = true
				fighter.hurt.ko_left -= delta * (0.9 if other.is_bot else 1.9)
				break


func _on_knocked_out(target: Fighter, _by: Fighter, _seconds: float) -> void:
	if game.phase != Match.Phase.FIGHT or boss.done:
		return
	var company := game.setup.people.size() > 1 and not target.is_bot
	target.hurt.ko_total = 4.0 if company else 2.6
	target.hurt.ko_left = target.hurt.ko_total
	if not target.is_bot:
		_paid[target] = SAME_FALL
		_lose_heart(target)


func fell(fighter: Fighter, _by: Fighter) -> void:
	if fighter.is_bot or boss.done:
		return
	if _paid.has(fighter):
		_paid.erase(fighter)
	else:
		_lose_heart(fighter)


func _lose_heart(who: Fighter) -> void:
	if _over or hearts <= 0:
		return
	hearts -= 1
	show.lost_heart()
	Bus.mode_moment.emit(&"boss_heart", who.center(), 0.1)
	if hearts == 1:
		show.big("Last heart!", Look.CORAL)
	elif hearts == 0:
		_lose.call_deferred()


func _lose() -> void:
	if _over or game.phase != Match.Phase.FIGHT or boss.done:
		return
	_over = true
	boss.awake = false
	boss.begin(BossGloat.new())
	game.lose_to_mode(_best())


func _on_phase_over(phase: int) -> void:
	hearts = mini(most, hearts + GIFT[game.setup.level])
	show.big(["He's spinning mad!", "Mind that spring!"][phase - 1], Look.SUN)
	show.gift()


func _on_beaten(_by: Fighter) -> void:
	if _over or game.phase != Match.Phase.FIGHT:
		return
	_over = true
	won = true
	record = Settings.set_record(_record_name(), time)
	game.finish_round(_best())


## Whoever took most off him stands in the middle of the podium. A person, always.
func _best() -> Fighter:
	var out := game.fighters[0]
	for fighter in game.fighters:
		if not fighter.is_bot and boss.dealt.get(fighter, 0.0) > boss.dealt.get(out, 0.0):
			out = fighter
	return out


func return_spot(_fighter: Fighter) -> Transform3D:
	var best := game.arena.spawn_points()[0]
	var most_room := -INF
	for spot in game.arena.spawn_points():
		var room := minf(spot.origin.distance_to(boss.rig.position), 9.0) + randf()
		if boss.threatens(spot.origin):
			room -= 20.0
		if room > most_room:
			most_room = room
			best = spot
	return best


## He is won only by the people, so a round never ends for want of animals.
func check_round() -> void:
	pass


func wish(fighter: Fighter) -> Dictionary:
	return friends.wish(fighter)


func watch_points() -> PackedVector3Array:
	var at := boss.rig.position
	if not boss.rig.visible or at.z < -7.0:
		return PackedVector3Array([Vector3(-3, 0, -6), Vector3(3, 5.2, -6.6)])
	# Down by the camera he fills the picture, unless it backs off in time.
	var near := clampf((at.z + 3.0) / 6.0, 0.0, 1.0)
	var out := PackedVector3Array([Vector3(at.x - near * 3.0, 0.0, at.z + near * 1.5), Vector3(at.x + near * 3.0, 4.6 + near * 1.6, at.z)])
	if boss.act and not boss.act.weak.is_empty():
		out.append(boss.act.weak_at())
	return out


func draw(hud: Hud) -> void:
	show.draw(hud)


func draw_in(hud: Hud, seat: int) -> void:
	show.draw_in(hud, seat)


## How much of him is left, 0..1 over all three phases.
func boss_left() -> float:
	return (3 - boss.phase + boss.hp / boss.full) / 3.0


func headline() -> String:
	if won:
		return "New best time!" if record and best_time > 0.0 else "You did it!"
	var left_ := boss_left()
	return "So close!" if left_ < 0.2 else ("Nearly!" if left_ < 0.5 else "Try again!")


## One line under the headline.
func small_print() -> String:
	if won:
		var words := "Grumblegear beaten in %s" % clock_text(time)
		return words + ("  ·  best %s" % clock_text(minf(best_time, time)) if best_time > 0.0 and not record else "")
	return "Grumblegear had %d%% left" % maxi(1, roundi(boss_left() * 100.0))


static func clock_text(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
