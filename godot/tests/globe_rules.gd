extends SceneTree
## Flurry's promises: fair warnings, worth by size, one daze per giant, a
## friend inside counts, guard holds on a tipped globe, and he always gives in.

var kit: RefCounted
var trip: Node
var plan: RefCounted
var stage: Node
var move: GDScript
var K: Dictionary
var Ball: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"globe_rules")
	move = load("res://adventure/globe/flurry_move.gd")
	Ball = load("res://adventure/globe/snow_ball.gd")
	K = move.Kind
	await kit.open_game()
	_warnings()
	_worth()
	for i in 5:
		kit.main.passport.stamp(i,false,2,0,79 if i==2 else 78990)
	if not await kit.fight([3,2],[],{mode=&"adventure",arena=5,teams=true,level=1,wins=1,toys=false}):
		kit.check(false,"enter the snow globe")
		await kit.finish()
		return
	trip = kit.main.game.mode
	plan = trip.plan
	stage = trip.stage
	kit.check(kit.main.sound.music.track=="music_globe" and plan.act==0 and plan.capacity==10,"Act I: his own tune, ten to take off as a pair")
	await _rolling()
	await _launch()
	await _scooped()
	await _friend_inside()
	await _parry()
	await _tip()
	await _ending()
	for id: StringName in [&"snow_rolled",&"snow_return",&"snow_mail",&"snow_boop"]:
		kit.check(kit.main.book.earned.has(id),"sticker: %s"%id)
	await kit.finish()


func _warnings() -> void:
	var fair := true
	for hard: bool in [false,true]:
		for act in 3:
			for kind: int in [K.LEAP,K.TIP,K.SLIDE]:
				fair = fair and move.new(kind,act,hard,Vector3.ZERO,Vector3.BACK*7.,.0).due>=1.2
			var lob: RefCounted = move.new(K.THROW,act,hard,Vector3.ZERO,Vector3.BACK*7.,.0)
			fair = fair and lob.due+lob.flight>=1.2
	kit.check(fair,"at least 1.2 s of warning in every act, Normal and Hard")


func _worth() -> void:
	var p: RefCounted = load("res://adventure/globe/flurry_plan.gd").new()
	p.start(1,false)
	kit.check(p.pelt(1.36,false)==0,"he can't be hit while saying hello")
	p.move = move.new(K.THROW,0,false,Vector3.ZERO,Vector3.BACK,.0)
	kit.check(p.pelt(.5,false)==1 and p.pelt(.9,false)==2 and p.pelt(1.3,false)==3 and p.giants[0]==1,"small, medium and giant are worth one, two and three")
	kit.check(p.punch(0,&"punch",5.)==0,"the nose only counts while he is dizzy")
	p.daze()
	p.clock = 1.
	kit.check(p.punch(0,&"punch",5.)==1 and p.grit==0,"and never takes more than is left")
	p.next([Vector3.BACK] as Array[Vector3])
	kit.check(p.act==1 and p.move.kind==K.SHAKE and p.pelt(1.36,false)==0,"the shake between acts is safe for him")
	for i in 400:
		if p.won:
			break
		p.grit = mini(p.grit,1)
		p.move = move.new(K.THROW,p.act,false,Vector3.ZERO,Vector3.BACK,.0)
		p.pelt(.5,false)
		p.next([Vector3.BACK] as Array[Vector3])
	kit.check(p.won and p.act==2 and p.move.kind==K.SURRENDER,"three acts, then he gives in")


## Hold him still in the far corner, with the ice swept.
func _calm(kind: int, seconds := 60.) -> void:
	for ball: Node in stage.balls:
		ball.vanish(99.)
	plan.move = move.new(kind,plan.act,false,Vector3.FORWARD*7.,Vector3.ZERO,.0)
	plan.move.length = seconds
	plan.move.due = seconds*.9 if kind==K.THROW else plan.move.due
	plan.clock = .0


func _place(seat: int, at: Vector3, facing := .0) -> void:
	var who: Node = trip.team[seat]
	who.driver.global_position = at+Vector3.UP*.1
	who.driver.flow = Vector3.ZERO
	who.facing = facing
	who.safe = .0


func _put(at: Vector3, size: float) -> Node:
	var ball: Node = stage.balls[0]
	ball.vanish(.0)
	ball.radius = size
	ball.position = at
	ball.settle()
	return ball


func _rolling() -> void:
	_calm(K.THROW)
	_place(0,Vector3(-3.,0.,4.))
	_place(1,Vector3(8.,0.,4.))
	var ball := _put(Vector3(6.,.6,-2.),.6)
	ball.flow = Vector3.LEFT*3.
	for i in 90:
		ball.flow = ball.flow.normalized()*3. if ball.position.x>-6. else Vector3.RIGHT*3.
		await kit.frames(3)
	kit.check(ball.radius>.62 and not ball.giant(),"a loose ball gathers snow but never turns giant alone: %.2f"%ball.radius)
	ball.vanish(99.)
	ball = _put(Vector3(-3.,1.05,2.4),1.05)
	kit.axis(JOY_AXIS_LEFT_X,1.)
	_place(0,Vector3(-4.6,0.,2.4),PI*.5)
	var grown: bool = await kit.until(func()->bool: return ball.giant(),4.)
	kit.axis(JOY_AXIS_LEFT_X,.0)
	kit.check(grown and trip.team[0].state==trip.team[0].State.ACTIVE,"pushing it makes a giant: %.2f"%ball.radius)


