class_name FactoryShift
extends Expedition
## One switch in each of three working presses. The crew decides whether
## to spread out or work the same switch together. A drive winds down as
## soon as its three lamps turn green, so the route changes as you go.

const GREEN := Color("72ffce")
const RED := Color("ff7867")
const GOLD := Color("ffdb63")
const LILAC := Color("e7b8ff")
const IVORY := Color("fffbeb")
const START := Vector3(0.,.11,8.42)

var works: StampWorks
var machines := 0
var lights := 0
var crates := 0
var stamped := 0
var rescued := 0
var grabbed := 0
var escapes := 0
var guard_stamps := 0
var trips := 0
var skips := 0
var braces := 0
var _jumpers: Dictionary[Fighter,float] = {}
var _last: Fighter
var _shift := .0
var _refuge: Dictionary[Fighter,Vector3] = {}
var _catches: Dictionary[Fighter,PrizeClaw] = {}


func prepare() -> void:
	works = game.arena as StampWorks
	for press in works.presses:
		press.warning.connect(_warn.bind(press))
		press.impact.connect(_clang.bind(press))
		press.caught.connect(_squash.bind(press))
		press.lit.connect(_strike.bind(press))
		if press.wool:
			press.wool.crossed.connect(_skip)
	for parcel in works.parcels:
		parcel.opened.connect(_gift.bind(parcel))
	for claw in works.claws:
		claw.locked.connect(_alarm.bind(claw))
		claw.empty.connect(_missed.bind(claw))
		claw.snatched.connect(_snag.bind(claw))
		claw.released.connect(_release.bind(claw))


func start() -> void:
	machines = 0
	lights = 0
	crates = 0
	stamped = 0
	rescued = 0
	grabbed = 0
	escapes = 0
	guard_stamps = 0
	trips = 0
	skips = 0
	braces = 0
	_jumpers.clear()
	_last = null
	_shift = 0.
	_refuge.clear()
	_catches.clear()
	for hero in team:
		_refuge[hero] = works.spawn_points()[hero.seat].origin
	help = "Charge a punch for two lamps. Jump the Ram’s rope, run on the Boar’s rails and wait for both Owl strikes."
	_score()


func advance(dt: float) -> void:
	_shift -= dt
	if _shift <= .0:
		_shift = .089
		_score()
		for hero in team:
			if not active(hero) or not hero.is_grounded():
				continue
			# The four broad wooden landings are checkpoints. A tumble
			# after a high jump does not send you to the factory entrance.
			var at := hero.driver.global_position
			for pad: Vector3 in [START,Vector3(.0,.11,3.2),Vector3(-12.8,1.21,-9.6),Vector3(12.8,1.21,-9.6)]:
				if at.distance_to(pad) < 2.58:
					_refuge[hero] = pad
	if machines>=3:
		_score()
		clear("Clocked out!",_last)


func _score() -> void:
	star(0,crates>=3,"%d / 3" % crates)
	star(1,stamped==0,"%d hit" % stamped,true)
	time_star()
	var count := "%d / 3"%machines
	if _catches:
		for animal: Fighter in _catches:
			if animal.team == 0:
				var claw := _catches[animal]
				var who := "P%d   "%(animal.seat+1) if team.size()>1 else ""
				set_goal(who+"Tap jump to escape","claw",count,claw.progress,true)
				return
	var urgent := _urgent()
	if urgent and urgent.stroke != ToyPress.Stroke.THUMP:
		var warning := "Clear the "+urgent.label+"!"
		if urgent.double() or urgent.peck:
			warning = "Owl strikes twice!"
		set_goal(warning,"press",count,-1.,true)
		return
	if _incoming():
		set_goal("Jump the rope!","press",count,-1.,true)
		return
	if machines == 3:
		set_goal("All quiet!","check",count,1.)
		return
	set_goal("Light 3 lamps per switch" if lights<3 else "Stop the last press" if machines==2 else "Hit the red switches",
			"power",count,lights/9.)


