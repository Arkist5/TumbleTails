class_name BallMode
extends Mode
## Paw Ball: two sides, one huge ball. First to so many goals, or the most when the time is up; level
## then means the next goal wins. All the fighting stays, and whoever falls is back after two seconds.

enum Stage { DROP, PLAY, GOAL }

const CELEBRATE := 2.5
const LAST_CELEBRATE := 1.5
const DROP := 1.35
const DROP_HIGH := 6.4
## Past the line by this much it counts.
const OVER := 0.62
## The mittens open wide now and then, and for good late in a golden goal.
const GATES_FIRST := 24.0
const GATES_EVERY := 30.0
const GATES_OPEN := 8.0
const GOLDEN_GATES := 12.0
## A touch by the attackers this recently makes it their goal, whoever it went in off.
const CREDIT := 2.5
const OWN_JOKES: Array[String] = ["%s, wrong way!", "%s is helping the other side", "%s forgot which end", "Lovely finish, %s. Wrong goal"]

var park: BallPark
var ball: PawBall
var score: Array[int] = [0, 0]
var stage := Stage.DROP
var golden := false
var golden_age := 0.0
var goal_age := 0.0
var goal_team := 0
var goal_word := ""
var goal_line := ""
var goals_made: Array[Dictionary] = []

var _left := 0.0
var _played := 0.0
var _gates_at := GATES_FIRST
var _told_gates := false
var _still := 0.0
var _last_scorer: Fighter
var _ending := false
var _say_end := []
var _board := BallScore.new()
var _bots: BallSense
var _late := false


func _init() -> void:
	round_time = 150.0
	returns = true
	away = 2.0
	own_score = true
	marks_sides = true
	_board.mode = self


## People first, then bots to whichever side is short. When it is odd the people's side gets the extra one.
func side_of(seat: int, setup: MatchSetup) -> int:
	return share_out(seat, setup)


static func share_out(seat: int, setup: MatchSetup) -> int:
	var sides := [0, 0]
	var side := 0
	for index in seat + 1:
		if index < setup.people.size():
			# Two on one side need a bot to play against.
			side = 0 if setup.teams and setup.bots else index % 2
		elif sides[0] == sides[1]:
			side = 0 if index == setup.size() - 1 else 1
		else:
			side = 0 if sides[0] < sides[1] else 1
		sides[side] += 1
	return side


## Goals to win.
func target() -> int:
	return maxi(1, game.setup.wins)


func begin_match() -> void:
	park = game.arena as BallPark
	if park == null:
		# Tests on a plain floor: still a match, only without goals.
		return
	ball = park.ball
	ball.kicked.connect(_on_kicked)
	ball.saved.connect(func(by: Fighter) -> void: _count(by, "saves"))
	ball.denied.connect(func(who: Fighter) -> void: _count(who, "saved_against"))
	_bots = BallSense.new(self)
	var marks := TeamMarks.new()
	park.add_child(marks)
	marks.follow(game)


func begin_round() -> void:
	score = [0, 0]
	goals_made.clear()
	golden = false
	golden_age = 0.0
	goal_age = 9.0
	_played = 0.0
	_gates_at = GATES_FIRST
	_told_gates = false
	_still = 0.0
	_last_scorer = null
	_ending = false
	_late = false
	_say_end = []
	game.wins.fill(0)
	game.worst_gap.fill(0)
	if park == null:
		return
	for team in 2:
		var side := side_members(team)
		for place in side.size():
			var spot := park.kickoff(team, place, side.size())
			side[place].spawn(spot.origin, atan2(spot.basis.z.x, spot.basis.z.z))
	_bots.reset()
	_to_drop(0.75)


func end_round() -> void:
	stage = Stage.DROP


func side_members(team: int) -> Array[Fighter]:
	return game.fighters.filter(func(fighter: Fighter) -> bool: return fighter.team == team)


# ---- The game ---------------------------------------------------------------------------

