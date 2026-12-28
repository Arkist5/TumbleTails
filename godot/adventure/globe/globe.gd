extends Expedition
## The Big Shake. Roll snow until it's as big as you are, then punch it at a
## yeti. He throws, he slides, and he tips the world over.

const K := FlurryMove.Kind
const ICE := Color("a5ecff")
const RED := Color("ff8179")
const GOLD := Color("ffdd78")
const GREEN := Color("65ffda")
const WHITE := Color("f7fbff")
const ACTS := ["I", "II", "III"]
const PULL := 6.6
## Grip left on a tipped globe. Standing still slides; a run still climbs.
const TIPPED := .17
const BODY := 2.0

var stage: SnowGlobe
var plan := FlurryPlan.new()
var coat := SnowCoat.new()
var hero: Fighter
## For tests and the diary.
var tally_of := {}
var _hurt := .0
var _score_in := .0
var _crossed: Array[Fighter] = []
var _bowled: Array[Fighter] = []
var _drop := 0
var _announced := false
var _contact := Vector3.ZERO
var _won_at := .0
var _growl := .0


func prepare() -> void:
	stage = game.arena as SnowGlobe
	stage.nose.pressed.connect(_boop)
	for ball in stage.balls:
		ball.pressed.connect(_smack.bind(ball))


func start() -> void:
	plan.start(team.size(),hard)
	coat.clear()
	closing = false
	hero = null
	headline_high = .27
	tally_of = {pelts = 0, giants = 0, scoops = 0, deliveries = 0, boops = 0, caught = 0, flattened = 0, rings = 0, slides = 0, hops = 0}
	_hurt = .0
	_score_in = .0
	_crossed.clear()
	_bowled.clear()
	_drop = 0
	_announced = false
	_growl = .0
	change_score(stage.music)
	help = "Walk into a snowball to roll it bigger. Punch it at Flurry. A giant one knocks him down: then punch his nose! Hold guard to dig your claws in when he tips the globe."
	_score()


func on_clock() -> bool:
	return not closing and super.on_clock()


func tick(delta: float) -> void:
	for who in team:
		if is_instance_valid(who) and not game.fallen.has(who):
			coat.step(who,stage.storm,sparks,delta)
	if closing:
		_farewell(delta)
	else:
		super.tick(delta)


func advance(dt: float) -> void:
	if not _announced:
		_announced = true
		Bus.mode_moment.emit(&"flurry_greet",stage.flurry.head.global_position,.9)
	var before := plan.clock
	plan.advance(dt)
	_hurt = maxf(.0,_hurt-dt*4.)
	stage.storm = move_toward(stage.storm,[.35,.62,1.][plan.act],dt*.3)
	stage.perform(plan,_hurt)
	_contacts(before)
	_footing()
	_snowballs(dt)
	if plan.grit<=0 and not plan.move.aloft(plan.clock) or plan.over():
		_next()
	_score_in -= dt
	if _score_in<=.0 and not closing:
		_score()
		_score_in = .06


func _next() -> void:
	plan.next(_crew())
	_called()


func _crew() -> Array[Vector3]:
	var list: Array[Vector3] = []
	for who in team:
		if active(who) and who.center().y>-.4:
			list.append(who.global_position if who.state!=Fighter.State.SNARED else who.driver.global_position)
	return list


func _called() -> void:
	_crossed.clear()
	_bowled.clear()
	var face := stage.flurry.head.global_position
	match plan.move.kind:
		K.LEAP:
			Bus.mode_moment.emit(&"flurry_growl",plan.move.goal,.8)
		K.THROW:
			Bus.mode_moment.emit(&"flurry_growl",face,.8)
		K.TIP:
			notice("Hold on!   Guard digs in",ICE,1.5)
			Bus.mode_moment.emit(&"globe_tip",face,.95)
		K.SLIDE:
			Bus.mode_moment.emit(&"flurry_growl",face,.85)
		K.DAZED:
			Bus.mode_moment.emit(&"flurry_dizzy",face,.85)
		K.SHAKE:
			if plan.act == 2:
				change_score("music_last_stand")
			notice("Act %s   ·   %s"%[ACTS[plan.act],"Snow day" if plan.act==1 else "Whiteout"],GOLD,1.9)
			Bus.mode_moment.emit(&"globe_shake",face,.93)
		K.SURRENDER:
			closing = true
			_won_at = game.replay.tape.now if game.replay else elapsed
			_contact = stage.flurry.snout()
			_score()
			_release_all()
			stage.clear_signs()
			flourish(_contact,GREEN,2.1)
			Bus.mode_moment.emit(&"king_unravels",_contact,1.)


