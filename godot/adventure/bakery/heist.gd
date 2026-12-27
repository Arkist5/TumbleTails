class_name Heist
extends Expedition
## The bells open the birthday order. The way out is the way in, only
## this time with an armful of cake, fresh pastry and a very cross cook.

const RING_AGAIN := 8.0
const CORAL := Color("ff8273")
const CREAM := Color("fff3ca")
const BERRY := Color("f93863")

var map: Bakery
var cake := BirthdayCake.new()
var bells: Array[CounterBell] = []
var cookies: Array[MeshInstance3D] = []
var ovens: Array[ButterRush] = []
var struck := 0
var collected := 0
var passes := 0
var shots := 0

var lock := BellLock.new()
var window := 0.0
var _receipt := 0.0
var _timer := 0.0
var _handover := 0.0
var _traces := 0.0
var _spinning := 0.0
var _lamp: MeshInstance3D
var _stand: MeshInstance3D
var _van: MeshInstance3D


func prepare() -> void:
	map = game.arena
	map.add_child(lock)
	lock.build(map)
	map.add_child(cake)
	cake.build(map)
	cake.taken.connect(_taken)
	cake.caught.connect(_caught)
	cake.spilled.connect(func() -> void:
		if on_clock():
			notice("There goes the icing!", CORAL)
			sparks.spray(Bursts.Kind.PUFF, [CREAM, BERRY], 7, cake.position, Vector3.UP, 2.6, 1.81, 0.47, {size = 0.15, gravity = 5.6}))
	cake.returned.connect(func() -> void:
		if on_clock():
			notice("Back on the cake stand")
			Bus.mode_moment.emit(&"cake_returned", cake.position, .84)
			flourish(cake.position, CREAM))
	for at in map.bells:
		var bell := CounterBell.new()
		bell.position = at
		map.add_child(bell)
		bell.build()
		bell.rung.connect(_ring.bind(bell))
		bells.append(bell)
	for at in map.biscuits:
		cookies.append(map.art.prop(map, &"heart", at + Vector3.UP * 0.51, 0, 1, true))
	for side: float in [-1.0, 1.0]:
		var roll := ButterRush.new()
		roll.build(self, side)
		ovens.append(roll)
	_stand = Trinkets.ring(map, map.cake, 1.11, 0.052, Trinkets.paint(CORAL, 0.34, 0.42, 0.18))
	_lamp = Trinkets.ring(map, map.cake + Vector3.UP * 0.118, 1.04, 0.062, Trinkets.paint(Look.SUN, 0.23, 0.24, 0.69))
	_van = Trinkets.ring(map, map.van + Vector3.UP * 0.07, map.van_radius, 0.061, Trinkets.paint(Look.TEAL_TOP, 0.48, 0, 0.66))


func start() -> void:
	cake.reset()
	lock.reset()
	_receipt = 0.0
	window = 0.0
	struck = 0
	collected = 0
	passes = 0
	shots = 0
	_spinning = 0
	_handover = 0.0
	_traces = 0.0
	_timer = 4.4 if hard else 2.2
	for bell in bells:
		bell.reset()
	for cookie in cookies:
		cookie.show()
	_move_hearts(0)
	for roll in ovens:
		roll.reset()
	_stand.show()
	_lamp.hide()
	_van.hide()
	_score()


func _ring(who: Fighter, bell: CounterBell) -> void:
	if not on_clock():
		bell.reset()
		return
	struck += 1
	lock.chime(bells.find(bell), struck == 2)
	window = RING_AGAIN if hard and struck == 1 else 0.0
	var point := bell.position + Vector3.UP * 1.34
	flourish(point, Look.SUN)
	Bus.mode_moment.emit(&"service_bell", point, 0.8 + 0.1 * struck)
	if struck == 2:
		_stand.hide()
		_lamp.show()
		cake.open()
		notice("Order up!", CREAM)
		flourish(cake.position, CORAL, 1.35)
		highlight(who, "Order up!", &"service_bell", 2.32)
		_anger()
	else:
		notice("Eight seconds!" if hard else "One bell to go!")
	_score()


