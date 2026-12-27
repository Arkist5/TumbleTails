extends Expedition
## King of the Plushies. Lure the spring-loaded gloves away, clear his
## voice and catch the crown when he overbalances. Pull out all the
## stitches in each of three acts to end his spell.

const K := RoyalMove.Kind
const Candles = preload("res://adventure/throne/candles.gd")
const RED := Color("ff8179")
const GOLD := Color("ffdd78")
const GREEN := Color("65ffda")
const LILAC := Color("e5b1ff")
const CREAM := Color("fff4cd")
const ACTS := ["I", "II", "III"]

var stage: RoyalCourt
var plan := Reign.new()
var candles := Candles.new()
var hits := RoyalHits.new()
var hero: Fighter
var winning_at := .0
var _contact := Vector3.ZERO
var _flare := .0
var _hurt := .0
var _score_in := .0
var _crack_at := -INF
var _announced := false


func prepare() -> void:
	stage = game.arena as RoyalCourt
	stage.jewel.pressed.connect(_strike)
	stage.court.released.connect(_drop)
	hits.parried.connect(_return_star)


func start() -> void:
	plan.start(stage,team.size(),hard)
	change_score(stage.music)
	candles.reset()
	hits.start(self,plan)
	closing = false
	headline_high = .27
	hero = null
	winning_at = .0
	_flare = .0
	_hurt = .0
	_score_in = .0
	_crack_at = -INF
	_announced = false
	help = "Three acts. Jump low rings or tap guard facing Bobbin. Parry a falling star to return it. Charge a punch for two stitches, or hit together for a bonus."
	if hard:
		help = "A fall costs a candle. Parry a star to relight one per shower. Jump low rings and hit the open heart together." if team.size()==2 else "Parry a star to relight one candle per shower. Jump low rings and charge punches for two stitches."
	_score()


func cost() -> int:
	return 0 if hard else super.cost()


func fall_rule() -> String:
	return "A fall blows out one of five candles." if hard else super.fall_rule()


func draw(hud: Hud) -> void:
	if not on_clock():
		return
	if hard:
		candles.draw(hud,elapsed)
	TravelHud.score(hud,self,Candles.SPACE if hard else .0)


func retired(who: Fighter, _by: Fighter) -> void:
	if not hard or who.team!=0 or (plan.stitches==0 and plan.act==2):
		return
	candles.lose(elapsed)
	Bus.mode_moment.emit(&"candle_out",who.center(),.846)
	if candles.lit==0:
		_score()
		fail("Lights out!", "Keep a candle burning. Jump the rings and parry a star to relight one candle per shower.")
	elif candles.lit==1:
		notice("Last candle!",RED,1.32)
	else:
		notice("Candle out!   %d left"%candles.lit,RED,1.1)


func on_clock() -> bool:
	return not closing and super.on_clock()


func tick(delta: float) -> void:
	if closing:
		_end_scene(delta)
	else:
		super.tick(delta)


func advance(dt: float) -> void:
	if not _announced:
		_announced = true
		_call()
	if plan.stitches<=0:
		_next()
		if closing:
			return
	var before := plan.clock
	plan.advance(dt)
	_hurt = maxf(.0,_hurt-dt*4.4)
	_flare = maxf(.0,_flare-dt*2.71)
	stage.perform(plan.cue,plan.clock,_hurt,_flare)
	hits.play(before)
	if plan.cue.kind==K.BOW and before<plan.cue.due+plan.cue.hold and plan.exposed():
		Bus.mode_moment.emit(&"heart_opens",stage.king.heart(),.86)
		_score_in = .0
	if plan.over():
		_next()
	_score_in -= dt
	if _score_in<=.0 and not closing:
		_score()
		_score_in = .055


func _next() -> void:
	var live: Array[Vector3] = []
	for who in team:
		if active(who) and who.center().y>-.28:
			live.append(who.global_position)
	plan.next(live)
	hits.begin()
	if plan.won:
		closing = true
		winning_at = game.replay.tape.now if game.replay else elapsed
		_contact = stage.king.heart()
		_score()
		stage.perform(plan.cue,.0)
		flourish(plan.cue.goal+Vector3.UP,GREEN,2.16)
		Bus.mode_moment.emit(&"king_unravels",stage.king.heart(),1.)
		return
	_call()
	_score_in = .0