func _launch() -> void:
	_calm(K.THROW)
	var was: int = plan.grit
	var ball := _put(Vector3(1.,1.36,-1.),1.36)
	_place(0,Vector3(1.,0.,1.),PI)
	trip._smack(trip.team[0],&"punch",6.,ball.position,Vector3(.25,0.,-1.),ball)
	kit.check(ball.hot>1.,"a punch sends it")
	await kit.until(func()->bool: return plan.grit<was,2.)
	kit.check(was-plan.grit==3 and plan.move.kind==K.DAZED and plan.giants[0]==1,"a giant takes three and leaves him dizzy")
	var ran: float = plan.clock
	ball = _put(Vector3(0.,1.36,-2.),1.36)
	trip._send(ball,trip.team[0],Vector3.FORWARD,18.)
	was = plan.grit
	await kit.until(func()->bool: return plan.grit<was,2.)
	kit.check(plan.move.kind==K.DAZED and plan.clock>ran,"a second one doesn't start the dizzy spell again")


func _scooped() -> void:
	plan.grit = plan.capacity
	_calm(K.THROW)
	_place(0,Vector3(0.,0.,4.))
	_place(1,Vector3(9.,0.,4.))
	var ball := _put(Vector3(-4.,1.2,4.),1.2)
	ball.flow = Vector3.RIGHT*9.
	var caught: bool = await kit.until(func()->bool: return ball.rider!=null,2.)
	kit.check(caught and trip.team[0].state==trip.team[0].State.SNARED,"a big one rolls you up")
	var taps := 0
	while ball.rider and taps<12:
		taps += 1
		await kit.pad(JOY_BUTTON_Y,0,2)
	kit.check(taps<=6 and trip.team[0].state!=trip.team[0].State.SNARED,"%d jumps wriggle free"%taps)
	kit.check(trip.coat.on(trip.team[0])>.5,"and you come out covered in snow")
	_calm(K.THROW)
	kit.check(await kit.until(func()->bool: return trip.coat.on(trip.team[0])<.1,6.),"until you shake it off")
	await kit.seconds(1.4)
	_place(0,Vector3(0.,0.,4.))
	ball = _put(Vector3(-4.,1.2,4.),1.2)
	ball.keeper = trip.team[0]
	ball.kept = 1.5
	ball.flow = Vector3.RIGHT*9.
	await kit.seconds(.8)
	kit.check(ball.rider==null,"never by the one you were just rolling")


func _friend_inside() -> void:
	plan.grit = plan.capacity
	_calm(K.THROW)
	var ball := _put(Vector3(0.,1.36,0.),1.36)
	_place(1,Vector3(0.,0.,0.))
	trip._scoop(ball,trip.team[1])
	await kit.frames(6)
	trip._send(ball,trip.team[0],Vector3.FORWARD,18.)
	var was: int = plan.grit
	await kit.until(func()->bool: return plan.grit<was,2.)
	kit.check(was-plan.grit==4 and trip.tally_of.deliveries==1,"a friend inside is worth one more")
	await kit.seconds(1.)
	kit.check(trip.team[1].state!=trip.team[1].State.SNARED and trip.active(trip.team[1]),"and lands on their feet")


func _parry() -> void:
	plan.grit = plan.capacity
	_calm(K.THROW)
	await kit.seconds(.5)
	_place(0,Vector3(0.,0.,3.),PI)
	_place(1,Vector3(9.,0.,4.))
	var ball: Node = stage.balls[0]
	ball.lob(Vector3(0.,5.,-7.),Vector3(0.,0.,3.),1.,.62)
	await kit.until(func()->bool: return ball.arriving()<.10,2.)
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,0,8)
	kit.check(trip.tally_of.caught>=1,"guard at the last moment sends his snowball back")
	var was: int = plan.capacity
	await kit.until(func()->bool: return plan.grit<was,2.)
	kit.check(plan.grit<was,"and it finds him")


func _tip() -> void:
	for act in 3:
		plan._begin(act)
		_calm(K.TIP)
		plan.move = move.new(K.TIP,act,false,Vector3.FORWARD*7.,Vector3.FORWARD*8.,.0)
		await kit.until(func()->bool: return plan.clock>=plan.move.due,4.)
		_place(0,Vector3(-4.,0.,4.))
		_place(1,Vector3(4.,0.,4.))
		kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,true,0)
		var held := .0
		var slid := .0
		while plan.clock<plan.move.due+plan.move.hold:
			await kit.frames(3)
			held = maxf(held,trip.team[0].driver.global_position.distance_to(Vector3(-4.,0.,4.)))
			slid = maxf(slid,trip.team[1].driver.global_position.distance_to(Vector3(4.,0.,4.)))
		kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,false,0)
		kit.check(slid>2.5 and held<slid*.35,"act %d: guard digs in, %.1f m against %.1f m"%[act+1,held,slid])


func _ending() -> void:
	plan._begin(2)
	_calm(K.DAZED)
	plan.move = move.new(K.DAZED,2,false,Vector3.ZERO,Vector3.ZERO,.0)
	plan.clock = 1.
	plan.grit = 1
	trip._boop(trip.team[0],&"punch",6.,stage.flurry.snout(),Vector3.FORWARD)
	await kit.frames(4)
	kit.check(plan.won and trip.closing,"the last boop ends it")
	kit.check(await kit.until(func()->bool: return kit.main.game.phase!=3,9.),"and the chapter closes")
	kit.check(await kit.until(func()->bool: return kit.main.passport.cleared(5),9.),"with a stamp")
