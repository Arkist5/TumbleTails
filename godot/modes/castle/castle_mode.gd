class_name CastleMode
extends Mode
## Royal Rumpus: two castles, two hamster kings. Carry theirs to the cushion in your own castle, while
## yours sits on his throne getting fat on cake. So many points win, or the most when the time is up;
## overtime rewards a delivery or sustained possession of the other king.

const FEEDS := 1.5
const CAKE_AGAIN := 8.0
const PUMPKIN_AGAIN := 9.0
## On the cushion for this long and he is ours.
const SETTLED := 0.18
const CHEERING := 2.6
## Each team keeps its time through passes and rescues. A cushion still wins instantly.
const HOLD := 12.0

var place: CastleArena
var storm: CastleStorm
var kings: Array[CastleKing] = []
var score: Array[int] = [0, 0]
var golden := false
var golden_age := 0.0
var held: Array[float] = [0.0, 0.0]
## Seconds since the last point, and what to say about it.
var point_age := 99.0
var point_side := 0
var point_line := ""
var played := 0.0
## What happened this match, for tests and the bench.
var counts := {}

var _on_cushion: Array[float] = [0.0, 0.0]
var _stolen: Array[bool] = [false, false]
var _away_told: Array[float] = [0.0, 0.0]
var _cakes := {}
var first_slices: Array[CastleCake] = []
var _pumpkins := {}
var _ending := false
var _last: Fighter
## Kings brought in by each, this match.
var _brought: Dictionary[Fighter, int] = {}
var _say_end := []
var _late := false
var _board := CastleScore.new()
var _bots: CastleSense


func _init() -> void:
	round_time = 240.0
	returns = true
	away = 3.0
	own_score = true
	marks_sides = true
	roams = true
	_board.mode = self


## People first, then bots to whichever side is short, as in Paw Ball.
func side_of(seat: int, setup: MatchSetup) -> int:
	return BallMode.share_out(seat, setup)


func target() -> int:
	return maxi(1, game.setup.wins)


func begin_match() -> void:
	place = game.arena as CastleArena
	if place == null:
		return
	for side in 2:
		var king := CastleKing.new()
		king.setup(side)
		place.add_child(king)
		king.ate.connect(func(_king: CastleKing) -> void: _count("cakes"))
		king.went_home.connect(_on_went_home)
		king.relay.passed.connect(func(_from: Fighter, _to: Fighter) -> void: _count("passes"))
		king.relay.caught.connect(_on_catch)
		king.temper.burst.connect(_on_burp)
		kings.append(king)
	for wall in place.walls:
		wall.broken.connect(_broken)
	for machine in place.machines:
		machine.used.connect(func(kind: StringName, _who: Fighter) -> void:
			_count("rams" if kind == &"pin" else "cannons"))
		machine.landed.connect(func(kind: StringName, _who: Fighter, _on: Fighter) -> void:
			_count("flattened" if kind == &"pin" else "creamed"))
	for catapult in place.catapults:
		catapult.fired.connect(func(from: CastleCatapult, who: Fighter, things: int) -> void:
			_count("shots")
			if from.last_rider:
				_dare_shot(from.last_rider)
			if things > 0 and game.tally:
				game.tally._add(who, "shots"))
	_bots = CastleSense.new(self)
	storm = CastleStorm.new(self)
	var marks := TeamMarks.new()
	marks.ground = _underfoot
	place.add_child(marks)
	marks.follow(game)


func _underfoot(at: Vector3) -> float:
	at.y = maxf(-99.0, CastleMap.floor_at(at.x, at.z, at.y + 0.2))
	return at.y + 0.13 * smoothstep(0.0, 0.3, place.look.flood.cover(at))


## Who was thrown, and with whom.
func _dare_shot(who: Fighter) -> void:
	Bus.dared.emit(who, &"castle_shot")
	var king := who.holding() as CastleKing
	if king and king.side != who.team:
		Bus.dared.emit(who, &"castle_air")


