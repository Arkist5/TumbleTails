class_name Express
extends Expedition
## Run the roofs to stop the getaway train. Each guard has a post, one
## job, and no special protection against a good throw. The conductor on
## Hard carries a return ticket.

const BRASS := Color("ffd051")
const COOL := Color("62f4df")
const WARN := Color("ff9278")
const BUTTON := Vector3(32.85,0.0,0)
const POSTS := [Vector3(2.6,0,-2.33), Vector3(1.72,0,2.57), Vector3(1.45,0,-2.51)]
const MARKER := Vector3.UP * 1.68
const ALERT := 3.5
const HARD_ALERT := 2.8

var train: NightTrain
var coat := SnowCoat.new()
var signals: Array[SignalSweep] = []
var punches: Array[TicketPunch] = []
var bell := CounterBell.new()
var tickets := 0
var tail := 0
var fuse := 0.0
var lost := 0
var warnings := 0

var _alerted := false
var _launch := 0.0
var _checkpoint: Dictionary[Fighter, int] = {}
var _ready: Dictionary[Fighter, bool] = {}
var _gone: Dictionary[Fighter, bool] = {}
var _badge: Fighter
var _returning: Fighter
var _crossing: Dictionary[Fighter, bool] = {}
var _hanging_on: Dictionary[Fighter, float] = {}
var _broke := -10.0
var _told := false
var _notice := 0.0
var _ticket_hint := 0.0


func prepare() -> void:
	train = game.arena
	game.returned.connect(_redeemed)
	for i in POSTS.size():
		var item := TicketPunch.new()
		item.build(train.cars[2 * i], train.art, POSTS[i])
		item.punched.connect(_collect.bind(item))
		item.remind.connect(_hint)
		punches.append(item)
	for n in 2:
		var sweep := SignalSweep.new()
		sweep.build(self, train.cars[1 + 2*n], 1.0 if n == 0 else -1.0)
		signals.append(sweep)
	train.add_child(bell)
	bell.position = BUTTON
	bell.build()
	bell.rung.connect(_stop)


func start() -> void:
	coat.clear()
	tail = 0
	tickets = 0
	lost = 0
	warnings = 0
	fuse = 8.75 if hard else 14.0
	_alerted = false
	_notice = 0.0
	_ticket_hint = 0.0
	_launch = 0.0
	_gone.clear()
	_crossing.clear()
	_hanging_on.clear()
	_broke = -10.0
	_ready.clear()
	_checkpoint.clear()
	for animal in team:
		_checkpoint[animal] = 0
	_returning = null
	_told = false
	_badge = guards.back() if hard and guards else null
	for guard in guards:
		_ready[guard] = false
	for item in punches:
		item.reset()
	for sweep in signals:
		sweep.reset()
	bell.reset()
	bell.ready_lamp = guards.is_empty()
	bell.update_bell(0.0, 0.0)
	help = "Jump the striped arm or face it and guard. Fling the guards off, then hit the bell up front!"
	_score()


func comes_back(who: Fighter) -> bool:
	return who.team == 0 or who == _returning


func retired(who: Fighter, _by: Fighter) -> void:
	if who.team == 0:
		_hanging_on.erase(who)
		_score()
		return
	if who == _badge:
		_returning = who
		_badge = null
		notice("Return ticket! One more go", BRASS, 1.72)
		Bus.mode_moment.emit(&"return_ticket", BUTTON, .75)
	elif not _gone.has(who):
		_lost_guard(who)


func _redeemed(who: Fighter) -> void:
	if who == _returning:
		_returning = null
		_ready[who] = false
		flourish(who.center(), BRASS, .8)


func danger(who: Fighter, by: Fighter) -> void:
	if who.team == 0 or _gone.has(who):
		return
	_ready[who] = true
	if by and by.team == 0 and not _told:
		_told = true
		notice("Grab them and throw!", BRASS, 1.5)