func _ready_to_hit(who: Fighter) -> bool:
	return active(who) and who.state==Fighter.State.ACTIVE and who.safe<=.0 and who.driver.global_position.y>-.4


## 2 for a timed block, 1 for an ordinary one.
func _block(who: Fighter, way: Vector3, power: float) -> int:
	if not who.is_guarding():
		return 0
	var timed := who.strikes.perfect
	if not who.strikes.defend(null,way,power,who.center(),true):
		return 0
	if timed:
		flourish(who.center(),GREEN,.6)
		Bus.mode_moment.emit(&"royal_block",who.center(),.77)
	return 2 if timed else 1


func _knock(who: Fighter, power: float, way: Vector3, up := .28) -> bool:
	if who.roll>.09:
		return false
	return who.take_hit(null,&"prop",power,who.center(),(way+Vector3.UP*up).normalized(),true)


func _contacts(before: float) -> void:
	var move := plan.move
	var t := plan.clock
	var lands := before<move.due and t>=move.due
	match move.kind:
		K.LEAP:
			if lands:
				_stomp(move)
			if t>=move.due:
				_ring(move,before)
		K.TIP:
			if lands:
				_stomp(move)
			elif t>move.due and t<move.due+move.hold:
				_growl -= t-before
				if _growl<=.0:
					_growl = .69
					Bus.mode_moment.emit(&"king_slam",move.goal,.42)
		K.THROW:
			for n in move.count:
				var at := move.due+move.gap*n
				if before<at and t>=at:
					_throw(n)
		K.SLIDE:
			_slide(move,before)
		K.SHAKE:
			if lands:
				_shake()


func _stomp(move: FlurryMove) -> void:
	_puff(move.goal,1.7,18)
	Bus.mode_moment.emit(&"king_slam",move.goal,.95)
	for who in team:
		if not _ready_to_hit(who):
			continue
		var side := (who.driver.global_position-move.goal).slide(Vector3.UP)
		if side.length()>move.FLAT:
			continue
		var way := side.normalized() if side.length()>.1 else -move.goal.normalized()
		var power := 10.6 if hard else 9.4
		if _block(who,way,power)==0 and _knock(who,power,way,.34):
			tally_of.flattened += 1
			coat.pack(who,.2)
		who.driver.nudge += way*maxf(.0,2.1-side.length())*.5
	for ball in stage.balls:
		if ball.state==SnowBall.State.FREE:
			var gap := (ball.position-move.goal).slide(Vector3.UP)
			if gap.length()<6.:
				ball.flow += gap.normalized()*(7.5-gap.length())


func _ring(move: FlurryMove, before: float) -> void:
	var was := move.ring_at(maxf(before,move.due))
	var now := move.ring_at(plan.clock)
	for who in team:
		if who in _crossed or not _ready_to_hit(who):
			continue
		var feet := who.driver.global_position
		var r := (feet-move.goal).slide(Vector3.UP).length()
		if r<was-move.RING_DEPTH or r>now+move.RING_DEPTH or now<move.RING_FROM:
			continue
		_crossed.append(who)
		if feet.y>.40 or who.roll>.06:
			tally_of.hops += 1
			Bus.mode_moment.emit(&"royal_skip",who.center(),.62)
			continue
		var way := (feet-move.goal).slide(Vector3.UP).normalized()
		var power := (5.9 if hard else 5.1)
		if _block(who,way,power)==0 and _knock(who,power,way):
			tally_of.rings += 1


func _throw(n: int) -> void:
	var move := plan.move
	var ball: SnowBall
	for other in stage.balls:
		if other.state==SnowBall.State.AWAY and (ball==null or other.wait<ball.wait):
			ball = other
	if ball==null:
		return
	var hand := move.side if n%2==0 else -move.side
	var spot := plan.target(n,_crew())
	ball.lob(stage.flurry.palm(hand)+Vector3.UP*.6,spot,move.flight,.62 if plan.act<2 else .74)
	Bus.mode_moment.emit(&"flurry_heave",ball.position,.75)