func _anger() -> void:
	for cook in guards:
		if active(cook):
			cook.motion.wits.angry = 3.25
			cook.skin.set_mood(&"angry", 2.3)


func _taken(who: Fighter, first: bool) -> void:
	if not first or not on_clock():
		return
	_lamp.hide()
	_van.show()
	flourish(cake.position, CREAM)
	Bus.mode_moment.emit(&"bake_theft", cake.position, 1.0)
	# The objective already names the van and can change mid-flight.
	# The cook stays angry even if the cake changes hands immediately.
	notice("Here comes the baker!", Look.TEAL_TOP)
	highlight(who, "Cake burglar", &"bake_theft", 2.25)
	_anger()
	_score()


func _caught(who: Fighter, sender: Fighter) -> void:
	if not on_clock():
		return
	passes += 1
	flourish(cake.position, Look.TEAL_TOP)
	notice("Perfect catch!", Look.TEAL_TOP)
	highlight(who, "Special delivery", &"bake_relay", 3.86, sender)


func _score() -> void:
	var holding := cake.carrier()
	if window > 0:
		set_goal("Ring the other bell!", "bell", "%.1f s" % window, window / RING_AGAIN, window < 3.0)
		help = "The bells reset after eight seconds. Cut straight across the middle!"
	elif not cake.ready_to_take:
		set_goal("Ring both bells", "bell", "%d / 2" % struck)
		help = "Hit the brass bells on the two raised walkways."
	elif holding or cake.receiver or _handover > 0.0:
		set_goal("Back to the van!", "van", "Together" if cake.helping() else "")
		help = "Reach the mint ring at the van. You can also throw it in."
		if team.size() > 1:
			help = "Grab together to run faster, or aim at a friend and throw. They hold grab to catch."
	else:
		set_goal("Grab the cake!" if not cake.stolen else "Recover the cake!", "cake", "", -1.0, cake.stolen)
		help = "Face the cake and hold grab. Watch for hot croissants!"
	star(0, collected == 3, "%d / 3" % collected)
	star(1, cake.stolen and not cake.dropped, "Dropped" if cake.dropped else ("Clean" if cake.stolen else ""), true)
	time_star()


func advance(dt: float) -> void:
	lock.tick(dt)
	if window > 0:
		window = maxf(0.0, window - dt)
		if window <= 0.0:
			struck = 0
			for bell in bells:
				bell.reset()
			lock.reset()
			notice("Bells reset!", CORAL)
			Bus.mode_moment.emit(&"bakery_reset", map.cake, 0.9)
	cake.advance(dt)
	# There is often just one physics step between two carriers. Avoid
	# alternating the objective (and compass) between drop and pickup.
	_handover = 0.24 if cake.carrier() else maxf(_handover - dt, 0.0)
	for bell in bells:
		bell.update_bell(dt, elapsed)
	_move_hearts(dt)
	if struck > 0 or hard:
		_timer -= dt
		if _timer <= 0:
			_fire()
	for roll in ovens:
		roll.advance(dt)
	if _lamp.visible:
		_lamp.position.y = map.cake.y + 0.17 + 0.125 * sin(elapsed * 5.5)
	if _van.visible:
		_van.scale = Vector3.ONE * (0.97 + 0.046 * sin(elapsed * 6.0))
	_score()
	if cake.delivered():
		var hero := cake.by
		var thrown := not cake.carrier()
		flourish(cake.position, CORAL, 1.72)
		if hero:
			hero.skin.set_mood(&"smug", 1.7)
		clear("Through the hatch!" if thrown else "Cake rescued!", hero)


func end_round() -> void:
	for roll in ovens:
		roll.reset()
	if success:
		cake.serve()
		_van.hide()
		_receipt = 0.68


