class_name Sharkbait
extends Expedition
## A fight to keep the Islander afloat. Guard at a valve to seal it,
## or use a fist on an armed deck gun to keep the next leak from opening.
## Timed blocks still send a shot back when both guns are empty.

const SURF := Color("77ffdf")
const GOLD := Color("ffdc68")
const HOT := Color("ff7561")
const BULLET := Color("ff9c41")
const PATCH_RANGE := 2.01
const REACH := 2.06

var bay: Anchorage
var book := BaySchedule.new()
var hull := 100.
var leaks := 0
var impacts := 0
var patches := 0
var assisted := 0
var parries := 0
var guns := 0
var shots := 0
var kos := 0
var thrown := 0
var worst := 100.
var _wet := 0.
var _tilt := 0.
var _pace := 0.
var _low := false
var _last: Fighter
var _on_duty: Dictionary[Fighter,BilgePump] = {}
var _working: Dictionary[BilgePump,Fighter] = {}


func prepare() -> void:
	# The biggest broadside can carry a body thirty metres from the
	# centreline. Stay with it to the splash, even well beyond the rails.
	follow_margin = 38.
	bay = game.arena as Anchorage
	for gun in bay.guns:
		gun.target.pressed.connect(_swat.bind(gun))
		gun.discharged.connect(_fire)
		gun.stopped.connect(_save.bind(gun))
		gun.splintered.connect(_hit_wood)
	for pump in bay.pumps:
		pump.target.pressed.connect(_crank.bind(pump))
	for attack in bay.attacks:
		attack.impact.connect(_breach)
		if attack is Broadside:
			attack.fired.connect(_boom)
			attack.parried.connect(_plunge)
		elif attack is BoardingShark:
			attack.leapt.connect(func(at: Vector3) -> void:
				if on_clock():
					Bus.mode_moment.emit(&"shark_leap",at,.8))


func start() -> void:
	book.begin(round_time,hard,team.size()>1)
	hull = 100.
	worst = 100.
	leaks = 0
	impacts = 0
	patches = 0
	assisted = 0
	parries = 0
	guns = 0
	shots = 0
	kos = 0
	thrown = 0
	_tilt = 0.
	_pace = 0.
	_wet = .0
	_low = false
	_last = null
	_on_duty.clear()
	_working.clear()
	# One clear lesson before any guns are live. The centre pump on
	# the far side sits directly ahead of both players.
	bay.pumps[1].leak()
	bay.pumps[1].advance(.0,.0)
	_wear(.0)
	_score()


func advance(dt: float) -> void:
	var old := book.wave
	var threat := book.next(elapsed,bay)
	if book.wave > old:
		var words := "Second broadside!" if book.wave == 1 else "Last broadside!"
		notice(words,GOLD,2.06)
		Bus.mode_moment.emit(&"all_hands",bay.ship.position,1.)
	if threat:
		_look_out(threat)
	_pumps(dt)
	_wear(dt)
	if settled:
		return
	_score()
	_pace = maxf(.0,_pace-dt)
	if hull < 28. and not _low:
		notice("Taking on water!",HOT,1.43)
		Bus.mode_moment.emit(&"hull_low",bay.ship.position,.87)
		_low = true
	elif hull > 37.:
		_low = false
	var wave := elapsed/(round_time/3.)
	bay.storm = .47*smoothstep(.713,1.12,wave)+.53*smoothstep(1.69,2.21,wave)


func _look_out(threat: BayAttack) -> void:
	var words := "Shark!" if threat.jaws else "Incoming!"
	if book.launched == 1 or shots == 0 and book.launched <= 3:
		words += "  Punch a lit cannon!"
	notice(words,GOLD,2.46 if book.launched == 1 else 1.34)
	Bus.mode_moment.emit(&"shark_fin" if threat.jaws else &"light_fuse",threat.at_risk(),.84)


func _wear(dt: float) -> void:
	leaks = 0
	var listing := 0
	for pump in bay.pumps:
		if pump.broken:
			leaks += 1
			listing += pump.side
	_tilt = clampf(listing*.42,-1.,1.)
	if leaks > 0:
		var rate := (.849 if hard else .614)*(1.+float(leaks-1)*.783)
		_hull(-rate*dt)
		_wet += dt
		if _wet >= 1.84:
			_wet = 0.
			var source := nearest_leak(front())
			if source:
				Bus.mode_moment.emit(&"bilge_bubble",source.global_position,.39)
	else:
		_wet = .0
	bay.lean = _tilt
	bay.flooding = 1.-hull*.01