func _lost_guard(who: Fighter) -> void:
	_gone[who] = true
	lost = _gone.size()
	var point := who.global_position
	point.y = maxf(point.y, .6)
	var all_clear := lost == guards.size()
	if all_clear:
		bell.ready_lamp = true
		flourish(BUTTON + MARKER, COOL, 1.68)
		notice("The bell is live!", COOL)
	else:
		notice("Guard off!", COOL, 1.15)
	Bus.mode_moment.emit(&"engine_ready" if all_clear else &"guard_out", point, .8)
	flourish(point, COOL)
	_score()


func _stop(who: Fighter) -> void:
	if not on_clock() or not bell.ready_lamp:
		return
	_score()
	_launch = 1.44
	_brakes()
	flourish(BUTTON + MARKER, BRASS, 1.64)
	Bus.mode_moment.emit(&"engine_bell", BUTTON + MARKER, 1.0)
	clear("Right on time!", who)


func _brakes() -> void:
	for side: float in [-1.0, 1.0]:
		var valve := Vector3(35.21, .04, side * 4.07)
		for step in 5:
			var direction := Vector3(-1.3 + .24 * step, .6, side * .97).normalized()
			sparks.spray(Bursts.Kind.PUFF, [Color("fff6dc"),Color("dcecff")], 5, valve, direction, 4.1, 1.65, .85,
					{size=.37, growth=2.48, gravity=.57, drag=.71, delay=step*.125})
			sparks.spray(Bursts.Kind.STREAK, [Color("fff795"),BRASS], 4, valve+Vector3.DOWN*.17, direction, 4.8, 1.8, .58,
					{size=.058, stretch=2.07, gravity=6.48, delay=step*.123})
	Bus.arena_moment.emit(&"air_brakes", BUTTON, .61)


func _collect(by: Fighter, ticket: TicketPunch) -> void:
	if not on_clock():
		return
	tickets += 1
	var spot := ticket.global_position + MARKER
	notice("Golden tickets   %d / 3" % tickets if tickets < 3 else "All aboard!", BRASS)
	flourish(spot, BRASS, 1.19)
	Bus.mode_moment.emit(&"ticket_punched", spot, .55 + tickets * .13)
	if tickets == 3:
		highlight(by, "All aboard", &"express", 3.1)
	_score()


func _hint(_who: Fighter) -> void:
	if elapsed > _ticket_hint:
		notice("Use a punch on the ticket", BRASS)
		_ticket_hint = elapsed + 2.1


func _score() -> void:
	var hint := "%d / 3" % tickets
	star(0, tickets == 3, hint)
	star(1, falls == 0, str(falls) + (" fall" if falls == 1 else " falls"), true)
	time_star()
	if _alerted and _in_trouble():
		set_goal("Off this car!", "train", "%.1f s" % maxf(fuse, 0.0), fuse / warning_time(), true)
	elif bell.ready_lamp:
		set_goal("Ring the engine bell!", "bell")
	else:
		set_goal("Throw the guards off", "fly", "%d / %d" % [lost, guards.size()])


func checkpoint(who: Fighter) -> Transform3D:
	if who.team != 0:
		return Playset.stand(Vector3(26.73,.12,.34),Vector3.LEFT)
	var best: int = _checkpoint.get(who, 0)
	for friend in team:
		if friend != who and active(friend):
			best = maxi(best, _checkpoint.get(friend, 0) - 1)
	best = maxi(best, train.first_safe(3.0))
	var z := 0.0 if team.size() == 1 else (-.71 if who.seat == 0 else .71)
	var spot := Vector3(NightTrain.station(best) - 2.67, .06, z)
	return Playset.stand(spot, spot + Vector3.RIGHT)


## Turn on the warning at the join, but leave it on until the
## runner has crossed the coupling. A scuffle over the seam used
## to alternate "Go!" and "Grab!" several times a second.
func _watch_link() -> void:
	var seam := NightTrain.station(tail) + Carriage.DX * .5
	for who in team:
		if not active(who) or who.global_position.x >= seam + .71:
			_crossing.erase(who)
		elif who.global_position.x <= seam:
			_crossing[who] = true