func _physics_process(dt: float) -> void:
	if _receipt <= 0.0 or game.phase != Match.Phase.ROUND_OVER or (game.replay and game.replay.is_on()):
		return
	_receipt = maxf(0.0, _receipt - dt)
	cake.receipt(1.0 - _receipt / 0.68)
	if _receipt == 0.0:
		var hatch := map.van + Vector3(-1.56, 1.9, 0.0)
		flourish(hatch, Look.TEAL_TOP, 1.36)
		sparks.spray(Bursts.Kind.CONFETTI, [Look.SUN, BERRY, Look.TEAL, Color.WHITE], 24,
				hatch, Vector3(0.51, 0.86, 0.0), 5.0, 2.8, 1.25, {size = 0.117, spin = 7.4, gravity = 8.0})
		Bus.mode_moment.emit(&"cake_in", hatch, 0.94)


func _move_hearts(dt: float) -> void:
	_spinning += dt * 1.89
	_traces -= dt
	var glint := _traces <= 0.0 and dt > 0.0
	if glint:
		_traces = 0.32
	for i in cookies.size():
		var biscuit := cookies[i]
		if not biscuit.visible:
			continue
		biscuit.rotation.y = _spinning + i * 2.0
		biscuit.position.y = map.biscuits[i].y + 0.44 + 0.12 * sin(elapsed * 3.7 + i)
		if dt <= 0:
			continue
		var middle := biscuit.position + Vector3.UP * 0.38
		if glint:
			var side := Vector3(0.47 * cos(3.7 * _spinning + i), 0.27, 0.47 * sin(3.7 * _spinning + i))
			sparks.one(Bursts.Kind.STAR, CREAM, middle + side, Vector3.UP * 0.52, 0.47, {size = 0.075, spin = 5.0})
		for who in team:
			if not active(who) or who.center().distance_squared_to(middle) > 1.29:
				continue
			biscuit.hide()
			collected += 1
			for ally in team:
				ally.stamina = minf(100.0, ally.stamina + (32.0 if ally == who else 16.0))
			flourish(middle, BERRY)
			Bus.mode_moment.emit(&"heart_biscuit", middle, 0.55 + 0.14 * collected)
			notice("Heart biscuits   %d / 3" % collected, CORAL)
			if collected == 3:
				highlight(who, "One for the road", &"heart_biscuit", 2.49)
			break


func _fire() -> void:
	var index := shots % 2
	if shots == 0:
		index = int(front().center().x > 0)
	if ovens[index].phase != ButterRush.Phase.SHELF:
		index = 1 - index
	if ovens[index].phase != ButterRush.Phase.SHELF:
		_timer = 0.22
		return
	var dir := 1.0 if shots % 4 in [1, 2] else -1.0
	ovens[index].send(dir)
	shots += 1
	_timer = (2.81 if hard else 5.82) if not cake.stolen else (1.88 if hard else 4.5)


func time_up() -> void:
	var tip: String = stop.tip
	if not cake.ready_to_take:
		if hard:
			tip = "Only eight seconds between bells! Go one each." if team.size() > 1 else "Ring one bell, jump the counter and rush the other."
	elif falls >= 2:
		tip = "Use the wide centre bridge. Each fall costs %d seconds." % cost()
	elif cake.stolen:
		tip = "Face a hot croissant and tap guard just before it hits. Send it back!" if team.size() == 1 else "Carry together to go faster, or throw it to a friend holding grab."
	else:
		tip = "Look for the cake in front of the oven. Face it and hold grab."
	fail("Time’s up!", tip)


func wish(fighter: Fighter) -> Dictionary:
	if fighter.team != 0:
		var carrier := cake.carrier()
		if carrier and active(carrier) and (fighter == guards[0] or hard):
			return {rival = carrier}
		return {}
	var revive := assist(fighter)
	if revive:
		return revive
	var target := aims(fighter)
	if not target.is_finite():
		return {}
	if not cake.ready_to_take:
		if struck == 0 and team.size() == 2:
			target = map.bells[fighter.seat]
		return {spot = target, steer = _order.bind(target)}
	if cake.receiver == fighter:
		return {spot = cake.position, steer = _catch}
	if cake.carrier():
		return {}
	return {spot = target, steer = _take}