func _splat(ball: SnowBall) -> void:
	var at := ball.goal
	var power := 7.8 if hard else 6.7
	ball.position = at+Vector3.UP*ball.radius
	ball.settle()
	for who in team:
		if not _ready_to_hit(who) or who.driver.global_position.slide(Vector3.UP).distance_to(at)>FlurryMove.SPLAT or who.driver.global_position.y>1.6:
			continue
		var out := (who.driver.global_position-stage.flurry.position).slide(Vector3.UP).normalized()
		var stop := _block(who,out,power)
		if stop==2:
			# Straight back where it came from.
			tally_of.caught += 1
			Bus.dared.emit(who,&"snow_return")
			ball.position = Vector3(who.center().x,ball.radius,who.center().z)-out*(ball.radius+.5)
			_send(ball,who,-out,19.)
			highlight(who,"Return to sender",&"wish_caught",3.3)
			Bus.mode_moment.emit(&"wish_caught",who.center(),.85)
			return
		if stop==0 and _knock(who,power,out):
			coat.pack(who,.42)
	_puff(at,.8,9)
	Bus.mode_moment.emit(&"snow_splat",at,.7)


func _slide(move: FlurryMove, before: float) -> void:
	var t := plan.clock
	if t<move.due or before>move.due+move.hold:
		return
	if before<move.due:
		Bus.mode_moment.emit(&"flurry_slide",move.start,.9)
	var a := move.spot(before)
	var b := move.spot(t)
	var way := (move.goal-move.start).normalized()
	if randf()<.4:
		sparks.spray(Bursts.Kind.PUFF,[WHITE,ICE],2,b+Vector3.UP*.2,-way+Vector3.UP*.5,5.,1.5,.5,{size=.24,growth=1.4,gravity=4.})
	for who in team:
		if who in _bowled or not _ready_to_hit(who):
			continue
		var feet := who.driver.global_position
		var flat := feet.slide(Vector3.UP)
		var near := Geometry3D.get_closest_point_to_segment(flat,a.slide(Vector3.UP),b.slide(Vector3.UP)+way*1.6)
		if flat.distance_to(near)>move.BELLY or feet.y>2.3:
			continue
		_bowled.append(who)
		var out := (flat-near).normalized()*.8+way
		var power := 10.2 if hard else 9.
		if _block(who,way,power)==2:
			highlight(who,"Immovable object",&"king_parry",3.2)
			continue
		if _knock(who,power,out.normalized(),.36):
			tally_of.slides += 1
			coat.pack(who,.25)
	for ball in stage.balls:
		if ball.state==SnowBall.State.FREE and ball.hot<=.0 and ball.position.distance_to(b)<ball.radius+BODY:
			ball.flow = ((ball.position-b).slide(Vector3.UP).normalized()+way*.7)*9.
	if before<move.due+move.hold and t>=move.due+move.hold:
		_puff(move.goal+way*1.4,1.5,20)
		Bus.mode_moment.emit(&"king_slam",move.goal,1.)


## Everything that isn't nailed down leaves the ice at once.
func _shake() -> void:
	Bus.mode_moment.emit(&"king_slam",Vector3.UP,1.)
	_puff(Vector3.ZERO,6.,30)
	for who in team:
		if active(who) and who.state==Fighter.State.ACTIVE:
			who.driver.leave_ground()
			who.driver.flow = who.driver.flow*.4+Vector3.UP*11.5
			who.skin.set_mood(&"scared",.9)
	for i in stage.balls.size():
		var ball := stage.balls[i]
		if ball.state==SnowBall.State.FREE:
			ball.flow += Vector3.BACK.rotated(Vector3.UP,i*2.4)*5.


## Ice underfoot, and the way it leans.
func _footing() -> void:
	var lean := stage.lean
	for who in team:
		if not active(who) or who.driver.global_position.y<-.3:
			continue
		if who.is_guarding():
			if lean!=Vector3.ZERO:
				who.push(lean*PULL*.18)
			continue
		if who.is_grounded():
			who.slip(lerpf(.62,TIPPED,minf(1.,lean.length()*2.)))
		if lean!=Vector3.ZERO and who.state in [Fighter.State.ACTIVE,Fighter.State.KNOCKED_OUT,Fighter.State.TUMBLING]:
			who.push(lean*PULL*(1.1 if hard else 1.))


func _snowballs(dt: float) -> void:
	var free := 0
	for ball in stage.balls:
		match ball.state:
			SnowBall.State.AWAY:
				ball.wait = maxf(.0,ball.wait-dt)
			SnowBall.State.LOBBED:
				free += 1
				if ball.fly(dt):
					_splat(ball)
			SnowBall.State.FREE:
				free += 1
				_nudge(ball,dt)
				if ball.roll(dt,stage.lean*PULL*1.15,stage.EDGE):
					Bus.mode_moment.emit(&"snow_splat",ball.position,.3)
				# Loose snow gathers snow too. Only a push makes a giant of it.
				if ball.hot<=.0 and ball.radius<SnowBall.LOOSE:
					_grow(ball,ball.flow.length()*dt*.55)
				_posts(ball)
				if ball.rider:
					_carry(ball,dt)
				_meets(ball)
	_apart()
	if free<4:
		for ball in stage.balls:
			if ball.state==SnowBall.State.AWAY and ball.wait<=.0:
				# A fresh lump drops out of the sky, away from everybody's head.
				_drop += 1
				var at := Vector3.BACK.rotated(Vector3.UP,_drop*2.4)*(5.4+1.5*(_drop%3))
				ball.lob(at+Vector3.UP*11.,at,1.5,.55)
				ball.mark.hide()
				break