func _call() -> void:
	var cue := plan.cue
	var place := stage.king.head.global_position
	match cue.kind:
		K.SALUTE:
			Bus.mode_moment.emit(&"king_greet",place,.89)
		K.SLAM:
			Bus.mode_moment.emit(&"spring_ready",cue.goal,.73)
		K.SWEEP:
			Bus.mode_moment.emit(&"spring_twist",cue.sweep_at(cue.due),.79)
		K.ROAR:
			Bus.mode_moment.emit(&"king_inhale",place,.95)
		K.SHOWER:
			candles.shower()
			Bus.mode_moment.emit(&"star_shower",stage.king.heart(),.85)
		K.BOW:
			Bus.mode_moment.emit(&"overbalance",place,.86)
		K.RISE:
			Bus.mode_moment.emit(&"king_rise",place,.8)
		K.TEAR:
			change_score("music_starfall" if plan.act==1 else "music_last_stand")
			notice("Act %s   ·   %s"%[ACTS[plan.act],"Starfall" if plan.act==1 else "Last stand"],GOLD,1.956)
			Bus.mode_moment.emit(&"royal_fury",place,.931)


func _strike(who: Fighter, technique: StringName, power: float, point: Vector3, _dir: Vector3) -> void:
	if not on_clock() or not active(who) or not plan.exposed():
		return
	var amount := plan.strike(who.seat,technique,power)
	if amount==0:
		return
	hero = who
	_hurt = 1.
	_flare = .327 if amount>1 else .181
	_score_in = .0
	flourish(point,GREEN,.66+.29*amount)
	Bus.mode_moment.emit(&"heart_together" if plan.paired else &"heart_strike",point,.726+.085*amount)
	if plan.paired:
		notice("Double act!   +1",GREEN,.894)
		highlight(who,"Double act!",&"heart_together",3.69,team[1-who.seat])
	elif amount>1:
		notice("Two stitches!",GOLD,.774)
	if plan.stitches<=0:
		stage.socket(false)
		Bus.mode_moment.emit(&"heart_break",point,.955)
		if plan.act<2:
			highlight(who,"Crown jewels" if plan.act==0 else "Royal flush",&"heart_break",3.851)


func mark_clip(play: ReplayMoment) -> void:
	match play.move:
		&"heart_break", &"heart_together":
			play.point = stage.king.heart()
			play.way = stage.king.basis.z.normalized()
			play.lead = .794
			play.after = 1.196
		&"wish_caught":
			play.lead = .641
			play.after = 1.077
			for star in stage.wishes:
				if star.live and star.returned and star.sender.seat==play.victim and absf(star.age-star.start)<.045:
					play.tracer = star.body
					break
		&"throne":
			play.at = winning_at
			play.out_at = winning_at
			play.point = _contact
			play.way = RosetteDeck.polar(stage.bearing,1.)
			play.lead = .854
			play.after = 3.37


func _return_star(who: Fighter, _point: Vector3, spent: int) -> void:
	_flare = .294
	_score_in = .0
	if hard and candles.wish(elapsed):
		notice("Candle relit!",GOLD,1.136)
		Bus.mode_moment.emit(&"candle_lit",who.center(),.86)
	elif not hard or elapsed-candles.changed_at>.783:
		notice("Star returned!   +1" if spent else "Last stitch!",GREEN,1.12)
	if active(who):
		who.skin.set_mood(&"smug",.94)


func _drop(index: int, at: Vector3, out: Vector3) -> void:
	if not on_clock():
		return
	var across := out.cross(Vector3.UP)
	for i in 8:
		var point := at+out*2.4*(1. if i<4 else -1.)+across*((i%4)-1.5)*1.039
		sparks.spray(Bursts.Kind.STAR,[GOLD,CREAM,LILAC],3,point,Vector3.UP,3.17,1.81,.78,
				{size=.083,gravity=12.4,spin=7.1})
	if elapsed-_crack_at>.193 or index<8:
		Bus.mode_moment.emit(&"drawer_fall",at,.865)
		_crack_at = elapsed