func tick(delta: float) -> void:
	_board.advance(delta)
	if park == null:
		return
	if golden:
		golden_age += delta
		game.clock = maxf(game.clock, 60.0)
	match stage:
		Stage.DROP:
			game.clock += delta
			_left -= delta
			_hang()
			if _left <= 0.0:
				_let_go()
		Stage.PLAY:
			_played += delta
			park.spring_ball()
			_run_gates()
			_watch_ball(delta)
			_watch_line()
			if not _late and not golden and game.clock < 30.0 and game.clock > 20.0:
				_late = true
				Bus.arena_warning.emit(&"late", "30 seconds left!")
		Stage.GOAL:
			game.clock += delta
			goal_age += delta
			_left -= delta
			if _left <= 0.0:
				if _ending:
					_finish()
				else:
					_to_drop(DROP)


func _to_drop(seconds: float) -> void:
	stage = Stage.DROP
	_left = seconds
	ball.place(Vector3(0, DROP_HIGH, 0))
	ball.hold(true)
	ball.look.shown = true
	ball.look.swell = 0.01


## It swells up over the centre spot, so everybody sees where it will land.
func _hang() -> void:
	var t := clampf(1.0 - _left / 0.7, 0.0, 1.0)
	ball.look.swell = Look.ease_back(t) if t > 0.0 else 0.01


func _let_go() -> void:
	stage = Stage.PLAY
	_still = 0.0
	ball.look.swell = 1.0
	ball.hold(false)
	ball.place(Vector3(0, DROP_HIGH, 0), Vector3(randf_range(-0.4, 0.4), -3.0, randf_range(-0.6, 0.6)))
	Bus.mode_moment.emit(&"whistle", Vector3(0, 1.5, 0), 0.5)


func _watch_line() -> void:
	var at := ball.global_position
	if absf(at.x) < ParkMap.line + OVER or absf(at.z) > ParkMap.wide + 0.6 or at.y > ParkMap.bar + 0.8:
		return
	_goal(0 if at.x > 0.0 else 1)


func _goal(team: int) -> void:
	stage = Stage.GOAL
	goal_age = 0.0
	goal_team = team
	score[team] += 1
	var speed := ball.linear_velocity.length()
	var scorer := ball.last_of[team] if ball.last_at[team] > ball.now - CREDIT or ball.last_by == ball.last_of[team] else null
	var own := scorer == null and ball.last_by != null and ball.last_by.team != team
	var fool := ball.last_by if own else null
	_last_scorer = scorer
	goals_made.append({team = team, by = scorer if scorer else fool, own = own, at = _played})
	if own:
		goal_word = "OWN GOAL!"
		goal_line = String(OWN_JOKES.pick_random()) % _name(fool)
		fool.skin.set_mood(&"sad", 3.0)
	else:
		goal_word = "GOAL!"
		goal_line = _name(scorer) if scorer else BallScore.NAMES[team]
		if speed > 17.0:
			goal_word = "WHAT A SHOT!"
	if scorer or fool:
		_count(scorer if scorer else fool, "own_goals" if own else "goals")
	_board.scored(team)
	for fighter in game.fighters:
		game.wins[fighter.seat] = score[fighter.team]
		var behind := score[1 - fighter.team] - score[fighter.team]
		game.worst_gap[fighter.seat] = maxi(game.worst_gap[fighter.seat], behind)
		if fighter.team == team:
			fighter.skin.set_mood(&"happy", 2.6)
	_ending = golden or score[team] >= target()
	_left = LAST_CELEBRATE if _ending else CELEBRATE
	ball.catch_in_net()
	var goal := park.goals[1 - team]
	goal.swallow(ball.global_position, speed)
	goal.feel(false, 2.4)
	park.goals[team].feel(true, 2.4)
	park.look.burst(goal.global_position, team)
	park.look.cheer(team, 3.0)
	park.look.gasp()
	park.look.wave()
	_jolt(0.4)
	if game.tempo:
		game.tempo.slow_motion(0.3, 1.15)
	var star := scorer if scorer else fool
	if star and game.camera and game.camera.has_method(&"push_in") and not star.is_limp() and not game.fallen.has(star):
		# First the net, then whoever did it.
		get_tree().create_timer(0.75, false, false, true).timeout.connect(func() -> void:
			if stage == Stage.GOAL and is_instance_valid(star) and not game.fallen.has(star):
				game.camera.call(&"push_in", star, 1.05))
	Bus.mode_moment.emit(&"goal", ball.global_position, 1.0)
	Bus.mode_moment.emit(&"crowd_goal" if not own else &"crowd_laugh", Vector3(0, 2, -10), 0.4)