func _nudge(ball: SnowBall, dt: float) -> void:
	for who in team:
		if ball.rider==who or not active(who) or who.state!=Fighter.State.ACTIVE or who.driver.global_position.y>ball.radius:
			continue
		var way := (ball.position-who.driver.global_position).slide(Vector3.UP)
		var reach := ball.radius+FighterDriver.RADIUS
		var stick := who.stick()
		if way.length()>reach+.42 or stick.length()<.15 or way.normalized().dot(stick.normalized())<.05 or ball.hot>.0:
			continue
		# Like a ball at your feet: it swings round to wherever the stick points.
		var spot := who.driver.global_position+stick.normalized()*(reach+.03)
		var pull := (spot-ball.position).slide(Vector3.UP)*6.5
		var pace := who.velocity().slide(Vector3.UP)+pull.limit_length(5.5)
		ball.flow = ball.flow.move_toward(pace.limit_length(9.5),dt*lerpf(46.,30.,inverse_lerp(SnowBall.SMALL,SnowBall.MOST,ball.radius)))
		ball.keeper = who
		ball.kept = 1.5
		_grow(ball,ball.flow.length()*dt*(1.2 if hard else 1.35))


func _grow(ball: SnowBall, distance: float) -> void:
	if not ball.pack(distance):
		return
	Bus.mode_moment.emit(&"candle_lit",ball.position,.8)
	flourish(ball.position+Vector3.UP,GREEN,.8)
	notice("Giant snowball!   Punch it",GREEN,1.2)


func _posts(ball: SnowBall) -> void:
	for post in stage.posts:
		var out := (ball.position-post).slide(Vector3.UP)
		var gap := ball.radius+.5-out.length()
		if gap>.0:
			var way := out.normalized()
			ball.position += way*gap
			ball.flow -= way*minf(.0,ball.flow.dot(way))*1.5


func _apart() -> void:
	for i in stage.balls.size():
		var a := stage.balls[i]
		if a.state!=SnowBall.State.FREE:
			continue
		for j in range(i+1,stage.balls.size()):
			var b := stage.balls[j]
			if b.state!=SnowBall.State.FREE:
				continue
			var out := (b.position-a.position).slide(Vector3.UP)
			var gap := a.radius+b.radius-out.length()
			if gap<=.0:
				continue
			var way := out.normalized() if out.length()>.01 else Vector3.RIGHT
			a.position -= way*gap*.5
			b.position += way*gap*.5
			var swap := (a.flow-b.flow).dot(way)
			if swap>.0:
				a.flow -= way*swap*.8
				b.flow += way*swap*.8
				if a.hot>.0 or b.hot>.0:
					b.hot = maxf(a.hot,b.hot)
					a.hot = b.hot
					if b.sender==null:
						b.sender = a.sender
					elif a.sender==null:
						a.sender = b.sender


func _smack(who: Fighter, _id: StringName, power: float, _point: Vector3, direction: Vector3, ball: SnowBall) -> void:
	if not on_clock() or ball.state!=SnowBall.State.FREE or not active(who) or ball.rider==who:
		return
	var way := direction.slide(Vector3.UP)
	way = who.forward() if way.length()<.1 else way.normalized().slerp(who.forward(),.6).normalized()
	_send(ball,who,way,clampf(11.+power*.72,14.,21.))
	Bus.mode_moment.emit(&"snow_launch",ball.position,.95 if ball.giant() else .75)
	_puff(ball.position,.5,6)


## Help a shot that was nearly right. Never bend one that wasn't meant for him.
func _send(ball: SnowBall, who: Fighter, way: Vector3, speed: float) -> void:
	var to := (plan.here()-ball.position).slide(Vector3.UP)
	if to.length()>.5 and way.angle_to(to.normalized())<deg_to_rad(34.):
		way = to.normalized()
	ball.flow = way*speed*(.88 if ball.giant() else 1.)
	ball.hot = 1.7
	ball.sender = who