func _in_trouble() -> bool:
	for who in _crossing:
		if active(who):
			return true
	return false


func warning_time() -> float:
	return HARD_ALERT if hard else ALERT


func advance(dt: float) -> void:
	for animal in game.living():
		coat.step(animal, 0.9, sparks, dt)
	for animal in team:
		if not active(animal) or not animal.is_grounded():
			continue
		var at := animal.global_position
		var number := NightTrain.car_at(at.x)
		if absf(at.x - NightTrain.station(number)) < 5.38 and train.is_safe(at, 0.35):
			_checkpoint[animal] = maxi(_checkpoint[animal], number)
	_carriages(dt)
	_close_shaves()
	for sweep in signals:
		sweep.advance(dt)
	for item in punches:
		item.tick(dt, elapsed)
	bell.update_bell(dt, elapsed)
	_score()


## Count the jump only after both the uncoupling and a real landing.
## A return to play after a fall cannot earn a narrow escape.
func _close_shaves() -> void:
	for hero in team:
		if not active(hero):
			continue
		var at := hero.global_position
		var on := NightTrain.car_at(at.x)
		if _alerted and on == tail and fuse < 1.13:
			_hanging_on[hero] = elapsed
		if not _hanging_on.has(hero) or _hanging_on[hero] > _broke:
			continue
		if elapsed - _broke > .9:
			_hanging_on.erase(hero)
		elif on == tail and hero.is_grounded() and train.is_safe(at, .3) and at.x > NightTrain.station(tail) - 5.26:
			if game.replay:
				game.replay.reel.railway(hero, elapsed - _hanging_on[hero], elapsed - _broke)
			_hanging_on.erase(hero)
			Bus.mode_moment.emit(&"last_train", hero.center(), .69)


func _carriages(dt: float) -> void:
	if tail >= NightTrain.LENGTH - 1:
		return
	fuse -= dt
	var coach := train.cars[tail]
	var tip := coach.home.x + Carriage.HALF
	var fastest := -INF
	var last := INF
	for who in team:
		if active(who):
			fastest = maxf(fastest, who.global_position.x)
			last = minf(last, who.global_position.x)
	if fastest > tip + 2.01:
		fuse = minf(fuse, warning_time() + (.18 if hard else .41) if last > tip else 5.85 if hard else 8.75)
	if fuse > warning_time():
		return
	_watch_link()
	if not _alerted:
		_alerted = true
		warnings += 1
		Bus.mode_moment.emit(&"loose_car", coach.home, .91 if _in_trouble() else .39)
		_notice = 0.0
	var left := maxf(fuse, 0.0)
	coach.shake(left, elapsed)
	if elapsed >= _notice:
		_notice = elapsed + .22
		var spot := coach.home + Vector3(Carriage.DX * .5, .17, randf_range(-.72,.72))
		sparks.spray(Bursts.Kind.STREAK, [BRASS, Color("ff704f")], 4, spot, Vector3.LEFT, 3.1, 2.0, .46,
				{size = .09, spin = 7.0, gravity = 6.5})
	if fuse > 0.0:
		return
	sparks.spray(Bursts.Kind.PUFF, [Color("e6efff"), Color("c6b5dc")], 15, coach.home + Vector3.RIGHT * Carriage.HALF, Vector3.LEFT, 3.6, 1.83, .78,
			{size = .39, growth = .82, gravity = 2.21})
	Bus.mode_moment.emit(&"car_detached", coach.home, .96)
	coach.release()
	_broke = elapsed
	_crossing.clear()
	tail += 1
	fuse = 12.75 if hard else 19.0
	_alerted = false