func _end_scene(dt: float) -> void:
	var before := plan.clock
	plan.advance(dt)
	var t := plan.clock
	stage.perform(plan.cue,t)
	if before<.51 and t>=.51:
		flourish(stage.king.crown.global_position,GOLD,2.)
		Bus.mode_moment.emit(&"royal_spin",stage.king.crown.global_position,.945)
	if before<1.74 and t>=1.74:
		sparks.spray(Bursts.Kind.PUFF,[CREAM,LILAC],17,Vector3.UP*.19,Vector3.UP,3.76,2.8,.67,
				{size=.177,gravity=7.,growth=1.56})
		Bus.mode_moment.emit(&"bobbin_small",Vector3.UP,.94)
	if before<2.186 and t>=2.186:
		flourish(Vector3.UP*1.52,GOLD,1.13)
		Bus.mode_moment.emit(&"crown_drops",Vector3.UP,.875)
	if t>=plan.cue.length:
		closing = false
		headline_high = .109
		clear("Long live the party!",hero)
		closing = success
		if success:
			stage.wave(plan.cue)


func end_round() -> void:
	stage.socket(false)
	stage.hide_marks()
	if not success:
		stage.court.light(-1,.0)


func time_up() -> void:
	if on_clock():
		_score()
		fail("Bobbin holds court",("Jump the rings, then strike the heart together." if team.size()>1 else
				"Charge a punch or dropkick the open heart to pull two stitches."))


func _score() -> void:
	star(0,hits.wave_hits==0,"%d missed"%hits.wave_hits,true)
	star(1,falls==0,"%d tumbles"%falls,true)
	time_star()
	var count := "%s   ·   %d/%d"%[ACTS[plan.act],plan.stitches,plan.capacity]
	var cue := plan.cue
	var t := plan.clock
	var health := float(plan.stitches)/plan.capacity
	match cue.kind:
		K.SALUTE:
			set_goal("Unpick his crown","crown",count,health)
		K.SLAM:
			set_goal("Dodge the paw","paw",count,health,t<cue.due)
		K.SWEEP:
			set_goal("Jump the sweep","paw",count,health,t<cue.due+cue.hold)
		K.ROAR:
			var call := ["Jump the ring","Jump both rings","Jump all three rings"]
			set_goal(call[cue.count-1],"shield",count,health)
		K.SHOWER:
			set_goal("Parry falling stars","star",count,health)
		K.BOW:
			if plan.exposed():
				set_goal("Strike the heart!","heart",count,(cue.length-t)/cue.tail,t>cue.length-.48)
			else:
				set_goal("Clear the crown","crown",count,health,t<cue.due)
		K.RISE:
			set_goal("Bobbin’s back up","crown",count,health)
		K.TEAR:
			set_goal("Get off the red!","compass",count,health,true)


func checkpoint(who: Fighter) -> Transform3D:
	# A saved spot can be gone by the time the fighter returns. Choose
	# a broad, intact drawer and leave room for the other seat.
	var seat := who.seat
	var best := Vector3.ZERO
	var rank := -INF
	var hero_at := who.global_position.slide(Vector3.UP)
	for i in 8:
		var piece := stage.court.drawers[i]
		if piece.state!=RosetteDeck.Condition.SAFE:
			continue
		var at := piece.out*7.29
		var score := -.041*hero_at.distance_to(at)
		var gap := plan.cue.goal.distance_to(at)
		if plan.cue.kind in [K.BOW,K.RISE,K.TEAR]:
			score -= .32*gap
		elif gap<3.21:
			score -= 3.7
		for pal in team:
			if pal==who:
				continue
			var other: Vector3 = pal.global_position if active(pal) else _home.get(pal,Transform3D.IDENTITY).origin
			if at.distance_squared_to(other)<2.63*2.63:
				score -= 4.
		if score>rank:
			rank = score
			best = at
	if best==Vector3.ZERO:
		best = stage.court.polar(PI*seat,stage.court.ROAD)
	return Playset.stand(best+Vector3.UP*.105,Vector3.ZERO)


func aims(_who: Fighter) -> Vector3:
	if plan.exposed():
		return stage.king.heart()
	if plan.cue.kind==K.BOW:
		return plan.cue.goal+Vector3.UP
	return Vector3.UP*2.41