func _meets(ball: SnowBall) -> void:
	var move := plan.move
	if not move.aloft(plan.clock):
		var gap := (ball.position-plan.here()).slide(Vector3.UP)
		if gap.length()<ball.radius+BODY:
			if ball.hot>.0:
				_pelt(ball)
				return
			var way := gap.normalized() if gap.length()>.05 else Vector3.BACK
			ball.position = plan.here()+way*(ball.radius+BODY)+Vector3.UP*ball.radius
			ball.flow -= way*minf(.0,ball.flow.dot(way))*1.5
	var speed := ball.flow.length()
	if speed<5.6 or ball.rider:
		return
	for who in team:
		if not _ready_to_hit(who) or ball.sender==who and ball.hot>1.1 or ball.keeper==who and ball.kept>.0:
			continue
		var feet := who.driver.global_position
		var side := (feet-ball.position).slide(Vector3.UP)
		if side.length()>ball.radius+.42 or feet.y>ball.radius*1.5 or side.normalized().dot(ball.flow.normalized())<.2:
			continue
		var way := ball.flow.normalized()
		var stop := _block(who,way,6.)
		if stop>0:
			if stop==2:
				_send(ball,who,-way,18.)
			else:
				ball.flow *= -.35
			return
		if ball.radius>=SnowBall.SCOOP:
			_scoop(ball,who)
			return
		if _knock(who,4.2+speed*.25,way):
			ball.flow *= .45


func _scoop(ball: SnowBall, who: Fighter) -> void:
	tally_of.scoops += 1
	Bus.dared.emit(who,&"snow_rolled")
	ball.rider = who
	ball.ride = .0
	ball.wriggle = .0
	who.snare()
	notice("Rolled up!   Jump to wriggle free",ICE,1.4)
	Bus.mode_moment.emit(&"snow_scoop",ball.position,.85)


func _carry(ball: SnowBall, dt: float) -> void:
	var who := ball.rider
	if who.state!=Fighter.State.SNARED or not active(who):
		ball.rider = null
		return
	ball.ride += dt
	who.safe = .2
	if who.is_tapped(Fighter.JUMP):
		ball.wriggle += .24 if hard else .31
	# Head and shoulders out of the top, the rest well and truly stuck.
	var feet := ball.position+Vector3.UP*(ball.radius-.84)
	var was := who.driver.global_position
	var now := was.lerp(feet,smoothstep(.0,.22,ball.ride))
	who.driver.flow = (now-was)/maxf(dt,.0001)
	who.driver.global_position = now
	who.facing = wrapf(who.facing+dt*(1.4+ball.flow.length()*.62),-PI,PI)
	if ball.wriggle>=1. or ball.ride>3.2 and ball.hot<=.0:
		_burst(ball,Vector3.ZERO)


func _burst(ball: SnowBall, back: Vector3) -> void:
	var who := ball.rider
	ball.rider = null
	_puff(ball.position,ball.radius*.8,8+roundi(ball.radius*12.))
	Bus.mode_moment.emit(&"snow_splat",ball.position,.75)
	if who:
		coat.pack(who,1.)
	if who and who.state==Fighter.State.SNARED:
		who.driver.global_position = Vector3(ball.position.x,.12,ball.position.z)
		who.regain(.24,back+who.stick()*2.4+Vector3.UP*4.6)
		who.safe = .9
	ball.vanish(1.4)


func _pelt(ball: SnowBall) -> void:
	var guest := ball.rider
	var big := ball.giant()
	var who := ball.sender
	var worth := plan.pelt(ball.radius,guest!=null)
	var way := ball.flow.normalized()
	var at := ball.position+way*ball.radius
	at.y = maxf(at.y,1.3)
	_burst(ball,-way*5.4)
	if worth==0:
		return
	hero = who if who and active(who) else front()
	tally_of.pelts += 1
	_hurt = 1. if big else .6
	_score_in = .0
	flourish(at,GREEN if big else ICE,.6+.32*worth)
	Bus.mode_moment.emit(&"snow_burst" if big else &"heart_strike",at,.95 if big else .75)
	Bus.mode_moment.emit(&"flurry_ouch",at,.8)
	if guest:
		tally_of.deliveries += 1
		Bus.dared.emit(guest,&"snow_mail")
		if who:
			Bus.dared.emit(who,&"snow_mail")
		Bus.mode_moment.emit(&"snow_delivery",at,.8)
		notice("Special delivery!   +1",GOLD,1.3)
		highlight(guest,"Special delivery!",&"heart_together",4.1,who if who!=guest else null)
	elif big:
		notice("Bowled over!",GREEN,1.)
		highlight(hero,"Avalanche!",&"heart_break",3.7)
	if big:
		tally_of.giants += 1
		if plan.grit>0 and plan.move.kind!=K.DAZED:
			plan.daze()
			_called()