func _hull(change: float) -> void:
	hull = clampf(hull+change,.0,100.)
	worst = minf(worst,hull)
	bay.flooding = 1.-hull*.01
	if hull <= .0 and on_clock():
		_score()
		Bus.mode_moment.emit(&"hull_lost",bay.ship.position,.99)
		fail("Glug, glug…","Hold guard at a leak to seal it. Punch a lit cannon before the next hit.")


func _percent() -> int:
	return maxi(1 if hull > .0 else 0,floori(hull+.0001))


func _score() -> void:
	var gauge := "%d%% hull" % _percent()
	star(0,thrown>=3,"%d / 3" % mini(3,thrown))
	star(1,falls==0,"%d falls" % falls if falls!=1 else "1 fall",true)
	star(2,hull>=80.,gauge,true)
	var wave := "%d/3" % (book.wave+1)
	var busy := urgent()
	if leaks > 0:
		var line := "Patch the leak" if leaks == 1 else "Patch %d leaks" % leaks
		set_goal("%s   •   %s" % [line,wave],"patch",gauge,hull*.01,hull<30.)
		help = "Hold guard beside a spraying pump. Two pairs of paws work faster together."
	elif busy:
		set_goal("Man the guns   •   "+wave,"gun",gauge,hull*.01,hull<30.)
		help = "Punch a lit gun to stop an attack. A last-second guard facing the sea can turn it back too."
	else:
		set_goal("Repel the pirates   •   "+wave,"ship",gauge,hull*.01,hull<30.)
		help = "Punch a lit gun to stop an attack. Throw pirates over the rail to buy time."


func urgent() -> BayAttack:
	var best: BayAttack
	for a in bay.attacks:
		if a.incoming() and not a.reserved and (not best or a.due < best.due):
			best = a
	return best


func nearest_leak(who: Fighter, apart := false, radius := INF) -> BilgePump:
	var best: BilgePump
	var closest := radius
	for pump in bay.pumps:
		if not pump.broken:
			continue
		var dist := who.global_position.distance_to(pump.global_position)
		if apart and team.size()>1:
			var pal := team[1-who.seat]
			if active(pal) and pal.global_position.distance_to(pump.global_position)+.93 < dist:
				dist += 8.
		if dist < closest:
			best = pump
			closest = dist
	return best


func nearest_gun(who: Fighter, radius := INF, bank := 0) -> DogGun:
	var best: DogGun
	var closest := radius
	for gun in bay.guns:
		if not gun.loaded() or not gun.aim or gun.aim.reserved or not gun.aim.incoming():
			continue
		if bank != 0 and gun.side != bank:
			continue
		var dist := gun.global_position.distance_to(who.global_position)
		if dist < closest:
			best = gun
			closest = dist
	return best


func _pumps(dt: float) -> void:
	_working.clear()
	_on_duty.clear()
	for who in team:
		if not active(who) or not who.intent.guard or not who.strikes.guarding or can_rescue(who):
			continue
		var pump := nearest_leak(who,false,PATCH_RANGE)
		if not pump or pump.distance(who)>PATCH_RANGE:
			continue
		_on_duty[who] = pump
		_working[pump] = who
	# First assign every pair of paws. Otherwise a seal just over the
	# line on P1's half of the last tick loses P2's assist.
	for pump in _working:
		var paired := _on_duty.size() > _working.size()
		var amount := dt / (1.212 if hard else 1.037)
		if _patch(pump,amount*(2.28 if paired else 1.)):
			_seal(_working[pump],pump,paired)


func _patch(pump: BilgePump, amount: float) -> bool:
	var turn := floori(pump.work*3.)
	if pump.patch(amount):
		return true
	if turn < floori(pump.work*3.):
		Bus.mode_moment.emit(&"pump_stroke",pump.global_position,.48+.15*turn)
	return false


func _crank(who: Fighter, _move: StringName, _power: float, _point: Vector3, _way: Vector3, pump: BilgePump) -> void:
	if not on_clock() or who.team != 0 or not pump.broken:
		return
	if _patch(pump,.251 if hard else .336):
		_seal(who,pump,_working.has(pump) and _working[pump]!=who)
	elif _pace <= .0:
		_pace = 1.85
		notice("Hold guard to patch!",GOLD,1.23)