func watch_from(_who: Fighter) -> PackedVector3Array:
	var above := Vector3.UP*lerpf(7.241,2.89,smoothstep(.326,.997,stage.dip))
	return PackedVector3Array([above,Vector3(-2.056,1.41,.0),Vector3(2.056,1.41,.0),stage.king.heart()])


func _escape(who: Fighter) -> bool:
	var feet := who.driver.global_position
	return feet.y>-.8 and stage.court.present(feet) and not stage.court.present(feet,2.46)


func _hop(who: Fighter) -> float:
	var cue := plan.cue
	if cue.kind==K.ROAR:
		return hits.wave_eta(who)
	if cue.kind==K.SWEEP:
		var here := who.driver.global_position
		if cue.sweep_gap(here)<.16:
			return cue.time_of_sweep(here)-plan.clock-cue.hold*cue.MITT/(2.*cue.SWING*cue.radius)
	return INF


func wish(who: Fighter) -> Dictionary:
	var help_up := assist(who)
	if help_up:
		return help_up
	return {spot=plan.cue.goal,steer=_substitute}


func _substitute(bot: Bot, intent: Intent) -> Vector3:
	return RoyalSecond.drive(bot,intent,plan,hits,_hop(bot.me))


func objective(who: Fighter) -> StringName:
	if who.state!=Fighter.State.ACTIVE or who.grip.is_busy():
		return &""
	if plan.exposed() and stage.king.heart().distance_to(who.center())<2.321:
		return &"punch"
	var hop := _hop(who)
	if hop>-.093 and hop<.61 and who.is_grounded():
		return &"jump"
	var star := hits.incoming(who)
	if star and star.arriving(star.age)<.47:
		return &"guard"
	return &""


## Reserve the space between the players’ heads for the open jewel.
func tag_below(who: Fighter) -> bool:
	return stage.crouch>.45 and who.state==Fighter.State.ACTIVE and who.center().distance_to(stage.king.heart())<3.73


func tag_prompt(_who: Fighter, _hud: Hud, _seat: int) -> StringName:
	return &""


func beacons(hud: Hud, seat: int, marks: RefCounted) -> void:
	var cue := plan.cue
	var closest: Fighter
	var measure := INF
	var need := false
	for who in team:
		if not active(who) or (seat>=0 and seat!=who.seat):
			continue
		need = true
		if _escape(who):
			var dot := who.driver.global_position.slide(Vector3.UP).normalized()
			var home := dot*(3.38 if who.driver.global_position.length()<10.14 else 7.67)
			TravelHud.mark(hud,marks,home+Vector3.UP*.33,"compass",GOLD,"In!")
			continue
		if can_rescue(who) or who.state!=Fighter.State.ACTIVE:
			continue
		var prompt := objective(who)
		var footing := who.driver.global_position
		if prompt==&"jump" and not who.is_guarding():
			TravelHud.task(hud,marks,who,footing+Vector3.UP*.31,"paw",prompt,"Jump!",GOLD)
		elif prompt==&"guard" and not who.is_guarding():
			var star := hits.incoming(who)
			TravelHud.task(hud,marks,who,star.target+Vector3.UP*.76,"shield",prompt,"Parry",LILAC)
		elif cue.kind==K.SLAM and plan.clock<cue.due and footing.distance_to(cue.goal)<cue.PAW+.27:
			TravelHud.mark(hud,marks,cue.goal+Vector3.UP*.43,"paw",RED,"Move!",false)
		elif cue.kind==K.BOW and plan.clock<cue.due and cue.bow_gap(footing)<.06:
			TravelHud.mark(hud,marks,footing+Vector3.UP*.31,"crown",RED,"Out!",false)
		if plan.exposed() and who.center().distance_to(stage.king.heart())<measure:
			measure = who.center().distance_to(stage.king.heart())
			closest = who
	if plan.exposed() and need:
		var heart := stage.king.heart()
		if closest and measure<3.15:
			TravelHud.task(hud,marks,closest,heart,"heart",&"punch","Strike!",GREEN,
					(cue.length-plan.clock)/cue.tail)
		else:
			TravelHud.mark(hud,marks,heart,"heart",GREEN,"Here!")