func _boop(who: Fighter, id: StringName, power: float, point: Vector3, _direction: Vector3) -> void:
	if not on_clock() or not active(who):
		return
	var worth := plan.punch(who.seat,id,power)
	if worth==0:
		return
	tally_of.boops += 1
	if plan.act==2 and plan.grit<=0:
		Bus.dared.emit(who,&"snow_boop")
	hero = who
	_hurt = 1.
	_score_in = .0
	flourish(point,GREEN,.6+.25*worth)
	Bus.mode_moment.emit(&"heart_together" if plan.paired else &"heart_strike",point,.72+.08*worth)
	Bus.mode_moment.emit(&"flurry_ouch",point,.7)
	if plan.paired:
		notice("Double boop!   +1",GREEN,.9)
		highlight(who,"Double boop!",&"heart_together",3.5,team[1-who.seat])


func _release_all() -> void:
	for ball in stage.balls:
		if ball.rider:
			_burst(ball,Vector3.ZERO)
		elif ball.state==SnowBall.State.LOBBED:
			ball.vanish(9.)


func _puff(at: Vector3, radius: float, count: int) -> void:
	for i in count:
		var way := Vector3.BACK.rotated(Vector3.UP,TAU*i/count+.3*sin(i*3.))
		sparks.one(Bursts.Kind.PUFF,WHITE if i%3 else ICE,at+way*radius*.7+Vector3.UP*.2,way*(2.2+radius)+Vector3.UP*(1.3+.5*(i%3)),.55,
				{size=.20+.07*radius,growth=1.5,gravity=4.4,spin=2.})


func retired(who: Fighter, _by: Fighter) -> void:
	for ball in stage.balls:
		if ball.rider==who:
			ball.rider = null
	_puff(Vector3(who.center().x,-2.8,who.center().z),1.2,14)


func _farewell(dt: float) -> void:
	var before := plan.clock
	plan.advance(dt)
	stage.lean = stage.lean.move_toward(Vector3.ZERO,dt)
	stage.perform(plan,maxf(.0,1.-plan.clock*3.))
	stage.storm = move_toward(stage.storm,.8,dt)
	if before<1.1 and plan.clock>=1.1:
		flourish(stage.flurry.head.global_position+Vector3.UP*1.4,GOLD,2.)
		Bus.mode_moment.emit(&"flurry_happy",stage.flurry.head.global_position,.9)
	if plan.over():
		closing = false
		headline_high = .109
		clear("Snow day!",hero)
		closing = success


func mark_clip(play: ReplayMoment) -> void:
	if play.move==stop.id:
		play.at = _won_at
		play.out_at = _won_at
		play.point = _contact
		play.lead = .9
		play.after = 3.


func end_round() -> void:
	stage.clear_signs()
	stage.open_nose(false)
	if not success:
		stage.lean = Vector3.ZERO


func time_up() -> void:
	if on_clock():
		_score()
		_release_all()
		fail("Snowed under","Roll a ball until it's as big as you, then punch it at him. That knocks him down!")


func _score() -> void:
	var acts := 0
	for n: int in plan.giants:
		acts += int(n>0)
	star(0,acts==3,"%d/3 acts"%acts)
	star(1,falls==0,"%d tumbles"%falls,true)
	time_star()
	var count := "%s   ·   %d/%d"%[ACTS[plan.act],plan.grit,plan.capacity]
	var health := float(plan.grit)/plan.capacity
	var move := plan.move
	var early := plan.clock<move.due
	match move.kind:
		K.LEAP:
			set_goal("Jump the ring" if not early else "Get clear!","paw",count,health,early)
		K.THROW:
			set_goal("Parry the snowballs","shield",count,health)
		K.TIP:
			set_goal("Hold on!","compass",count,health,true)
		K.SLIDE:
			set_goal("Out of his lane!","paw",count,health,true)
		K.DAZED:
			set_goal("Punch his nose!","heart",count,(move.length-plan.clock)/move.tail)
		K.SHAKE:
			set_goal("Here comes the big one","compass",count,health,true)
		_:
			set_goal("Roll a giant snowball","gift",count,health)