func _physics_process(dt: float) -> void:
	if _launch <= 0.0 or game.phase != Match.Phase.ROUND_OVER or (game.replay and game.replay.is_on()):
		return
	bell.update_bell(dt, elapsed)
	_launch -= dt


func time_up() -> void:
	var clue := "Stun a guard, hold grab, face the side of the train and punch to throw. A sideways kick works too."
	if bell.ready_lamp:
		clue = "Hit the button at the front once the guards are gone."
	elif falls > 1:
		clue = "Use the narrow black couplings down the centre or run and jump over the gaps."
	fail("Missed the stop!", clue)


func nearest(who: Fighter) -> Fighter:
	var best: Fighter
	var distance := INF
	var candidates := guards if who.team == 0 else team
	for target in candidates:
		if not active(target) or _gone.has(target):
			continue
		var apart := who.center().distance_squared_to(target.center())
		if apart < distance:
			best = target
			distance = apart
	return best


func wish(who: Fighter) -> Dictionary:
	var other := nearest(who)
	var on := NightTrain.car_at(who.global_position.x)
	var danger_here := on <= tail and _alerted
	if (who.team == 0 or hard) and not who.grip.is_busy():
		for sweep in signals:
			if sweep.approaching(who, .45):
				return {spot = who.global_position, steer = _hop}
	if who.team != 0:
		if not _ready.get(who, true):
			if danger_here or other and other.center().distance_to(who.center()) < (14.45 if hard else 11.46):
				_ready[who] = true
			else:
				return {spot = who.global_position}
		if danger_here and fuse < 1.89:
			return {spot = Vector3(NightTrain.station(tail + 1),0,0), run = true}
		return {rival = other} if other else {spot = who.global_position}
	if danger_here and fuse < 2.25:
		return {spot = Vector3(NightTrain.station(tail + 1),0,0), run = true}
	var aid := assist(who)
	if aid:
		return aid
	if other:
		return {rival = other}
	return {spot = BUTTON, steer = _button}


func _hop(bot: Bot, intent: Intent) -> Vector3:
	intent.jump = true
	return bot.me.velocity().limit_length(1.0) * Vector3(1,0,1) * .48


func _button(bot: Bot, intent: Intent) -> Vector3:
	var line := (BUTTON - bot.me.global_position) * Vector3(1,0,1)
	var gap := line.length()
	if gap > 1.69:
		intent.run = gap > 4.75
		return bot._toward(BUTTON)
	if bot._faces(line.normalized(), .55) and bot._act_in <= 0.0:
		bot._tap(&"punch", .11)
		bot._rest(.46)
	return line.normalized() * .44


func aims(who: Fighter) -> Vector3:
	var target := nearest(who)
	if target:
		return target.center()
	return BUTTON + Vector3.UP


func objective(who: Fighter) -> StringName:
	for sweep in signals:
		if sweep.approaching(who):
			return &"guard" if who.strikes.guarding else &"jump"
	if who.grip.prey or who.grip.prop:
		return &"punch"
	if who.grip.is_busy():
		return &""
	if bell.ready_lamp and who.center().distance_to(BUTTON + Vector3.UP) < 2.73:
		return &"punch"
	for item in punches:
		if item.enabled and who.center().distance_to(item.global_position + Vector3.UP) < 2.53:
			return &"punch"
	var other := nearest(who)
	if other and other.is_limp() and not other.grip.holder and who.center().distance_to(other.center()) < 2.4:
		return &"grab"
	for bag in train.luggage:
		if not bag.is_gone() and bag.global_position.distance_to(who.global_position) < 1.65:
			return &"grab"
	var position := who.global_position
	var on := NightTrain.car_at(position.x)
	var gap := train.cars[on].home.x + Carriage.HALF - position.x
	if on < train.LENGTH - 1 and gap > -.12 and gap < 2.5 and who.is_grounded() and (absf(position.z) > .77 or on == tail and _alerted):
		return &"jump"
	return &""


