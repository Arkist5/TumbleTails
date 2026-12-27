extends SceneTree
## Exercise the director separately from the players' tactics. A missed
## window must leave a way through all three acts on the remaining floor.

var kit: RefCounted
var stage: Node3D
var deck: Node3D
var plan: RefCounted
var kinds: Dictionary
var illegal := 0
var lost_lane := 0
var trapped := 0
var unfinished := 0
var windows := 0
var tested := 0
var quickest := INF
var longest := .0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"royal_rules")
	stage = load("res://adventure/throne/throne.tscn").instantiate()
	root.add_child(stage)
	stage.set_physics_process(false)
	deck = stage.court
	plan = load("res://adventure/throne/reign.gd").new()
	kinds = load("res://adventure/throne/royal_move.gd").Kind
	var ordinary := Vector3.BACK*6.5
	var together: Array[Vector3] = [ordinary,ordinary+Vector3.RIGHT]
	plan.start(stage,2,true)
	kit.check(plan.strike(0,&"haymaker",14.)==0 and plan.returned()==0,"the greeting never costs a stitch")
	while plan.cue.kind!=kinds.BOW:
		plan.next(together)
	var open_at: float = plan.cue.due+plan.cue.hold
	plan.advance(open_at-.01)
	kit.check(plan.strike(0,&"kick",11.)==0 and not plan.exposed(),"cannot score through the crown slam")
	plan.advance(.011)
	kit.check(plan.strike(1,&"punch",22.)==1 and not plan.paired,"a fast jab still counts once")
	plan.advance(.154)
	kit.check(plan.strike(0,&"dropkick",10.2)==3 and plan.paired,"the other player’s dropkick links in time")
	plan.advance(.152)
	kit.check(plan.strike(1,&"haymaker",8.6)==2 and not plan.paired,"a single bonus per combination")
	plan.advance(.67)
	kit.check(plan.strike(0,&"punch",7.)==1 and not plan.paired and plan.stitches==1,
			"late punches do not link")
	plan.advance(.16)
	kit.check(plan.strike(1,&"punch",7.)==1 and not plan.paired and plan.over(),
			"the last stitch never advertises a bonus it cannot pay")
	kit.check(plan.strike(1,&"punch",7.)==0 and plan.stitches==0,"the same window cannot pay twice")
	plan.next(together)
	kit.check(plan.cue.kind==kinds.TEAR and plan.act==1 and plan.torn==10,"first Hard tear")
	while plan.cue.kind!=kinds.SHOWER:
		plan.next(together)
	plan.stitches = 2
	kit.check(plan.returned()==1 and plan.returned()==0 and plan.stitches==1,"a star cannot deliver the last hit")
	for hard in [false,true]:
		for seats in [1,2]:
			for i in 48:
				_round(i,seats,hard)
	print("  ",tested," attacks, ",windows," vulnerable windows. Shortest to longest window ",snappedf(quickest,.001)," to ",snappedf(longest,.001))
	kit.check(not illegal and windows==192*6,"all 192 fights cycle through three missed openings and three victories")
	kit.check(not lost_lane and not trapped,"loaded drawers always connect back to the centre and the crown")
	kit.check(not unfinished,"all rehearsals end in a clean hat drop")
	stage.queue_free()
	await kit.frames(3)
	await kit.finish()


func _round(i: int, seats: int, hard: bool) -> void:
	stage.begin_round()
	plan.start(stage,seats,hard)
	var sequence := 0
	var order := 0
	var players: Array[Vector3] = []
	while not plan.won and order<80:
		var move: RefCounted = plan.cue
		tested += 1
		if plan.strike(0,&"punch",8.)!=0 or plan.clock!=.0 or stage.jewel.enabled:
			illegal += 1
		if move.kind==kinds.BOW:
			windows += 1
			if plan.act!=sequence/2 or plan.circuit!=sequence%2:
				illegal += 1
			if not deck.safe(move.goal+move.goal.normalized(),move.length,.72) or deck.mark(plan.lane,.2):
				lost_lane += 1
			var open: float = move.due+move.hold
			plan.advance(open+.001)
			var span: float = move.length-open
			quickest = minf(quickest,span)
			longest = maxf(longest,span)
			if not plan.exposed() or span<2.44 or span>3.41:
				illegal += 1
			if sequence%2:
				for n in 17:
					if plan.stitches>0:
						plan.strike(n%seats,&"punch",6.)
				if not plan.over():
					illegal += 1
			else:
				plan.advance(span)
				if plan.exposed() or plan.strike(0,&"punch",6.)!=0:
					illegal += 1
			sequence += 1
		else:
			plan.advance(move.length)
		for n in 10:
			deck.advance(move.length/10.)
		players.clear()
		var a := TAU*i/48.+order*.92
		if (i+order)%18!=0:
			players.append(deck.polar(a,3.52 if i%3==0 else 8.92))
			if seats==2:
				players.append(deck.polar(a+TAU*(i%17)/17.,7.3))
		plan.next(players)
		order += 1
	if not plan.won or plan.cue.kind!=kinds.UNRAVEL or sequence!=6 or deck.gone!=19:
		unfinished += 1
	var clear := 0
	for index in 8:
		var open: bool = deck.drawers[index].available()
		if open:
			clear += 1
		if not deck.safe(deck.polar(index*PI/4.,deck.ROAD)) or (not open and not deck.drawers[(index+1)%8].available()):
			trapped += 1
	if clear<5:
		trapped += 1