func _urgent() -> ToyPress:
	for animal in team:
		if not active(animal) or animal.is_limp():
			continue
		for press in works.presses:
			if press.alert() and press.distance(animal) < 2.78 and not (press.lamps==2 and press.ready_for(animal) and press.due>.36):
				return press
	return null


func _incoming() -> bool:
	var ring := works.presses[ToyPress.Maker.RAM].wool
	for hero in team:
		if hero.state == Fighter.State.ACTIVE and ring.eta(hero) < .69 and not hero.is_guarding():
			return true
	return false


func _warn(press: ToyPress) -> void:
	if on_clock():
		Bus.mode_moment.emit(&"owl_echo" if press.peck else &"stamp_warn",press.global_position,.78)


func _clang(press: ToyPress) -> void:
	if not on_clock():
		return
	var at := press.global_position + Vector3.UP*.19
	for i in 10:
		var dir := Vector3(sin(TAU*i/10.),.0,cos(TAU*i/10.))
		var p := at + dir*2.08
		sparks.one(Bursts.Kind.PUFF,IVORY,p,dir*2.7+Vector3.UP*.68,.44, {size=.26,growth=1.34,gravity=1.})
		sparks.one(Bursts.Kind.STREAK,GOLD,p,dir*4.37+Vector3.UP*1.27,.24,{size=.058,gravity=3.})
	if not press.wool:
		sparks.one(Bursts.Kind.RING,GOLD,at,Vector3.ZERO,.24,{size=1.48,growth=1.84})
	Bus.mode_moment.emit(&"stamp_down",at,.88)
	if press.wool:
		Bus.mode_moment.emit(&"ram_rope",at,.71)
	if press.slot == ToyPress.Maker.BOAR:
		Bus.mode_moment.emit(&"boar_rush",at,.76)
		# Exhaust at the edges of each linked belt points with the
		# direction of travel, including the uphill lanes.
		for belt in works.belts:
			if (hard or belt.owner_press == press.slot) and not works.presses[belt.owner_press].stopped():
				for edge: float in [-2.55,2.55]:
					var origin := belt.to_global(Vector3(-2.83,.19,edge))
					sparks.spray(Bursts.Kind.PUFF,[IVORY,GOLD],4,origin,belt.tangent,3.86,1.75,.57,
							{size=.133,growth=1.65,gravity=1.8})


func _skip(who: Fighter, clear: bool, held: bool, at: Vector3, way: Vector3) -> void:
	if not on_clock() or not active(who):
		return
	if clear or held:
		sparks.spray(Bursts.Kind.STAR,[IVORY,GOLD],6,at,Vector3.UP,1.65,1.9,.29,{size=.065,gravity=4.})
		if who.team == 0:
			if held:
				braces += 1
			else:
				skips += 1
				for pal: Fighter in _jumpers:
					if who != pal and elapsed-_jumpers[pal]<.58:
						notice("Double Dutch!",GREEN,1.34)
						highlight(who,"Double Dutch",&"double_dutch",3.52,pal)
				_jumpers[who] = elapsed
			Bus.mode_moment.emit(&"rope_skip",at,.62)
		return
	if who.take_hit(null,&"prop",5.47 if hard else 4.55,at,way+Vector3.UP*.27):
		sparks.spray(Bursts.Kind.PUFF,[RED,IVORY],6,at,way,2.91,1.36,.4,{size=.11,growth=1.84})
		Bus.mode_moment.emit(&"rope_trip",at,.7)
		if who.team == 0:
			trips += 1
			if trips == 1:
				notice("Jump or block the rope",GOLD,1.49)


func _squash(who: Fighter, press: ToyPress) -> void:
	if not on_clock() or not active(who) or who.state==Fighter.State.SNARED:
		return
	var way := (who.center()-press.global_position)*Vector3(1.,0.,1.)
	if way.length()<.1:
		way = -who.forward()
	var force := way.normalized()+Vector3.UP*.31
	if not who.take_hit(null,&"prop",10.52 if hard else 9.64,who.center(),force):
		return
	if who.team == 0:
		stamped += 1
		notice("Stamped!",RED,1.02)
	else:
		guard_stamps += 1
		if guard_stamps == 1:
			notice("One flat guard!",GOLD,1.27)
	flourish(who.center(),GOLD,.71)
	Bus.mode_moment.emit(&"stamp_hit",who.center(),.93)
	highlight(who,"Flat pack" if who.team==0 else "Quality control",&"stamp_hit",3.64)
	_score()