func _finish() -> void:
	var team := 0 if score[0] > score[1] else 1
	var best := _last_scorer if _last_scorer and _last_scorer.team == team else side_members(team)[0]
	# One game is the whole match, however few goals it took.
	for fighter in game.fighters:
		game.wins[fighter.seat] = game.setup.wins - 1 if fighter.team == team else mini(score[fighter.team], game.setup.wins - 1)
	_say_end = [_banner(team), "%d - %d" % [maxi(score[0], score[1]), mini(score[0], score[1])], BallScore.INKED[team].lerp(Color.WHITE, 0.15)]
	park.look.cheer(team, 8.0)
	park.look.burst(Vector3(-8, 0, 0), team)
	Bus.mode_moment.emit(&"whistle_end", Vector3(0, 1.5, 0), 0.8)
	game.finish_round(best)
	for fighter in game.fighters:
		game.wins[fighter.seat] = score[fighter.team]


func time_up() -> void:
	if golden or stage != Stage.PLAY:
		return
	if score[0] != score[1]:
		_finish()
		return
	golden = true
	golden_age = 0.0
	_played = 0.0
	_gates_at = GOLDEN_GATES
	_told_gates = false
	for goal in park.goals:
		goal.slide(false)
	Bus.mode_moment.emit(&"golden", Vector3(0, 2, 0), 0.9)
	_to_drop(2.4)


func _run_gates() -> void:
	var t := _played - _gates_at
	if t > -1.3 and not _told_gates:
		_told_gates = true
		Bus.arena_warning.emit(&"gates", "The goals open wide!")
		Bus.mode_moment.emit(&"gate_warn", Vector3(0, 2, 0), 0.4)
		for goal in park.goals:
			goal.feel(true, 1.6)
	if t < 0.0:
		return
	var is_open := golden or t < GATES_OPEN
	for goal in park.goals:
		if (goal._wanted > 0.5) != is_open:
			goal.slide(is_open)
			Bus.mode_moment.emit(&"gate_slide", goal.global_position, 0.5)
	if not is_open:
		_gates_at += GATES_EVERY
		_told_gates = false


## Never let it lie: forgotten in a corner, or somehow outside, a fresh one drops in the middle.
func _watch_ball(delta: float) -> void:
	var at := ball.global_position
	var lost := at.y < -1.5 or at.y > 12.0 or absf(at.x) > ParkMap.line + 4.0 or absf(at.z) > ParkMap.side + 1.5
	_still = _still + delta if ball.linear_velocity.length() < 0.5 else 0.0
	if lost or _still > 7.0:
		_to_drop(0.8)


func _count(by: Fighter, what: String) -> void:
	if game.tally:
		game.tally._add(by, what)


func _on_kicked(by: Fighter, _move: StringName, speed: float) -> void:
	_count(by, "shots")
	if not by.is_bot and game.players:
		var hard := clampf(speed / 20.0, 0.2, 1.0)
		game.players.buzz(by.seat, 0.3 + 0.4 * hard, 0.75 * hard, 0.05 + 0.10 * hard)
	if speed > 15.5 and game.tempo and not by.is_bot:
		game.tempo.hit_stop(0.05)
	if speed > 15.5:
		_jolt(0.16 if by.is_bot else 0.26)
	# On its way in, hard: the crowd holds its breath.
	var way := ParkMap.goal_way(by.team)
	if speed > 12.0 and ball.linear_velocity.x * way > 9.0:
		park.look.gasp()
		park.look.cheer(by.team, 0.7, 0.45)