func _seal(who: Fighter, pump: BilgePump, together: bool) -> void:
	patches += 1
	_last = who
	if together:
		assisted += 1
	var health := 5.61 if together else 4.28
	_hull(health)
	var where := pump.global_position + Vector3.UP*.82
	flourish(where,SURF,.87)
	Bus.mode_moment.emit(&"seal_done",where,.86)
	notice("Team repair!" if together else "Plugged!",SURF,1.08)
	if patches == 1 or together or hull < 24.:
		highlight(who,"All paws on deck" if together else "Bailed out!",&"seal_done",2.29 if hull>24. else 3.8)


func _swat(who: Fighter, _move: StringName, _power: float, _point: Vector3, _way: Vector3, gun: DogGun) -> void:
	if not on_clock() or who.team != 0 or not gun.loaded():
		return
	gun.cover(bay.attacks)
	gun.fire(who)


func _fire(at: Vector3, way: Vector3, _who: Fighter) -> void:
	if not on_clock():
		return
	shots += 1
	bay.shove(bay.ship.to_local(at),-.54)
	_boom(at,way)


func _boom(at: Vector3, way: Vector3) -> void:
	if not on_clock():
		return
	sparks.spray(Bursts.Kind.PUFF,[Color("ffefd2"),Color("d4dbec")],14,at,way,2.81,
			1.73,.63,{size=.291,spin=2.3,drag=1.83,growth=1.86})
	sparks.one(Bursts.Kind.FLASH,Color("ffb752"),at+way*.37,Vector3.ZERO,.21,{size=.737,growth=1.83})
	Bus.mode_moment.emit(&"deck_gun",at,1.)


func _hit_wood(at: Vector3) -> void:
	if on_clock():
		flourish(at,BULLET,1.83)
		Bus.mode_moment.emit(&"gun_smoke",at,.56)


func _plunge(at: Vector3) -> void:
	if on_clock():
		Bus.mode_moment.emit(&"big_splash",at,.78)


func _save(attack: BayAttack, at: Vector3, who: Fighter, gun: DogGun) -> void:
	if not on_clock():
		return
	guns += 1
	_last = who
	_hull(2.23)
	flourish(at,SURF,1.68)
	if not attack.jaws:
		# On a quick shot the target may still be in a port on the
		# other ship, nearly thirty metres across the water.
		var back := Vector3.FORWARD*attack.side
		var glow := at+back*.39
		sparks.one(Bursts.Kind.FLASH,Color("ffba56"),glow,back,.268,{size=1.44,growth=1.91})
		sparks.one(Bursts.Kind.RING,SURF,glow,back,.474,{size=.66,growth=4.63,delay=.053})
		for i in 13:
			var spread := Vector3.UP.rotated(Vector3.BACK,TAU*i/13.)
			var ray := back*2.18+spread*(7.61+2.12*sin(float(i)*4.91))
			sparks.one(Bursts.Kind.STREAK,SURF if i%2 else GOLD,glow,ray,.476,
					{size=.092,growth=.094,stretch=4.39,gravity=3.72,drag=2.19})
	if attack.jaws and at.y < BayWater.SEA+.89:
		bay.sea.splash(at,.83)
	notice("Back to the brine!" if attack.jaws else "Direct hit!",SURF,1.174)
	Bus.mode_moment.emit(&"shark_away" if attack.jaws else &"powder_save",at,.984)
	if game.replay:
		game.replay.reel.broadside(who,attack,at,false,gun.round_shot)


func _in_circle(who: Fighter, pump: BilgePump) -> bool:
	var here := pump.to_local(who.global_position)
	return (active(who) and here.y > -.74 and here.y < .939 and
			Vector2(here.x,here.z+1.29).length_squared() < REACH*REACH)