func begin_round() -> void:
	_brought.clear()
	score = [0, 0]
	golden = false
	golden_age = 0.0
	held = [0.0, 0.0]
	point_age = 99.0
	played = 0.0
	counts = {}
	_on_cushion = [0.0, 0.0]
	_stolen = [false, false]
	_away_told = [0.0, 0.0]
	_ending = false
	_last = null
	_say_end = []
	_late = false
	game.wins.fill(0)
	game.worst_gap.fill(0)
	if place == null:
		return
	for side in 2:
		var team := side_members(side)
		for index in team.size():
			var spot := place.home(side, CastleMap.HOMES[index % CastleMap.HOMES.size()])
			team[index].spawn(spot.origin, atan2(spot.basis.z.x, spot.basis.z.z))
	_clear_things()
	first_slices.clear()
	for side in 2:
		# Give new raiders a chance to discover feeding near the throne.
		# Negative spot IDs never enter the field's regrowth schedule.
		var slice := CastleCake.new()
		slice.setup(CastleMap.at(side, CastleMap.FIRST_SLICE), -1 - side)
		place.add_child(slice)
		first_slices.append(slice)
	for king in kings:
		king.reset()
	for catapult in place.catapults:
		catapult.reset()
	for index in CastleMap.CAKES.size() * 2:
		_cakes[index] = 0.0
	for index in CastleMap.PUMPKINS.size() * 2:
		_pumpkins[index] = 0.0
	# Let the camera see all the field props during the fly-in. Creating
	# their materials at the whistle stalled a cold driver on the first tick.
	_grow(0.0)
	_bots.reset()
	storm.reset()


func end_round() -> void:
	for king in kings:
		king.temper.cancel()
	for fighter in game.fighters:
		if fighter.holding() is RigidBody3D:
			fighter.grip.let_go()


func side_members(team: int) -> Array[Fighter]:
	return game.fighters.filter(func(fighter: Fighter) -> bool: return fighter.team == team)


func count(what: String) -> int:
	return counts.get(what, 0)


func _count(what: String) -> void:
	counts[what] = count(what) + 1


# ---- The game ---------------------------------------------------------------------------

func tick(delta: float) -> void:
	_board.advance(delta)
	point_age += delta
	played += delta
	if place == null:
		return
	for catapult in place.catapults:
		catapult.advance(delta, game)
	if golden:
		golden_age += delta
		game.clock = maxf(game.clock, 60.0)
	if _ending:
		game.clock += delta
		if point_age > 1.4:
			_finish()
		return
	storm.advance(delta)
	for machine in place.machines:
		machine.advance(delta)
	_grow(delta)
	_feed()
	for king in kings:
		king.temper.advance(delta)
		_watch(king, delta)
		if _ending:
			return
	if golden:
		_race(delta)
	if not _late and not golden and game.clock < 30.0:
		_late = true
		Bus.arena_warning.emit(&"late", "30 seconds left!")


func _watch(king: CastleKing, delta: float) -> void:
	var side := king.side
	var lead := king.carrier()
	if lead and lead.team == side and Vector2(king.global_position.x - king.home.x, king.global_position.z - king.home.z).length() < 1.5 and king.global_position.y > CastleMap.HIGH:
		# Seat him on the cushion. A drop on the rim used to be just far
		# enough away that the rescuer could grab him again indefinitely.
		king.go_home(&"rescued")
		_count("rescues")
		Bus.dared.emit(lead, &"castle_guard")
		Bus.mode_moment.emit(&"king_home", king.global_position, 0.8)
	if lead and king.helpers() > 0 and Vector2(lead.velocity().x, lead.velocity().z).length() > 1.0:
		for fighter in Fighter.all:
			if fighter.grip.prop == king:
				Bus.dared.emit(fighter, &"castle_heave")
	var taken := king.is_stolen()
	if taken and not _stolen[side]:
		_count("steals")
		_say_stolen(king)
	_stolen[side] = taken or _stolen[side] and not king.is_home()
	# Theirs on our cushion.
	var cushion := CastleMap.at(1 - side, CastleMap.CUSHION)
	var gap := king.global_position - cushion
	var there := Vector2(gap.x, gap.z).length() < CastleMap.CUSHION_WIDE and gap.y > 0.0 and gap.y < 2.0
	_on_cushion[side] = _on_cushion[side] + delta if there else 0.0
	if _on_cushion[side] > SETTLED:
		_point(1 - side, king)