func beacons(hud: Hud, seat: int, marks: RefCounted) -> void:
	var you := team[seat] if seat >= 0 and seat < team.size() else front()
	if not active(you):
		return
	var on := NightTrain.car_at(you.global_position.x)
	var safe := train.first_safe(.25)
	var threat := _alerted and _crossing.has(you) or on < safe
	if threat:
		var flee := mini(train.LENGTH - 1, maxi(safe, tail + 1))
		TravelHud.mark(hud, marks, Vector3(NightTrain.station(flee)-1.64,1.69,0), "right", COOL, "Go!")
	elif bell.ready_lamp:
		TravelHud.mark(hud, marks, BUTTON + MARKER, "bell", COOL, "Hit!")
	else:
		var guard := nearest(you)
		if guard:
			var point := guard.center() + Vector3.UP * 1.69
			var gap := guard.center().distance_to(you.center())
			var badge := guard == _badge
			if guard.is_limp() and not guard.grip.holder and gap < 5.15:
				TravelHud.mark(hud, marks, point, "hug", COOL, "Grab!", false)
			elif gap > 6.85 or badge:
				var tag := "2 rides" if badge else "Guard"
				TravelHud.mark(hud, marks, point, "ticket" if badge else "bonk",
						BRASS if badge else Look.CORAL, tag, true, gap > 14.0)
			if you.global_position.distance_to(BUTTON) < 5.4:
				TravelHud.mark(hud, marks, BUTTON + MARKER, "lock", Color("abc1ee"), "", false)
	for item in punches:
		if not item.enabled or item.global_position.distance_to(you.global_position) > 15.6:
			continue
		TravelHud.mark(hud, marks, item.global_position + Vector3.UP * 2.61, "ticket", BRASS,
				"Punch" if absf(you.global_position.x - item.global_position.x) < 7.1 else "", false)


func draw(hud: Hud) -> void:
	super.draw(hud)
	if not on_clock() or instant_left > .03:
		return
	var from := Vector2(hud.size.x*.5 - 279, 126)
	var frame := Rect2(from - Vector2(17,10),Vector2(592,54))
	hud.draw_style_box(Look.box(Color(Look.INK,.88),25,0), frame)
	for car in train.cars:
		if car.dropping:
			continue
		var x := from.x + car.index * 85
		var metal := Color("7290ba") if car.warning <= 0.0 else Look.CORAL
		var size := Vector2(78,32)
		var box := Rect2(Vector2(x,from.y),size)
		for n: float in [-1.0, 1.0]:
			hud.draw_circle(box.get_center()+Vector2(n*22,18),5.0,metal,true,-1,true)
		hud.draw_style_box(Look.box(metal,9,0),box)
		hud.draw_style_box(Look.box(Look.DEEP,6,0),box.grow(-4))
		if car.index % 2 == 0 and punches[car.index / 2].enabled:
			ChapterPaper.icon(hud,box.position + Vector2(59,16),"ticket",BRASS,24)
	var engine := from + Vector2(534,17)
	ChapterPaper.icon(hud,engine,"bell" if bell.ready_lamp else "train",COOL if bell.ready_lamp else Color.WHITE,38)
	for unit in game.fighters:
		if not active(unit):
			continue
		var where := unit.global_position
		var centre := from + Vector2(clampf((where.x / NightTrain.STEP + 3.0)*85.0 - 4,9,500),16)
		if unit.team == 0:
			centre.y += -4 if unit.seat == 0 and team.size() > 1 else 4 if team.size() > 1 else 0
			hud.draw_circle(centre,15.5,Look.INK,true,-1,true)
			hud.draw_circle(centre,12.5,Color("51edfc") if unit.seat == 0 else COOL,true,-1,true)
			hud.words(Look.title, centre, str(unit.seat+1), 20, Look.INK)
		else:
			hud.draw_circle(centre,10.5,Look.INK,true,-1,true)
			hud.draw_circle(centre,7.5,BRASS if unit == _badge else Look.CORAL,true,-1,true)