func _order(bot: Bot, intent: Intent, target: Vector3) -> Vector3:
	target.y = float(map.layout.high)
	var line := (target - bot.me.global_position) * Vector3(1.0, 0.0, 1.0)
	if line.length() > 1.65:
		intent.run = true
		return bot._toward(target)
	if bot._faces(line.normalized(), 0.58) and bot._act_in <= 0.0:
		bot._tap(&"punch", 0.11)
		bot._rest(0.48)
	return line.normalized() * 0.42


func _catch(bot: Bot, intent: Intent) -> Vector3:
	intent.grab = true
	return bot._toward(cake.landing) if cake.landing.is_finite() and cake.landing.distance_to(bot.me.center()) > 1.1 else Vector3.ZERO


func _take(bot: Bot, intent: Intent) -> Vector3:
	var spot := cake.global_position
	var close := bot.me.center().distance_to(spot)
	intent.run = close > 2.0
	intent.grab = close < 2.4
	if intent.grab:
		return (spot - bot.me.center()).normalized() * 0.54
	spot.y = maxf(0.0, map.ground(spot))
	return bot._toward(spot)


func haul(bot: Bot, intent: Intent) -> Vector3:
	if bot.me.grip.prop == cake and bot.me.team == 0:
		intent.grab = true
		intent.run = true
		return bot._toward(map.van)
	return Vector3.INF


func tag_lift(who: Fighter) -> float:
	if who.grip.prop == cake and not who.grip.helping:
		return clampf(cake.position.y - who.global_position.y - 0.846, 0.0, 1.926)
	return 0.0


func objective(who: Fighter) -> StringName:
	if cake.receiver == who and not who.is_held(Fighter.GRAB):
		return &"grab"
	for oven in ovens:
		if oven.approaching(who):
			return &"jump" if who.grip.is_busy() or who.forward().z * oven.direction > -0.5 else &"guard"
	if who.grip.prop == cake:
		return &"punch" if cake.aim(who) else &""
	if who.grip.is_busy():
		return &""
	if not cake.ready_to_take:
		if aims(who).distance_to(who.center()) < 2.7:
			return &"punch"
	elif cake.may_grab(who) and cake.position.distance_to(who.center()) < (3.1 if cake.carrier() else 2.39):
		return &"grab"
	return &""


func aims(who: Fighter) -> Vector3:
	if not cake.ready_to_take:
		var spot := Vector3.INF
		for bell in bells:
			var p := bell.position + Vector3.UP
			if bell.enabled and p.distance_squared_to(who.center()) < spot.distance_squared_to(who.center()):
				spot = p
		return spot
	if who.grip.prop == cake:
		return map.van
	return cake.position


func beacons(hud: Hud, seat: int, marks: RefCounted) -> void:
	if not cake.ready_to_take:
		for bell in bells:
			if bell.enabled:
				TravelHud.mark(hud, marks, bell.position + Vector3.UP * 1.6, "bell", Look.SUN, "Hit!")
		return
	var carrying := cake.carrier()
	var you: Fighter = team[seat] if seat >= 0 and seat < team.size() else null
	if carrying or cake.receiver or _handover > 0.0:
		TravelHud.mark(hud, marks, map.van + Vector3.UP * 1.52, "van", Look.TEAL_TOP, "Van")
		var helper := cake.receiver if cake.receiver else cake.aim(carrying) if carrying else null
		if helper and (not you or you == carrying):
			TravelHud.mark(hud, marks, helper.center() + Vector3.UP * 1.95, "hug", Look.SUN, "Pass")
	var loose: bool = not carrying and (_handover <= 0 or cake.receiver)
	if loose or (carrying and you and you.grip.prop != cake):
		var small := carrying and cake.position.distance_to(you.center()) < 3.6
		TravelHud.mark(hud, marks, cake.position + Vector3.UP * 0.91, "cake", CREAM,
				"Catch" if cake.receiver and cake.receiver == you else ("Help" if carrying else "Cake"), true, small)