func checkpoint(who: Fighter) -> Transform3D:
	var best := Vector3.BACK*6.
	var most := -INF
	for i in 8:
		var at := Vector3.BACK.rotated(Vector3.UP,i*PI/4.)*5.8
		var room := minf(at.distance_to(plan.here()),9.)+minf(at.distance_to(plan.move.goal),9.)
		for pal in team:
			if pal!=who and active(pal):
				room -= .25*at.distance_to(pal.driver.global_position)+(4. if at.distance_to(pal.driver.global_position)<2. else .0)
		if room>most:
			most = room
			best = at
	return Playset.stand(best+Vector3.UP*.1,plan.here())


func aims(_who: Fighter) -> Vector3:
	return stage.flurry.snout()


func watch_from(_who: Fighter) -> PackedVector3Array:
	var at := plan.here()
	return PackedVector3Array([at+Vector3.UP*5.6,at+Vector3(-2.,1.2,.0),at+Vector3(2.,1.2,.0)])


func _hop(who: Fighter) -> float:
	var move := plan.move
	if move.kind!=K.LEAP or who in _crossed:
		return INF
	var r := (who.driver.global_position-move.goal).slide(Vector3.UP).length()
	if r<move.FLAT and plan.clock<move.due:
		return INF
	return move.due+(r-move.RING_FROM-move.RING_DEPTH)/move.speed-plan.clock


func _coming(who: Fighter) -> SnowBall:
	var soon: SnowBall
	for ball in stage.balls:
		if ball.state==SnowBall.State.LOBBED and ball.mark.visible and ball.goal.distance_to(who.driver.global_position.slide(Vector3.UP))<FlurryMove.SPLAT:
			if soon==null or ball.arriving()<soon.arriving():
				soon = ball
	return soon


func _nearest_ball(who: Fighter, reach: float) -> SnowBall:
	var best: SnowBall
	var close := reach
	for ball in stage.balls:
		if ball.state!=SnowBall.State.FREE or ball.hot>.0 or ball.rider==who:
			continue
		var gap := ball.position.distance_to(who.driver.global_position)-ball.radius-ball.radius*1.4
		if gap<close:
			close = gap
			best = ball
	return best


func objective(who: Fighter) -> StringName:
	if who.state==Fighter.State.SNARED:
		return &"jump"
	if who.state!=Fighter.State.ACTIVE or who.grip.is_busy():
		return &""
	if plan.exposed() and stage.flurry.snout().distance_to(who.center())<2.7:
		return &"punch"
	var hop := _hop(who)
	if hop>-.05 and hop<.55 and who.is_grounded():
		return &"jump"
	var ball := _coming(who)
	if ball and ball.arriving()<.5:
		return &"guard"
	if stage.lean.length()>.25 and not who.is_guarding() and who.driver.global_position.length()>8.:
		return &"guard"
	var near := _nearest_ball(who,.7)
	if near and near.giant():
		return &"punch"
	return &""


func tag_prompt(_who: Fighter, _hud: Hud, _seat: int) -> StringName:
	return &""


func beacons(hud: Hud, seat: int, marks: RefCounted) -> void:
	var move := plan.move
	var searching := false
	for who in team:
		if not active(who) or seat>=0 and seat!=who.seat:
			continue
		var feet := who.driver.global_position
		if who.state==Fighter.State.SNARED:
			TravelHud.task(hud,marks,who,who.center()+Vector3.UP*.8,"paw",&"jump","Wriggle!",ICE,_wriggle(who))
			continue
		if who.state!=Fighter.State.ACTIVE or can_rescue(who):
			continue
		searching = true
		match objective(who):
			&"jump":
				TravelHud.task(hud,marks,who,feet+Vector3.UP*.3,"paw",&"jump","Jump!",GOLD)
			&"guard":
				TravelHud.task(hud,marks,who,feet+Vector3.UP*.3,"shield",&"guard","Parry" if _coming(who) else "Dig in",ICE)
			&"punch":
				if not plan.exposed():
					TravelHud.task(hud,marks,who,_nearest_ball(who,.7).position+Vector3.UP*1.2,"paw",&"punch","Launch!",GREEN)
			_:
				if move.kind in [K.LEAP,K.TIP] and plan.clock<move.due and feet.distance_to(move.goal)<move.FLAT+.3:
					TravelHud.mark(hud,marks,move.goal+Vector3.UP*.4,"paw",RED,"Move!",false)
	if searching and plan.exposed():
		TravelHud.mark(hud,marks,stage.flurry.snout(),"heart",GREEN,"Boop!")


func _wriggle(who: Fighter) -> float:
	for ball in stage.balls:
		if ball.rider==who:
			return ball.wriggle
	return .0


func wish(who: Fighter) -> Dictionary:
	var hand := assist(who)
	return hand if hand else {spot=plan.here(),steer=_substitute}


