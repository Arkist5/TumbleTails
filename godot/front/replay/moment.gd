class_name ReplayMoment
extends RefCounted
## Finds the blow that ended a round on the tape and says how much it deserves to be seen again.

## An ordinary round is replayed from this many points on.
const SPECIAL := 1.0
## The same right after another replay.
const SPECIAL_AGAIN := 1.7
## A blow this many seconds before the fall had little to do with it: they were back on their feet.
const STALE := 2.4

var victim := -1
var by := -1
## When it landed and when the victim was out, on the tape's clock.
var at := 0.0
var out_at := 0.0
var move: StringName = &"fall"
var power := 0.0
var point := Vector3.ZERO
var way := Vector3.ZERO
var points := 0.0
## Paw Ball: which side scored.
var team := -1
## An action inside a round instead of its last fall. The subject of
## the shot can be the hero, e.g. a player who made a brilliant save.
var action := false
var family := &"out"
var credit := -1
var caption := ""
## A movie saved from a later act must start on that act's theme.
var score_track := ""
var lead := 0.8
var after := 1.3
## An opponent outside the fighter roster. Its recorded transform is
## in arena space. Replays never consult its live position.
var subject: Node3D
var tracer: Node3D
var finale := false


static func beat(seat: int, when: float, move_name: StringName, what: String, group: StringName, value: float) -> ReplayMoment:
	var m := ReplayMoment.new()
	m.victim = seat
	m.credit = seat
	m.at = when
	m.out_at = when
	m.move = move_name
	m.action = true
	m.caption = what
	m.family = group
	m.points = value
	return m


func window_end() -> float:
	if team >= 0:
		return out_at + 0.6
	if not action and out_at > at + 0.2:
		return out_at - 0.02
	if not action and move != &"bomb":
		return out_at + 0.45
	return maxf(at + after, out_at)


func window(tape: ReplayTape) -> Vector2:
	var start := maxf(at - (0.5 if team >= 0 else lead), tape.starts_at())
	return Vector2(start, minf(window_end(), tape.now))


## Asked at the very end of a round. Null when there is nothing worth looking at.
static func find(tape: ReplayTape, loser: int, floor_height: float) -> ReplayMoment:
	if loser < 0:
		return null
	var moment := ReplayMoment.new()
	moment.victim = loser
	moment.out_at = tape.now
	var outs := 0
	for event in tape.events:
		if event[1] == &"out":
			if event[2][0] == loser:
				moment.out_at = event[0]
			outs += 1
	# The round was given away, or whoever went last went long ago.
	if tape.now - moment.out_at > 0.7 or not tape.is_seen(loser, moment.out_at - 0.15):
		return null
	# In Tick-Tock Tail it is the bomb that puts them out.
	for event in tape.events:
		if event[1] == &"arena" and event[2][0] == &"bomb" and tape.now - event[0] < 0.2:
			moment.at = event[0]
			moment.out_at = event[0]
			moment.move = &"bomb"
			moment.power = 14.0
			moment.point = event[2][1]
			moment.points = 0.6
			return moment if moment.at > tape.starts_at() + 0.6 else null
	var blow: Array = []
	for event in tape.events:
		if event[1] != &"blow" or event[2][0] != loser or event[0] > moment.out_at:
			continue
		# The last real blow counts, or the hardest of a flurry.
		if blow.is_empty() or event[2][3] > 4.0 and (event[0] - blow[0] > 0.5 or event[2][3] >= blow[2][3]):
			blow = event
	if blow.is_empty() or moment.out_at - blow[0] > STALE:
		moment._find_slip(tape, floor_height)
		return moment if moment.at > tape.starts_at() + 0.3 else null
	moment.at = blow[0]
	moment.by = blow[2][1]
	moment.move = blow[2][2]
	moment.power = blow[2][3]
	moment.point = blow[2][4]
	moment.way = blow[2][5]
	if moment.at < tape.starts_at() + 0.15:
		return null
	moment._judge(tape, outs)
	return moment


## The goal that won a game of Paw Ball: the shot, and the ball going in. Null if time ran out instead.
static func find_goal(tape: ReplayTape, side: int) -> ReplayMoment:
	var moment := ReplayMoment.new()
	var goal: Array = []
	for event in tape.events:
		if event[1] == &"goal":
			goal = event
	if goal.is_empty() or goal[2][2] != side or not tape.is_seen(ReplayTape.BALL, goal[0]):
		return null
	moment.victim = ReplayTape.BALL
	moment.by = goal[2][0]
	moment.team = side
	moment.family = &"goal"
	moment.credit = moment.by
	moment.caption = "Wrong end!" if goal[2].size() > 4 and goal[2][4] else "Back of the net"
	moment.move = &"goal"
	moment.point = goal[2][1]
	moment.power = goal[2][3]
	moment.out_at = goal[0]
	moment.at = goal[0] - 0.3
	for event in tape.events:
		if event[1] == &"shot" and event[2][0] == moment.by and event[0] < goal[0] and event[0] > goal[0] - 1.7:
			moment.at = event[0]
			moment.move = &"shot"
	return moment if moment.at > tape.starts_at() + 0.3 else null


## Nobody hit them: the moment is when they went over the edge.
func _find_slip(tape: ReplayTape, floor_height: float) -> void:
	var time := out_at
	while time > tape.starts_at() and tape.middle(victim, time).y < floor_height + 0.2:
		time -= 0.05
	at = time


func _judge(tape: ReplayTape, outs: int) -> void:
	var from := tape.middle(victim, at)
	var last := tape.middle(victim, minf(out_at, at + 1.6))
	var far := Vector2(last.x - from.x, last.z - from.z).length()
	var high := 0.0
	for step in 12:
		high = maxf(high, tape.middle(victim, minf(at + step * 0.1, out_at)).y - from.y)
	match move:
		&"bell":
			points += 1.1
		&"prop":
			points += 0.7
		&"toy_mallet", &"toy_glove", &"toy_chicken", &"toy_cushion", &"toy_magnet", &"toy_rocket", &"toy_skates", &"toy_ice", &"toy_bowl":
			points += 0.6
		_:
			if by < 0:
				points += 0.8
	points += clampf((far - 6.0) / 7.0, 0.0, 0.8) + clampf((high - 1.4) / 2.5, 0.0, 0.8)
	points += clampf((power - 10.0) / 6.0, 0.0, 0.5)
	# Two over the edge almost together.
	var near := 0
	for event in tape.events:
		if event[1] == &"out" and event[2][0] != victim and out_at - event[0] < 1.0:
			near += 1
	points += 0.8 * near
	# Something in the arena went off beside them.
	for event in tape.events:
		if event[1] == &"arena" and absf(event[0] - at) < 0.25 and event[2][2] > 0.4 and (event[2][1] as Vector3).distance_to(from) < 3.0:
			points += 0.4
			break