func _jolt(strength: float) -> void:
	if game.camera and game.camera.has_method(&"jolt"):
		game.camera.call(&"jolt", strength)


# ---- Coming back ------------------------------------------------------------------------

## Behind the play on their own half, on the side away from the ball.
func return_spot(fighter: Fighter) -> Transform3D:
	if park == null:
		return super(fighter)
	var way := ParkMap.goal_way(fighter.team)
	var best := Vector3(-way * 7.6, 0.02, 0.0)
	var most := -INF
	for z: float in [-3.6, 0.0, 3.6]:
		for x: float in [6.2, 8.2]:
			var spot := Vector3(-way * x, 0.02, z)
			var room := 5.0
			for other in game.living():
				if other != fighter:
					room = minf(room, other.center().distance_to(spot))
			for thing in ParkMap.spots("bumpers") + ParkMap.spots("springs"):
				room = minf(room, thing.distance_to(spot) - 0.4)
			if room > most:
				most = room
				best = spot
	return Transform3D(Basis(Vector3.UP, way * PI * 0.5), best)


# ---- For bots, the camera and the screen ------------------------------------------------

func wish(fighter: Fighter) -> Dictionary:
	return _bots.wish(fighter) if _bots else {}


## The goal the ball is going to, whole, and as much of the other half as it takes to see who is free.
## In the middle of the field it is a bit of both, so the picture glides along with the ball.
func watch_points() -> PackedVector3Array:
	if park == null:
		return PackedVector3Array()
	var where := clampf(ball.global_position.x / ParkMap.line, -1.0, 1.0) if ball and ball.is_inside_tree() and ball.global_position.is_finite() else 0.0
	var right := (ParkMap.line + 1.0) * lerpf(0.52, 1.0, smoothstep(-0.35, 0.55, where))
	var left := (ParkMap.line + 1.0) * lerpf(0.52, 1.0, smoothstep(-0.35, 0.55, -where))
	var out := PackedVector3Array([Vector3(-left, 0.2, 2.4), Vector3(right, 0.2, 2.4), Vector3(-left, 2.6, -2.4), Vector3(right, 2.6, -2.4), Vector3(0, 0.0, ParkMap.side - 1.6), Vector3(0, 0.6, 1.0 - ParkMap.side)])
	if ball and ball.is_inside_tree() and ball.global_position.is_finite():
		out.append(Vector3(clampf(ball.global_position.x, -ParkMap.line, ParkMap.line), clampf(ball.global_position.y, 0.0, 5.0), clampf(ball.global_position.z, -ParkMap.side, ParkMap.side)))
	return out


func draw(hud: Hud) -> void:
	if _say_end:
		# After the hud's own line, which does not know the sides' names.
		hud.say(_say_end[0], 2.6, _say_end[1], _say_end[2])
		_say_end = []
	if ball:
		_board.draw(hud)


func draw_in(hud: Hud, seat: int) -> void:
	if ball and game.phase == Match.Phase.FIGHT and stage == Stage.PLAY and not ball.held:
		_board.arrows(hud, seat)


func headline() -> String:
	var team := 0 if score[0] > score[1] else 1
	return "%s %d - %d" % [_banner(team), score[team], score[1 - team]]


## "You two win!" when the people play together, "P1 wins!" when they do not.
func _banner(team: int) -> String:
	var people := side_members(team).filter(func(fighter: Fighter) -> bool: return not fighter.is_bot)
	if people.size() == 2:
		return "You two win!"
	if people.size() == 1 and game.setup.people.size() == 2:
		return "P%d's side wins!" % (people[0].seat + 1)
	if people.size() == 1:
		return "You win!"
	return "%s win!" % BallScore.NAMES[team]


func _name(fighter: Fighter) -> String:
	if fighter == null:
		return ""
	return "%s (P%d)" % [game.name_of(fighter), fighter.seat + 1] if not fighter.is_bot else game.name_of(fighter)