## A stand-in plays by the same rules: real stick, jump, guard and fists.
func _substitute(bot: Bot, intent: Intent) -> Vector3:
	var who := bot.me
	var here := who.driver.global_position.slide(Vector3.UP)
	var yeti := plan.here()
	var move := plan.move
	if here.length()>12.4:
		intent.run = true
		return -here.normalized()
	var hop := _hop(who)
	if hop<.24 and hop>.0 and who.is_grounded() and bot._act_in<=.0:
		bot._tap(&"jump",.19,randf_range(.0,.08))
		bot._rest(.3)
	if stage.lean.length()>.2:
		if here.length()>6. and here.normalized().dot(stage.lean.normalized())>-.2:
			intent.run = true
			return -stage.lean.normalized()
	var ball := _coming(who)
	if ball and ball.arriving()<.22 and bot._act_in<=.0:
		bot._tap(&"guard",.26,randf_range(.0,.12))
		bot._rest(.3)
	if ball:
		return (yeti-here).normalized()*.3
	if move.kind in [K.LEAP,K.TIP] and plan.clock<move.due and here.distance_to(move.goal)<3.2:
		intent.run = true
		var out := here-move.goal
		return out.normalized() if out.length()>.2 and (move.goal+out.normalized()*4.).length()<12. else -move.goal.normalized()
	if move.kind==K.SLIDE and plan.clock<move.due+move.hold:
		var way := (move.goal-move.start).normalized()
		var off := (here-move.start)-way*(here-move.start).dot(way)
		if off.length()<2.7:
			intent.run = true
			var step := off.normalized() if off.length()>.1 else Vector3.UP.cross(way)
			return step if (here+step*2.).length()<12.8 else -step
	if plan.exposed():
		var nose := stage.flurry.snout().slide(Vector3.UP)
		var toward := (nose-here).normalized()
		var stand := nose+(nose-yeti).normalized()*.95
		if here.distance_to(stand)>.55:
			intent.run = here.distance_to(stand)>1.5
			return bot._toward(stand)
		if bot._faces(toward,.7) and bot._act_in<=.0:
			bot._tap(&"punch",.09,randf_range(.0,.09))
			bot._rest(.23)
		return toward*.4
	return _herd(bot,intent,here,yeti)


## Get behind a ball, push it round to face him, let fly when it's worth it.
func _herd(bot: Bot, intent: Intent, here: Vector3, yeti: Vector3) -> Vector3:
	var pick: SnowBall
	var best := INF
	for ball in stage.balls:
		if ball.state!=SnowBall.State.FREE or ball.hot>.0 or ball.rider:
			continue
		var cost := here.distance_to(ball.position)-ball.radius*5.
		if ball.giant():
			# One already lined up with the yeti beats walking round another.
			cost -= 3.*(ball.position-here).slide(Vector3.UP).normalized().dot((yeti-ball.position).slide(Vector3.UP).normalized())
		for pal in team:
			if pal!=bot.me and active(pal) and pal.driver.global_position.distance_to(ball.position)<ball.radius+1.1:
				cost += 6.
		if cost<best:
			best = cost
			pick = ball
	if pick==null:
		return bot._toward(here.rotated(Vector3.UP,.5).limit_length(7.))
	var at := pick.position.slide(Vector3.UP)
	var aim := (yeti-at).normalized()
	var ripe := pick.radius>=(SnowBall.GIANT if yeti.distance_to(at)>4. else .9)
	if not ripe:
		# Keep it going around the pond until it has grown.
		aim = Vector3.UP.cross(at.normalized())*(1. if bot.me.seat==0 else -1.)-at.normalized()*maxf(.0,at.length()-7.)*.35
		aim = aim.normalized()
	var behind := at-aim*(pick.radius+.48)
	var offset := here-at
	if offset.length()>pick.radius+1. or offset.normalized().dot(-aim)<.2:
		var side := signf(offset.cross(aim).y)
		var around := at+(-aim*.4+Vector3.UP.cross(aim)*-side).normalized()*(pick.radius+1.)
		intent.run = true
		if offset.normalized().dot(-aim)>.35:
			return (behind-here).normalized()
		return (around-here).normalized() if here.distance_to(around)>.35 else (behind-here).normalized()
	if ripe and here.distance_to(at)<pick.radius+.75 and bot._faces(aim,.86) and bot._act_in<=.0:
		bot._tap(&"punch",.1,randf_range(.0,.06))
		bot._rest(.4)
	intent.run = pick.radius<1.
	return aim