func _say_stolen(king: CastleKing) -> void:
	Bus.mode_moment.emit(&"king_stolen", king.global_position, 1.0)
	place.look.hope(1 - king.side)
	if played - _away_told[king.side] > 6.0 or _away_told[king.side] == 0.0:
		_away_told[king.side] = played
		var both := kings[1 - king.side].is_stolen()
		Bus.arena_warning.emit(&"king", "Both kings stolen!" if both else "%s king was stolen!" % CastleScore.THE_NAMES[king.side])


## In a defensive tie a king can be stolen dozens of times and never
## reach a cushion. Give every second in a rival's arms some value.
## Count each side once per tick, even if two friends carry together.
func _race(delta: float) -> void:
	var ahead := -1
	for team in 2:
		var king := kings[1 - team]
		if not king.is_stolen():
			continue
		held[team] = minf(HOLD, held[team] + delta)
		if held[team] >= HOLD:
			if ahead != -1:
				# Exactly level. First to break the other grip wins.
				return
			ahead = team
	if ahead != -1:
		_count("holds")
		_point(ahead, kings[1 - ahead], true)


func _point(team: int, king: CastleKing, by_time := false) -> void:
	_on_cushion = [0.0, 0.0]
	score[team] += 1
	_count("points")
	point_age = 0.0
	point_side = team
	_last = king.by if king.by and king.by.team == team else null
	point_line = "%s brought him in" % _name(_last) if _last else "He rolled in by himself"
	if by_time:
		_last = king.carrier()
		point_line = "%s held on for %d seconds!" % [CastleScore.NAMES[team], int(HOLD)]
	_board.scored(team)
	if _last and not by_time:
		_brought[_last] = _brought.get(_last, 0) + 1
		Bus.dared.emit(_last, &"castle_deliver")
		if _brought[_last] >= 3:
			Bus.dared.emit(_last, &"castle_three")
		if king.bites >= 3:
			Bus.dared.emit(_last, &"castle_heavy")
	if _last and game.tally:
		game.tally._add(_last, "kings")
	for fighter in game.fighters:
		game.wins[fighter.seat] = score[fighter.team]
		game.worst_gap[fighter.seat] = maxi(game.worst_gap[fighter.seat], score[1 - fighter.team] - score[fighter.team])
		if fighter.team == team:
			fighter.skin.set_mood(&"happy", 2.6)
	var at := king.global_position
	ToyFx.poof(at)
	Bus.mode_moment.emit(&"king_point", at, 1.0)
	Bus.mode_moment.emit(&"crowd_goal", at, 0.4)
	place.look.cheer(team, 4.5)
	Bus.arena_moment.emit(&"castle_point", at, 1.0)
	_ending = golden or score[team] >= target()
	king.bites = maxi(0, king.bites - 1)
	king._weigh()
	king.go_home(&"scored")
	if game.tempo:
		game.tempo.slow_motion(0.35, 0.7)


func _finish() -> void:
	var team := 0 if score[0] > score[1] else 1
	var best := _last if _last and _last.team == team else side_members(team)[0]
	for fighter in game.fighters:
		game.wins[fighter.seat] = game.setup.wins - 1 if fighter.team == team else mini(score[fighter.team], game.setup.wins - 1)
	_say_end = [_banner(team), "%d - %d" % [maxi(score[0], score[1]), mini(score[0], score[1])], CastleArena.TEAMS[team].lerp(Color.WHITE, 0.15)]
	game.finish_round(best)
	for fighter in game.fighters:
		game.wins[fighter.seat] = score[fighter.team]


func time_up() -> void:
	if golden or _ending:
		return
	if score[0] != score[1]:
		_finish()
		return
	golden = true
	golden_age = 0.0
	Bus.mode_moment.emit(&"golden", Vector3(0, 2, 0), 0.9)


func _broken(team: int, index: int, cause: StringName, who: Fighter) -> void:
	_count("breaches" if index == 0 else "crumbled")
	if index == 0:
		place.look.hope(1 - team)
		if cause != &"finale":
			Bus.arena_warning.emit(&"castle", "%s ramp is open!" % CastleScore.THE_NAMES[team])
		if who and who.team != team:
			who.skin.set_mood(&"smug", 0.7)


func _on_burp(knocked: int, blocked: int) -> void:
	_count("burps")
	counts["bowled"] = count("bowled") + knocked
	counts["braced"] = count("braced") + blocked