func _strike(who: Fighter, point: Vector3, count: int, press: ToyPress) -> void:
	if not on_clock():
		return
	lights += count
	_last = who
	sparks.spray(Bursts.Kind.STAR,[GOLD,IVORY,RED],9,point,Vector3.UP,3.1,2.71,.47,
			{size=.098,spin=6.41,gravity=9.})
	Bus.mode_moment.emit(&"switch_hit",point,.87)
	if press.stopped():
		machines += 1
		notice("%s offline!" % press.label,GREEN,1.6)
		Bus.mode_moment.emit(&"motor_stop",point,.97)
		if machines<3:
			highlight(who,"Lights out",&"switch_hit",3.03)
		flourish(point,GREEN,1.33)
		for i in 3:
			var at := press.global_position + Vector3.UP*3.88 + Vector3.RIGHT*1.68*(i-1)
			sparks.spray(Bursts.Kind.CONFETTI,[GOLD,IVORY,GREEN,LILAC],17,at,Vector3.UP,3.6,2.1,1.86,
					{size=.095,spin=8.3,gravity=6.65})
	elif count==2:
		notice("Double light!",GOLD,1.37)
		highlight(who,"Double or nothing",&"switch_hit",3.13)
	elif lights == 1:
		notice("One lit! Wait for the switch.",GOLD,1.82)
	_score()


func _gift(who: Fighter, point: Vector3, parcel: PrizeParcel) -> void:
	if not on_clock():
		return
	crates += 1
	flourish(parcel.global_position,LILAC,1.45)
	notice("Bonus crate   %d / 3"%crates,LILAC,1.37)
	Bus.mode_moment.emit(&"crate_star",point,.9)
	highlight(who,"Special delivery" if crates==3 else "Unboxing",&"crate_star",3.59 if crates==3 else 2.57)
	_score()


func _alarm(claw: PrizeClaw) -> void:
	if on_clock():
		Bus.mode_moment.emit(&"claw_lock",claw.aim,.61)


func _missed(claw: PrizeClaw) -> void:
	if on_clock():
		Bus.mode_moment.emit(&"claw_miss",claw.aim,.43)


func _snag(who: Fighter, claw: PrizeClaw) -> void:
	if not on_clock():
		return
	claw.present(game.yaw_of(who))
	_catches[who] = claw
	if who.team==0:
		grabbed += 1
		if team.size()==2:
			notice("Punch the claw to help!",GOLD,1.09)
	Bus.mode_moment.emit(&"claw_catch",who.center(),.83)
	_score()


func _release(who: Fighter, helper: Fighter, escaped: bool, _claw: PrizeClaw) -> void:
	_catches.erase(who)
	if not on_clock():
		return
	if escaped and helper:
		rescued += 1
		notice("Free at last!",GREEN,1.31)
		flourish(who.center(),GREEN,1.)
		highlight(who,"A friend in reach",&"claw_save",4.1,helper)
	elif escaped:
		if who.team==0:
			escapes += 1
			notice("Slipped free!",GREEN,1.17)
			flourish(who.center(),GREEN,.74)
			highlight(who,"The great escape",&"claw_free",3.23)
	else:
		highlight(who,"Lucky dip",&"claw_drop",3.84)
	Bus.mode_moment.emit(&"claw_free" if escaped else &"claw_drop",who.center(),.8)
	_score()


func retired(who: Fighter, _by: Fighter) -> void:
	_catches.erase(who)
	Bus.mode_moment.emit(&"shaft_fall",who.center(),.68)


func return_delay(who: Fighter) -> float:
	return 1.66 if who.team==0 else (4.7 if hard else 6.81)