func _breach(attack: BayAttack) -> void:
	if not on_clock():
		return
	var pump := bay.pumps[attack.pump]
	pump.danger = null
	var impact := attack.spray_point()
	var way := -pump.global_basis.z
	way.y = .0
	way = way.normalized()
	var power := 11.92 if attack.jaws else 13.26
	if hard:
		power *= 1.084
	var safe: Array[Fighter] = []
	# Resolve blocks before any hurt, so a timely guard from the other
	# player saves both animals, even when player two gets there last.
	for who in team:
		if not _in_circle(who,pump):
			continue
		var perfect := who.strikes.perfect
		if who.strikes.defend(null,way,power,who.center(),true):
			safe.append(who)
			if perfect:
				attack.repel()
				parries += 1
				_last = who
				_hull(4.38)
				bay.shove(pump.position,.427)
				flourish(impact,SURF,1.61)
				Bus.mode_moment.emit(&"shark_away" if attack.jaws else &"powder_save",impact,.987)
				var name_tag := "No biting!" if attack.jaws else "Return to sender"
				notice(name_tag,SURF,1.56)
				if game.replay:
					game.replay.reel.broadside(who,attack,impact,true)
				return
	for who in game.fighters:
		if who in safe or not _in_circle(who,pump) or who.safe > .0:
			continue
		var side := pump.to_local(who.global_position).x * .264
		var push := way + pump.global_basis.x * side + Vector3.UP * .288
		who.take_hit(null,&"prop",power,who.center(),push.normalized(),true)
	impacts += 1
	bay.shove(pump.position,1.31 if attack.jaws else 1.0)
	_hull(-(6.12 if hard else 4.7) - (2.12 if pump.broken else .0))
	pump.leak()
	sparks.spray(Bursts.Kind.PUFF,[Color("a8ebff"),Color("eafaff")],14,impact,way,3.1,
			2.13,.632,{size=.269,spin=3.62,drag=1.81,growth=1.94})
	sparks.one(Bursts.Kind.RING,BULLET,impact,Vector3.ZERO,.329,{size=.47,growth=4.46})
	Bus.mode_moment.emit(&"chomp" if attack.jaws else &"deck_hit",impact,.96)
	if patches == 0 or leaks > 1:
		notice("Hold guard to patch!",HOT,1.47)


func return_delay(who: Fighter) -> float:
	if who.team == 0:
		return 1.71
	return 5.32 if hard else 6.13


func retired(who: Fighter, by: Fighter) -> void:
	var point := who.center()
	bay.sea.splash(point,1.07)
	_plunge(point)
	if who.team == 0:
		var loss := 6 if hard else 4
		notice("Overboard!   −%d hull" % loss,HOT,1.23)
		_hull(-float(loss))
	elif by and by.team == 0:
		thrown += 1
		if thrown == 3:
			notice("Three overboard!",GOLD,1.58)
			flourish(by.center(),GOLD,.89)
			Bus.mode_moment.emit(&"guard_out",point,.86)
		else:
			notice("Walk the plank!",GOLD,1.004)
			Bus.mode_moment.emit(&"pirate_out",point,.73)
	_score()


func danger(victim: Fighter, by: Fighter) -> void:
	if victim.team == 1 and by and by.team == 0:
		kos += 1


func return_spot(who: Fighter) -> Transform3D:
	# Reproject the starting mark on the rolling deck, even if it has
	# sunk since this animal went into the water.
	return checkpoint(who)


func time_up() -> void:
	if hull <= 0.:
		_hull(.0)
		return
	_score()
	for member in team:
		if active(member):
			_salute(member)
	clear("Shipshape!",_last if _last and active(_last) else front(),_percent())


func _salute(who: Fighter) -> void:
	var focus := who.center()
	for n in 5:
		var angle := TAU*(n+who.seat*.45)/5.
		var outward := Vector3(sin(angle),0.,cos(angle))
		var launch := focus+outward*1.644-Vector3.UP*.29
		var colours := [SURF,GOLD,Color("fff8ef"),Color("f99368")]
		for step in 7:
			var dir := outward.rotated(Vector3.UP,step*.33-1.)
			var velocity := dir*(1.27+step*.17)+Vector3.UP*(6.4+1.51*sin(step*4.957+n))
			sparks.one(Bursts.Kind.STAR,colours[(n+step)%4],launch,velocity,1.36,
					{size=.113,delay=n*.056+step*.014,spin=7.55,gravity=10.1,growth=.47})
		sparks.one(Bursts.Kind.RING,SURF,launch,Vector3.UP*2.25,.461,
				{size=.185,delay=n*.056,growth=4.35})


func aims(who: Fighter) -> Vector3:
	var wet := nearest_leak(who,true)
	if wet:
		return wet.global_position + Vector3.UP
	var target := nearest_gun(who)
	if target:
		return target.global_position + Vector3.UP
	return Vector3.INF


