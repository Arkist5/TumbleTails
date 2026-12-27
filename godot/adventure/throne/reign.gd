class_name Reign
## The pattern, clock and crown stitches of the three acts. Choose
## attacks only at the end of a move so a dodged paw cannot home in.
## No controls, random numbers, viewports or sound live in this part.

const K := RoyalMove.Kind
const PAIR := .382
# Solo then pair in each row. On Hard a volley of quick jabs alone
# takes a second opening. A reflected star or linked blow buys time.
const STITCHES := [
	[4,6,7], [7,9,11],
	[5,8,10], [8,12,15],
]
const PATTERNS := [
	[[K.SLAM,K.SLAM,K.ROAR], [K.SLAM,K.ROAR,K.SLAM]],
	[[K.SWEEP,K.SHOWER,K.ROAR], [K.SHOWER,K.ROAR,K.SWEEP]],
	[[K.SHOWER,K.SLAM,K.SWEEP,K.ROAR], [K.SWEEP,K.ROAR,K.SLAM,K.SHOWER]],
]

var cue: RoyalMove
var clock := .0
var act := 0
var circuit := 0
var beat_index := 0
var stage: RoyalCourt
var deck: RosetteDeck
var team_size := 0
var harder := false
var lane := -1
var capacity := 0
var stitches := 0
var pairings := 0
var parries := 0
var openings := 0
var strikes := 0
var torn := 0
var hand := -1.
var target := 0
var won := false
var paired := false
var _last_seat := -1
var _last_hit := -INF
var _pair_at := -INF
var _order: Array = []


func start(court: RoyalCourt, seats: int, hard: bool) -> void:
	stage = court
	deck = stage.court
	team_size = seats
	harder = hard
	lane = 0
	pairings = 0
	parries = 0
	openings = 0
	strikes = 0
	torn = 0
	hand = -1.
	target = 0
	won = false
	paired = false
	_last_seat = -1
	_last_hit = -INF
	_pair_at = -INF
	clock = .0
	cue = RoyalMove.new(K.SALUTE,0,hard,Vector3.BACK*10.,.0)
	_begin(0)


func _begin(number: int) -> void:
	act = number
	circuit = 0
	capacity = STITCHES[(2 if harder else 0) + team_size-1][act]
	stitches = capacity
	_order_moves()


func _order_moves() -> void:
	beat_index = 0
	_order = PATTERNS[act][circuit%2].duplicate()
	if harder and act>0:
		_order.insert(1 if act==1 else 2,K.SLAM)
	_order.append(K.BOW)


func exposed() -> bool:
	return cue.window(clock) and stitches>0


func over() -> bool:
	return not won and (clock>=cue.length or stitches==0)


func advance(dt: float) -> void:
	clock = minf(cue.length,clock+dt)
	if cue.kind==K.BOW:
		var grace := 1.-smoothstep(cue.length-.321,cue.length,clock)
		var bright := smoothstep(cue.due-.135,cue.due+cue.hold,clock)
		deck.light(lane,bright*grace,clock)


## Return the number of stitches actually undone. The collision sweep
## already makes a second hit by the other limb of one kick impossible.
func strike(seat: int, technique: StringName, force: float) -> int:
	paired = false
	if not exposed():
		return 0
	var double := (technique==&"haymaker" and force>=8.6) or (technique==&"dropkick" and force>=10.2)
	var base := 2 if double else 1
	var linked := stitches>base and _last_seat!=seat and clock-_last_hit<=PAIR and clock-_pair_at>.72
	var amount := mini(stitches,base+int(linked))
	strikes += 1
	if linked:
		paired = true
		_pair_at = clock
		pairings += 1
	_last_seat = seat
	_last_hit = clock
	stitches -= amount
	return amount


func returned() -> int:
	# A perfect block can set up a single finishing blow. The last
	# thread must be pulled from the open crown by a player.
	if cue.kind!=K.SHOWER:
		return 0
	parries += 1
	var removed := mini(1,maxi(0,stitches-1))
	stitches -= removed
	return removed


func next(players: Array[Vector3]) -> void:
	var facing := cue.facing
	clock = .0
	stage.hide_marks()
	stage.socket(false)
	deck.light(-1,.0)
	if cue.kind==K.BOW:
		var at := cue.goal
		if stitches>0:
			circuit += 1
			_order_moves()
			cue = RoyalMove.new(K.RISE,act,harder,at,facing,hand)
		elif act<2:
			_begin(act+1)
			cue = RoyalMove.new(K.TEAR,act,harder,at,facing,hand)
			_unpick()
		else:
			cue = RoyalMove.new(K.UNRAVEL,act,harder,at,facing,hand)
			won = true
		return
	if won:
		return
	var kind: RoyalMove.Kind = _order[beat_index]
	beat_index += 1
	var aim := point_for(0,players)
	if kind==K.BOW:
		_last_seat = -1
		_last_hit = -INF
		_pair_at = -INF
		openings += 1
		if players.size()==2:
			var pair := players[0].normalized()+players[1].normalized()
			if pair.length_squared()>.45:
				aim = pair
		lane = deck.nearest_lane(aim)
		deck.light(lane,.0)
		aim = deck.drawers[lane].position
	elif kind in [K.SLAM,K.SWEEP]:
		hand *= -1.
		target += 1
	if kind in [K.SHOWER,K.SLAM,K.SWEEP] and act==2:
		_fray(aim)
	var first := act==0 and circuit==0 and (beat_index==1 or kind!=K.SLAM)
	cue = RoyalMove.new(kind,act,harder,aim,facing,hand,first)


func point_for(index: int, players: Array[Vector3]) -> Vector3:
	var where := deck.drawers[lane].rest.origin
	if players:
		where = players[(index+target)%players.size()].slide(Vector3.UP)
	if where.length()<.03:
		return Vector3.BACK*6.8
	return where.normalized()*clampf(where.length(),2.66,15.41)


## First take the corners in pairs. The second tantrum sweeps all the
## way round the rim. Lead with the pieces behind the players.
func _unpick() -> void:
	var n := 0
	for turn_ in 16:
		if act==1 and turn_%4>=2 and not (harder and turn_ in [2,10]):
			continue
		var slot := (lane*2+turn_+7)%16
		if deck.mark(8+slot,cue.due+n*.089):
			n += 1
			torn += 1


## In the last act the king tears out alternate petals, never two
## neighbours. Keep at least five broad approaches to the centre.
func _fray(aim: Vector3) -> void:
	var budget := 3 if harder or circuit>0 else 2
	if torn>=16+budget or not deck.outside_clear():
		return
	var best := -1
	var score := -INF
	for i in 8:
		if not deck.drawers[i].available() or deck.drawers[i].state!=RosetteDeck.Condition.SAFE:
			continue
		if not deck.drawers[(i+1)%8].available(10.) or not deck.drawers[(i+7)%8].available(10.):
			continue
		var near := deck.drawers[i].out.dot(aim.normalized())
		var value := near if torn>16 else -near
		if value>score:
			best = i
			score = value
	if best>=0 and deck.mark(best,1.96 if harder else 2.46):
		torn += 1