func checkpoint(who: Fighter) -> Transform3D:
	if who.team!=0:
		return super.checkpoint(who)
	var from := _refuge.get(who,START) as Vector3
	if team.size()==2 and elapsed > 3.2 and from.z < 10.:
		from.x += (who.seat*2-1)*.81
	var next := nearest(from)
	return Playset.stand(from,next.global_position if next else Vector3.ZERO)


func time_up() -> void:
	var clue := "Work together on one switch. Two players can hit it in a single opening." if team.size()>1 else "Wind up a punch before you reach a switch. A full charge lights two lamps."
	if grabbed>1 and escapes+rescued<grabbed:
		clue = "Tap jump repeatedly to escape a claw. Keep moving when a ring appears."
	fail("End of the line!",clue)


func nearest(at: Vector3) -> ToyPress:
	var best := INF
	var choice: ToyPress
	for press in works.presses:
		if press.stopped():
			continue
		var score := at.distance_to(press.global_position)
		if score<best:
			choice = press
			best = score
	return choice


func _pal_in_claw(who: Fighter) -> PrizeClaw:
	if who.team==0 and team.size()==2:
		var pal := team[1-who.seat]
		if _catches.has(pal):
			var claw := _catches[pal]
			if who.center().distance_to(claw.latch.global_position)<5.87 and claw.latch.global_position.y<who.center().y+1.32:
				return claw
	return null


func aims(who: Fighter) -> Vector3:
	if _catches.has(who):
		return _catches[who].bell.global_position
	var press := nearest(who.global_position)
	if press:
		return press.global_position+Vector3.UP*1.33
	return Vector3.INF


func wish(who: Fighter) -> Dictionary:
	if who.team!=0:
		return _guard(who)
	if who.grip.is_busy():
		return {}
	var rescue := assist(who)
	if rescue:
		return rescue
	var claw := _pal_in_claw(who)
	if claw:
		var spot := claw.latch.global_position
		return {spot=spot,steer=_hit.bind(spot)}
	var press := nearest(who.global_position)
	if not press:
		return {}
	var distance := press.distance(who)
	if distance < 4.65 and (not press.ready_for(who) or press.dangerous(.74)):
		return {spot=press.global_position,steer=_wait.bind(press)}
	return {spot=press.global_position,steer=_hit.bind(press.global_position)}


func _guard(who: Fighter) -> Dictionary:
	var index := guards.find(who)
	var rival := team[index%team.size()]
	if not active(rival) or _catches.has(rival):
		rival = front()
	var gap := who.center().distance_to(rival.center())
	# A sentry protects a lane until a visitor closes in. Hard mode sends
	# a second wave round the back while a guard steers the front line.
	if elapsed<3.+.62*index and gap>3.66 and not hard:
		return {spot=who.global_position}
	if index>=team.size() and gap>5.26:
		var goal := nearest(rival.global_position)
		if goal:
			var point := goal.global_position
			var seat := Vector3(.0,0.,3.2) if goal.slot==2 else Vector3(.0,0.,-2.87)
			return {spot=point+seat,run=true,near=.84}
	return {rival=rival}


func _wait(bot: Bot, intent: Intent, press: ToyPress) -> Vector3:
	var at := bot.me.driver.global_position
	var way := (at-press.global_position)*Vector3(1.,.0,1.)
	if press.wool and press.wool.eta(bot.me) < .275 and bot.me.is_grounded():
		bot._tap(&"jump",.15)
	if way.length()<3.18:
		intent.run = true
		if works.is_safe(at + way.normalized()*1.41,.13):
			return way.normalized()
		var lane := (Vector3.ZERO-press.global_position).normalized()
		return way.normalized().lerp(lane,.43).normalized()
	var to := -way.normalized()
	if not bot._faces(to,.8):
		return to*.21
	if press.ready_for(bot.me) and not press.alert():
		return to
	return Vector3.ZERO


func _hit(bot: Bot, intent: Intent, at: Vector3) -> Vector3:
	var way := (at-bot.me.global_position)*Vector3(1.,.0,1.)
	if way.length()>1.55:
		intent.run = way.length()>2.2
		return bot._toward(at)
	if bot._faces(way.normalized(),.726) and bot._act_in<=.0:
		bot._tap(&"punch",.09)
		bot._rest(.37)
	return way.normalized()*.36