func _about_to_hit(who: Fighter) -> BayAttack:
	for attack in bay.attacks:
		if attack.due < 1.042 and not attack.reserved and _in_circle(who,bay.pumps[attack.pump]):
			return attack
	return null


func objective(who: Fighter) -> StringName:
	if who.grip.prey or who.grip.prop:
		return &"punch"
	if who.grip.is_busy():
		return &""
	if _about_to_hit(who) or nearest_leak(who,false,2.49):
		return &"guard"
	if nearest_gun(who,2.47):
		return &"punch"
	for enemy in guards:
		if active(enemy) and enemy.is_limp() and not enemy.grip.holder and who.center().distance_to(enemy.center()) < 2.37:
			return &"grab"
	return &""


## A missing controller can still pull its weight. Favour a neglected
## leak, save a nearby friend, return a volley or brawl between waves.
func wish(who: Fighter) -> Dictionary:
	if who.team != 0:
		return _pirate(who)
	var help_out := assist(who)
	if help_out:
		return help_out
	if who.grip.is_busy():
		return {}
	var leak := nearest_leak(who,true)
	var cannon := nearest_gun(who)
	if leak and (not cannon or hull < 41. or leak.distance(who)<3.6 or leaks>1):
		return {spot=leak.porch(), steer=_bail.bind(leak)}
	if cannon and cannon.distance(who) < cannon.aim.due*5.39+1.32:
		return {spot=cannon.porch(), steer=_shoot.bind(cannon)}
	if leak:
		return {spot=leak.porch(), steer=_bail.bind(leak)}
	return {}


func _bail(bot: Bot, intent: Intent, pump: BilgePump) -> Vector3:
	if not pump.broken:
		return Vector3.ZERO
	if pump.distance(bot.me)<1.87:
		intent.guard = true
		return Vector3.ZERO
	intent.run = true
	return bot._toward(pump.porch(1.22))


func _shoot(bot: Bot, intent: Intent, gun: DogGun) -> Vector3:
	if not gun.loaded() or not gun.aim:
		return Vector3.ZERO
	if gun.distance(bot.me) > 1.71:
		intent.run = true
		return bot._toward(gun.porch(1.19))
	var way := gun.global_position-bot.me.global_position
	way.y = .0
	if bot._faces(way.normalized(),.662) and bot._act_in <= 0.:
		bot._tap(&"punch",.096)
		bot._rest(.36)
	return way.normalized()*.39


func _pirate(who: Fighter) -> Dictionary:
	var rival: Fighter
	var best := INF
	for hero in team:
		if not active(hero):
			continue
		var interest := who.center().distance_to(hero.center())
		if hero.seat == guards.find(who)%team.size():
			interest -= 2.76
		if interest < best:
			best = interest
			rival = hero
	if not rival:
		return {spot=bay.ship.position}
	# The first leak is a chance to discover guard before the boarders
	# reach the crew. Aggressive players can go straight after a guard.
	var rank := guards.find(who)
	var wait := (2.22 if hard else 3.72)+.59*rank
	if elapsed < wait and rival.center().distance_to(who.center()) > 4.5:
		return {spot=who.global_position}
	if hard and _about_to_hit(who) and not who.grip.is_busy():
		return {spot=bay.ship.global_position,run=true}
	# One pirate challenges each player. The others try to take the
	# guns. A lone crew member can fight the captain, draw the mate
	# away from the breech, or take the long way across to a free gun.
	if rank >= team.size() and not who.grip.is_busy():
		var corridor := 1 if rank%2 else -1
		var threat := urgent()
		var bank := threat.side if threat else (-1 if (book.launched%2)==0 else 1)
		if guards.size()-team.size() == 2 and corridor < 0:
			bank *= -1
		var post := bay.ship.to_global(Vector3(corridor*4.76,.0,bank*2.72))
		var radius := 4.23 if hard else 3.57
		if (rival.center().distance_to(post)>radius
				or who.center().distance_to(post)>radius+1.8):
			return {spot=post, near=.87, run=hard}
	return {rival=rival}


func _closest_seat(slot: int, spot: Vector3) -> Fighter:
	if slot>=0 and slot < team.size():
		return team[slot]
	var who := front()
	for hero in team:
		if active(hero) and hero.center().distance_to(spot) < who.center().distance_to(spot):
			who = hero
	return who