func _on_catch(from: Fighter, to: Fighter) -> void:
	_count("catches" if from.team == to.team else "interceptions")
	if game.tally:
		game.tally._add(from, "assists" if from.team == to.team else "giveaways")
		if to.team != from.team:
			game.tally._add(to, "picks")
	to.skin.set_mood(&"happy", 1.1)
	if to.team != from.team:
		place.look.hope(to.team)
		from.skin.set_mood(&"scared", 1.2)


func _on_went_home(king: CastleKing, why: StringName) -> void:
	_stolen[king.side] = false
	if why == &"fell":
		_count("fell")
		Bus.arena_warning.emit(&"king", "%s king is back on his throne" % CastleScore.THE_NAMES[king.side])
	elif why == &"sulk":
		_count("sulked")
		Bus.arena_warning.emit(&"king", "%s king went home in a huff" % CastleScore.THE_NAMES[king.side])


# ---- Cake and pumpkins ------------------------------------------------------------------

func cakes() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"castle_cakes").filter(func(cake: CastleCake) -> bool: return not cake.gone)


func pumpkins() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"castle_pumpkins").filter(func(pumpkin: CastlePumpkin) -> bool: return not pumpkin.gone)


func _clear_things() -> void:
	for thing in cakes() + pumpkins():
		thing.vanish()


## Something new grows wherever the last one was taken and used up.
func _grow(delta: float) -> void:
	var there := {}
	for cake: CastleCake in cakes():
		there[cake.spot] = true
		if cake.global_position.y < -3.0:
			cake.vanish()
	for index: int in _cakes:
		# The one in the middle of the bridge belongs to neither side.
		if index == CastleMap.CAKES.size() * 2 - 1:
			continue
		if there.has(index):
			_cakes[index] = CAKE_AGAIN
			continue
		_cakes[index] -= delta
		if _cakes[index] <= 0.0:
			_cakes[index] = CAKE_AGAIN
			var cake := CastleCake.new()
			cake.setup(_spot_of(CastleMap.CAKES, index), index)
			place.add_child(cake)
			if delta > 0.0:
				Bus.mode_moment.emit(&"cake_grow", cake.global_position, 0.6)
	there.clear()
	for pumpkin: CastlePumpkin in pumpkins():
		there[pumpkin.spot] = true
	for index: int in _pumpkins:
		if there.has(index):
			_pumpkins[index] = PUMPKIN_AGAIN
			continue
		_pumpkins[index] -= delta
		if _pumpkins[index] <= 0.0:
			_pumpkins[index] = PUMPKIN_AGAIN
			var pumpkin := CastlePumpkin.new()
			pumpkin.setup(_spot_of(CastleMap.PUMPKINS, index), index)
			place.add_child(pumpkin)


static func _spot_of(list: Array, index: int) -> Vector3:
	return CastleMap.at(index % 2, list[index / 2])


## Cake that comes near your own king is as good as eaten. Yes, also while somebody runs off with him.
func _feed() -> void:
	for cake: CastleCake in cakes():
		if cake.by == null:
			continue
		var king := kings[cake.by.team]
		if king.bites >= CastleKing.MOST or king.global_position.distance_to(cake.global_position) > FEEDS + king.radius() * 0.5:
			continue
		ToyFx.poof(cake.global_position)
		var cook := cake.by
		cake.vanish()
		king.eat()
		if king.bites >= CastleKing.MOST:
			Bus.dared.emit(cook, &"castle_cake")


# ---- Coming back ------------------------------------------------------------------------

func return_spot(fighter: Fighter) -> Transform3D:
	if place == null:
		return super(fighter)
	var best := CastleMap.HOMES[0]
	var most := -INF
	for spot: Vector3 in CastleMap.HOMES:
		var room := 6.0
		for other in game.living():
			if other != fighter:
				room = minf(room, other.center().distance_to(CastleMap.at(fighter.team, spot)))
		if room > most:
			most = room
			best = spot
	return place.home(fighter.team, best)


# ---- For bots, the camera and the screen ------------------------------------------------

func wish(fighter: Fighter) -> Dictionary:
	return _bots.wish(fighter) if _bots else {}


func haul(bot: Bot, intent: Intent) -> Vector3:
	return _bots.haul(bot, intent) if _bots else Vector3.INF