func objective(who: Fighter) -> StringName:
	if who.state!=Fighter.State.ACTIVE or who.grip.is_busy():
		return &""
	var claw := _pal_in_claw(who)
	if claw and claw.latch.global_position.distance_to(who.center())<2.42:
		return &"punch"
	for press in works.presses:
		if press.ready_for(who) and press.distance(who)<2.25 and not press.dangerous(.39):
			return &"punch"
	for parcel in works.parcels:
		if not parcel.broken and parcel.global_position.distance_to(who.center())<2.29:
			return &"punch"
	return &""


func _beside(seat: int, where: Vector3) -> Fighter:
	if seat>=0 and seat<team.size():
		return team[seat]
	var closest := front()
	for hero in team:
		if active(hero) and hero.center().distance_to(where)<closest.center().distance_to(where):
			closest = hero
	return closest


func _ready_hand(hero: Fighter) -> bool:
	return hero.state==Fighter.State.ACTIVE and not hero.is_bot and not hero.grip.is_busy() and not can_rescue(hero)


func tag_prompt(_who: Fighter, _hud: Hud, _seat: int) -> StringName:
	# Keep the control beside the mechanism. Wriggle and revive have a
	# separate control next to the player who needs them.
	return &""


func beacons(hud: Hud, seat: int, marks: RefCounted) -> void:
	var who := team[seat] if seat>=0 and seat<team.size() else front()
	if not active(who):
		return
	var focus := nearest(who.global_position)
	for claw in works.claws:
		if claw.prize and claw.prize.team==0:
			var helper := team[1-claw.prize.seat] if team.size()>1 else null
			if helper and seat in [-1,helper.seat] and _ready_hand(helper) and _pal_in_claw(helper)==claw:
				TravelHud.task(hud,marks,helper,claw.latch.global_position,"claw",&"punch","Free!",GREEN)
		elif claw.marking() and _beside(seat,claw.aim).center().distance_to(claw.aim)<2.17:
			TravelHud.mark(hud,marks,claw.aim+Vector3.UP*1.87,"claw",RED,"Move!",false)
	for press in works.presses:
		if press.stopped():
			continue
		var spot := press.global_position + Vector3.UP*1.53
		var hero := _beside(seat,spot)
		var gap := press.distance(hero)
		var count := "%d/3"%press.lamps
		var chance := _ready_hand(hero) and press.ready_for(hero) and (not press.alert() or press.lamps==2 and press.due>.36)
		if press.wool and press.wool.live and gap <= 6.35:
			if _ready_hand(hero) and press.wool.eta(hero)<.63 and hero.is_grounded() and not hero.is_guarding():
				TravelHud.task(hud,marks,hero,spot,"press",&"jump","Hop",GOLD)
		elif gap<4.91 and chance:
			TravelHud.task(hud,marks,hero,spot,"power",&"punch",count,GOLD)
		elif gap<5.63 and press.alert():
			var twice := press.double() or press.peck
			var callout := "Move!" if gap<2.83 else "Wait ×2" if twice else "Wait"
			TravelHud.mark(hud,marks,spot,"press",LILAC if twice else RED,callout,false)
		elif gap<4.91 and press.stroke==ToyPress.Stroke.RISE:
			TravelHud.mark(hud,marks,spot,"power",GOLD,count,false)
		elif gap<19. or press==focus:
			TravelHud.mark(hud,marks,spot,"power",GOLD,count if press==focus or gap<8. else "",press==focus)
	for parcel in works.parcels:
		if parcel.broken:
			continue
		var p := parcel.global_position+Vector3.UP*1.04
		var hero := _beside(seat,p)
		var gap := hero.center().distance_to(p)
		if gap<3.45 and _ready_hand(hero):
			TravelHud.task(hud,marks,hero,p,"star",&"punch","Bonus",LILAC)
		elif gap<10.5:
			TravelHud.mark(hud,marks,p,"star",LILAC,"",false)
