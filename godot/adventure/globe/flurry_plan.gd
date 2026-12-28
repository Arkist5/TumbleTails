class_name FlurryPlan
## Order of attacks, act by act, and how much fight is left in him.
## No input, sound, drawing or random numbers here.

const K := FlurryMove.Kind
const PAIR := .4
## Solo, then pair. Hard underneath.
const GRIT := [[7,10,12],[10,13,16],[8,10,12],[13,17,20]]
const ORDER := [
	[[K.LEAP,K.THROW,K.SLIDE],[K.THROW,K.LEAP,K.SLIDE]],
	[[K.TIP,K.THROW,K.LEAP,K.SLIDE],[K.LEAP,K.TIP,K.THROW,K.SLIDE]],
	[[K.THROW,K.TIP,K.LEAP,K.LEAP,K.SLIDE],[K.TIP,K.THROW,K.SLIDE,K.LEAP,K.SLIDE]],
]

var move: FlurryMove
var clock := .0
var act := 0
var grit := 1
var capacity := 1
var hard := false
var seats := 1
var won := false
var paired := false
var giants := [0,0,0]
var _queue: Array = []
var _round := 0
var _turn := 0
var _side := 1.
var _last_seat := -1
var _last_at := -INF


func start(crew: int, expert: bool) -> void:
	seats = crew
	hard = expert
	won = false
	giants = [0,0,0]
	_turn = 0
	_side = 1.
	_begin(0)
	move = FlurryMove.new(K.GREET,0,hard,Vector3.ZERO,Vector3.BACK,.0)
	clock = .0


func _begin(number: int) -> void:
	act = number
	capacity = GRIT[(2 if hard else 0)+seats-1][act]
	grit = capacity
	_round = 0
	_queue = []


func advance(dt: float) -> void:
	clock = minf(move.length,clock+dt)


func over() -> bool:
	return clock>=move.length


func exposed() -> bool:
	return move.window(clock) and grit>0


func here() -> Vector3:
	return move.spot(clock).slide(Vector3.UP)


func heading() -> float:
	if move.kind==K.TIP and clock>move.due:
		return move.yaw+PI
	return move.yaw


## Worth 1, 2 or 3 by size, one more with a friend inside.
func pelt(size: float, passenger: bool) -> int:
	if won or grit<=0 or move.aloft(clock) or move.kind in [K.GREET,K.SHAKE,K.SURRENDER]:
		return 0
	var worth := (3 if size>=SnowBall.GIANT else (2 if size>=.85 else 1))+int(passenger)
	if size>=SnowBall.GIANT:
		giants[act] += 1
	worth = mini(worth,grit)
	grit -= worth
	return worth


func punch(seat: int, move_id: StringName, power: float) -> int:
	paired = false
	if not exposed():
		return 0
	var strong := (move_id==&"haymaker" and power>=8.6) or (move_id==&"dropkick" and power>=10.2)
	var worth := 2 if strong else 1
	if _last_seat>=0 and _last_seat!=seat and clock-_last_at<=PAIR and grit>worth:
		paired = true
		worth += 1
	_last_seat = seat
	_last_at = clock
	worth = mini(worth,grit)
	grit -= worth
	return worth


func daze(briefly := false) -> void:
	var yaw := move.picture(clock,.0).yaw as float
	var at := here()
	# A thump at the very edge leaves him sitting well inside, facing the middle.
	if at.length()>9.4:
		at = at.normalized()*9.4
		yaw = atan2(-at.x,-at.z)
	_begin_move(FlurryMove.new(K.DAZED,act,hard,at,at,yaw))
	if briefly:
		move.shorten()


func _begin_move(to: FlurryMove) -> void:
	move = to
	clock = .0
	_last_seat = -1


func next(crew: Array[Vector3]) -> void:
	var at := here()
	var yaw := heading()
	if grit<=0:
		if act==2:
			won = true
			_begin_move(FlurryMove.new(K.SURRENDER,act,hard,at,at,yaw))
		else:
			_begin(act+1)
			_begin_move(FlurryMove.new(K.SHAKE,act,hard,at,at,yaw))
		return
	if move.kind==K.SLIDE:
		daze(true)
		return
	if move.kind==K.DAZED:
		_begin_move(FlurryMove.new(K.RISE,act,hard,at,at,yaw))
		return
	if _queue.is_empty():
		_queue = ORDER[act][_round%2].duplicate()
		_round += 1
	var kind: K = _queue.pop_front()
	_turn += 1
	_side = -_side
	var aim := target(_turn,crew)
	if kind==K.TIP:
		# Tip from the far side, so there is time to find a candy cane.
		aim = -aim if aim.length()>2. else Vector3.BACK.rotated(Vector3.UP,_turn*2.1)
	_begin_move(FlurryMove.new(kind,act,hard,at,aim,yaw,_side))


func target(n: int, crew: Array[Vector3]) -> Vector3:
	if crew.is_empty():
		return Vector3.BACK*6.
	return crew[n%crew.size()].slide(Vector3.UP).limit_length(12.6)