func _ready_hand(who: Fighter) -> bool:
	return who.state==Fighter.State.ACTIVE and not who.grip.is_busy() and not can_rescue(who)


func _priority_gun(who: Fighter) -> DogGun:
	if _about_to_hit(who) or _on_duty.has(who):
		return null
	var next := urgent()
	if not next:
		return null
	var gun := nearest_gun(who,INF,next.side)
	return gun if gun else nearest_gun(who)


func tag_prompt(who: Fighter, hud: Hud, seat: int) -> StringName:
	var key := prompt(who)
	if not key or not _ready_hand(who):
		return key
	var point := Vector3.INF
	if key == &"guard":
		var danger := _about_to_hit(who)
		var pump := nearest_leak(who,false,2.49)
		if danger:
			point = bay.pumps[danger.pump].global_position+Vector3.UP*1.66
		elif pump:
			point = pump.global_position+Vector3.UP*1.49
	elif key == &"punch":
		var hero := team[seat] if seat>=0 and seat<team.size() else front()
		var gun := _priority_gun(hero)
		if gun and gun.distance(who)<2.65:
			point = gun.global_position+Vector3.UP*1.79
	if point.is_finite() and _closest_seat(seat,point) == who and TravelHud.Waypoint.new(hud).visible_at(point).is_finite():
		return &""
	return key


func beacons(hud: Hud, seat: int, marks: RefCounted) -> void:
	var who := team[seat] if seat>=0 and seat<team.size() else front()
	if not active(who):
		return
	var leak := nearest_leak(who,true)
	var shown := 0
	for step in 2:
		for pump in bay.pumps:
			if not pump.broken or (pump==leak) != (step==0):
				continue
			var point := pump.global_position+Vector3.UP*1.49
			var hand := _closest_seat(seat,point)
			var gap := hand.center().distance_to(point)
			# A warning at this valve takes the place of its repair
			# marker. Never give two orders for the same pair of paws.
			if pump.danger and pump.danger.incoming() and not pump.danger.reserved and pump.danger.due<1.12:
				continue
			if gap<3.62 and not _ready_hand(hand):
				# Leave this space for a revive or a wriggle prompt.
				continue
			if (pump==leak and gap<8.98 or gap<3.62) and _ready_hand(hand) and not _about_to_hit(hand):
				TravelHud.task(hud,marks,hand,point,"patch",&"guard","Hold",GOLD,pump.work)
			elif shown<3:
				TravelHud.mark(hud,marks,point,"patch",GOLD,"Patch" if shown==0 and _ready_hand(hand) else "",true,shown>1)
			shown += 1
	var urgent_now := urgent()
	if not urgent_now:
		return
	for incoming in bay.attacks:
		if incoming.due == INF or incoming.reserved:
			continue
		var pump := bay.pumps[incoming.pump]
		var point := pump.global_position+Vector3.UP*1.66
		var hero := _closest_seat(seat,point)
		var close := _in_circle(hero,pump)
		if close and incoming.due < 1.092 and _ready_hand(hero):
			var now := incoming.due < .255
			TravelHud.task(hud,marks,hero,point,"shield",&"guard","Now!" if now else "Block",SURF if now else GOLD)
		elif incoming.due < 2.08 or incoming==urgent_now:
			var name_tag := "Shark" if incoming.jaws else "Volley"
			var words := "%.1f" % incoming.due if incoming.due < 1.51 else name_tag
			TravelHud.mark(hud,marks,point,"fin" if incoming.jaws else "bomb",HOT,words,leak==null)
	var gun := _priority_gun(who)
	if gun:
		var point := gun.global_position+Vector3.UP*1.79
		var hand := _closest_seat(seat,point)
		if _ready_hand(hand) and (gun.distance(hand)<5.24 or not leak):
			TravelHud.task(hud,marks,hand,point,"gun",&"punch","Fire!",SURF)
		elif not leak:
			TravelHud.mark(hud,marks,point,"gun",SURF,"",false,true)


func show_tag(who: Fighter, seat: int) -> bool:
	# No floating names on the mainsail as the camera comes in from
	# the sea. Bring the tags in with the count.
	if game.phase == Match.Phase.INTRO:
		return false
	return super.show_tag(who,seat)