func carried_icon(hud: Hud, fighter: Fighter, at: Vector2) -> void:
	var king := fighter.holding() as CastleKing
	if king:
		hud.draw_circle(at, 26, Look.INK, true, -1, true)
		hud.draw_circle(at, 22, CastleArena.TEAMS[king.side], true, -1, true)
		CastleScore.face(hud, at + Vector2(0, 3), 15, king.side)


func prompt(fighter: Fighter) -> StringName:
	if place == null:
		return &""
	for catapult in place.catapults:
		if catapult.rides(fighter):
			var aiming := catapult.riders[CastleCatapult.Seat.MAT]
			if aiming and aiming != fighter or not catapult.is_loaded():
				return &"guard"
			return &"punch" if catapult.full >= 1.0 else &""
	for king in kings:
		if king.temper.threatened(fighter) and not fighter.grip.is_busy():
			return &"" if fighter.is_guarding() else &"guard"
		if king.relay.target == fighter and not fighter.is_held(Fighter.GRAB):
			return &"grab"
		if fighter.holding() != king and king.may_grab(fighter) and king.global_position.distance_to(fighter.center()) < 2.0:
			return &"grab"
	if not fighter.grip.is_busy() and fighter.team >= 0:
		for machine in place.machines:
			if machine.next_to(fighter):
				return &"punch"
		if not fighter.is_guarding() and (place.pins[1 - fighter.team].threatened(fighter) or place.cannons[1 - fighter.team].threatened(fighter)):
			return &"guard"
		var wall := place.walls[1 - fighter.team]
		if not wall.is_open() and fighter.center().distance_squared_to(wall.entrance.start_position) < 4.5:
			return &"punch"
		var slice := first_slices[fighter.team]
		if is_instance_valid(slice) and not slice.gone and not slice.carrier() and fighter.center().distance_squared_to(slice.global_position) < 3.8:
			return &"grab"
	return &""


func home_of(fighter: Fighter) -> Vector3:
	return CastleMap.at(fighter.team, Vector3(21.0, CastleMap.HIGH + 0.8, 0.0))


## The ring of a catapult somebody is aiming has to be on their screen.
func looks_at(fighter: Fighter) -> Vector3:
	for catapult in place.catapults if place else []:
		if catapult.rides(fighter):
			return catapult.aim
	# A gunner who stops to watch gets the whole shot. Turning the stick
	# still wins, and setting automatic swing to zero disables this pan.
	if place and fighter.team >= 0 and game.eyes.has(fighter.seat) and Settings.follow.swing > 0.0 \
			and fighter.intent.move.length_squared() < 0.06 and fighter.state == Fighter.State.ACTIVE:
		var gun := place.cannons[fighter.team]
		if gun.by == fighter and (gun.running or gun.flying or gun.sticky > CastlePiper.MELT - 0.36) \
				and fighter.global_position.distance_squared_to(gun.global_position) < 12.0:
			for other in game.fighters:
				if other.team != fighter.team and other.state == Fighter.State.ACTIVE and other.center().distance_squared_to(fighter.center()) < 10.0:
					return Vector3.INF
			return gun.aim + Vector3.UP * 0.85
	return Vector3.INF


func draw(hud: Hud) -> void:
	if _say_end:
		hud.say(_say_end[0], 2.6, _say_end[1], _say_end[2])
		_say_end = []
	if place:
		_board.draw(hud)


func draw_in(hud: Hud, seat: int) -> void:
	if place and game.phase == Match.Phase.FIGHT:
		_board.arrows(hud, seat)


func headline() -> String:
	var team := 0 if score[0] > score[1] else 1
	return "%s %d - %d" % [_banner(team), score[team], score[1 - team]]


func _banner(team: int) -> String:
	var people := side_members(team).filter(func(fighter: Fighter) -> bool: return not fighter.is_bot)
	if people.size() == 2:
		return "You two win!"
	if people.size() == 1 and game.setup.people.size() == 2:
		return "P%d's side wins!" % (people[0].seat + 1)
	if people.size() == 1:
		return "You win!"
	return "%s win!" % CastleScore.NAMES[team]


func _name(fighter: Fighter) -> String:
	return "%s (P%d)" % [game.name_of(fighter), fighter.seat + 1] if not fighter.is_bot else game.name_of(fighter)
