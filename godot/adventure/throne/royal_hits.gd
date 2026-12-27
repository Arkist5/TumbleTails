class_name RoyalHits
## Resolve attack contacts at the 120 Hz physics step. The king and the
## ground stamps use the same RoyalMove. Warnings never chase a dodge.

signal parried(who: Fighter, point: Vector3, spent: int)

const K := RoyalMove.Kind
const LILAC := Color("eba2ff")
const GOLD := Color("ffda7a")
const MINT := Color("59ffdc")
const IVORY := Color("fff9df")

var trip: Expedition
var plan: Reign
var stage: RoyalCourt
var sparks: Bursts
var wave_hits := 0
var skipped := 0
var perfect := 0
var blocked := 0
var slapped := 0
var flattened := 0
var hit_stars := 0
var swept := 0
var shots := 0
var _passed: Array[int] = [0,0]
var _marked: Array[Fighter] = []
var _leapt: Array[Fighter] = []
var _leap := -1
var _scrape := 0.


func start(chapter: Expedition, reign: Reign) -> void:
	trip = chapter
	plan = reign
	stage = plan.stage
	sparks = trip.sparks
	wave_hits = 0
	skipped = 0
	perfect = 0
	blocked = 0
	slapped = 0
	flattened = 0
	hit_stars = 0
	swept = 0
	shots = 0
	begin()


func begin() -> void:
	_passed.fill(0)
	_marked.clear()
	_leapt.clear()
	_leap = -1
	_scrape = .0


func play(before: float) -> void:
	var move := plan.cue
	var after := plan.clock
	var lands := before < move.due and after >= move.due
	match move.kind:
		K.SLAM:
			if lands:
				_slam(move)
		K.SWEEP:
			_sweep(move,before,after)
		K.ROAR:
			_roar(move,before,after)
		K.SHOWER:
			_shower(move,before,after)
		K.BOW:
			if lands:
				_bow(move)
			if after>=move.due:
				_cushion(move,after-before)
		K.TEAR:
			if lands:
				for s in [-1.,1.]:
					_dust(stage.king.palm(s).slide(Vector3.UP),1.22)
				Bus.mode_moment.emit(&"royal_tear",Vector3.UP,.984)


func _ready(who: Fighter) -> bool:
	return (trip.active(who) and who.state==Fighter.State.ACTIVE and who.safe<=.0 and
			who.driver.global_position.y>-.472 and who.driver.global_position.y<3.54)


func _outwards(who: Fighter) -> Vector3:
	return who.driver.global_position.slide(Vector3.UP).normalized()


## Returns 2 for a perfectly timed parry and 1 for a normal block.
func _guard(who: Fighter, power: float) -> int:
	if not who.is_guarding():
		return 0
	var timed := who.strikes.perfect
	if not who.strikes.defend(null,_outwards(who),power,who.center(),true):
		return 0
	if timed:
		perfect += 1
		trip.flourish(who.center(),MINT,.61)
		Bus.mode_moment.emit(&"royal_block",who.center(),.77)
		return 2
	blocked += 1
	return 1


func _hurt(who: Fighter, power: float, way: Vector3, up: float) -> bool:
	if who.roll>.095:
		return false
	var shove := (way+Vector3.UP*up).normalized()
	return who.take_hit(null,&"prop",power,who.center(),shove,true)


func _dust(point: Vector3, radius: float) -> void:
	for i in 15:
		var way := RosetteDeck.polar(TAU*i/15.,1.)
		var mark := point + Vector3.UP*.137 + way*radius
		sparks.one(Bursts.Kind.PUFF,IVORY,mark,way*3.41+Vector3.UP*.97,.43,
				{size=.194,growth=1.08,gravity=1.2,spin=2.4})
		if i%2==0:
			sparks.one(Bursts.Kind.STREAK,GOLD,mark,way*4.87+Vector3.UP*1.96,.276,
					{size=.057,gravity=4.,drag=1.5})
	sparks.one(Bursts.Kind.RING,GOLD,point+Vector3.UP*.19,Vector3.ZERO,.326,{size=radius*.84,growth=2.7})


func _slam(move: RoyalMove) -> void:
	_dust(move.goal,1.18)
	Bus.mode_moment.emit(&"king_slam",move.goal,.93)
	for who in trip.team:
		if not _ready(who):
			continue
		var here := who.driver.global_position.slide(Vector3.UP)
		var side := here-move.goal
		if side.length_squared()>move.PAW*move.PAW:
			continue
		var power := (10.71 if trip.hard else 9.89)-1.93*smoothstep(.94,1.644,side.length())
		var stop := _guard(who,power)
		if stop>0:
			if stop==2:
				trip.highlight(who,"Your Majesty!",&"king_parry",3.14)
			continue
		var way := side.normalized()*.67 + here.normalized()
		if _hurt(who,power,way.normalized(),.28):
			slapped += 1


func _sweep(move: RoyalMove, before: float, t: float) -> void:
	if t<move.due or before>move.due+move.hold:
		return
	if before<move.due:
		Bus.mode_moment.emit(&"king_sweep",move.sweep_at(move.due),.884)
	var one := move.sweep_at(before)
	var two := move.sweep_at(t)
	_scrape -= t-before
	if _scrape<.0 and stage.court.present(two):
		_scrape += .052
		var dir := (two-one).normalized()
		sparks.spray(Bursts.Kind.STREAK,[GOLD,IVORY],3,two+Vector3.UP*.14,-dir,7.18,1.52,
				.259,{size=.081,gravity=3.15,drag=2.5})
	for who in trip.team:
		if not _ready(who) or who in _marked:
			continue
		var foot := who.driver.global_position
		var ground := foot.slide(Vector3.UP)
		var near := Geometry3D.get_closest_point_to_segment(ground,one,two)
		if ground.distance_squared_to(near)>move.MITT*move.MITT:
			continue
		_marked.append(who)
		if foot.y>.723 or who.roll>.08:
			_soar(who,0)
			continue
		var power := 9.58 if trip.hard else 8.24
		if _guard(who,power)>0:
			continue
		var tangent := ground.normalized().cross(Vector3.UP)*move.side
		if _hurt(who,power,(tangent+.404*ground.normalized()).normalized(),.234):
			swept += 1


func _bow(move: RoyalMove) -> void:
	_dust(move.goal,1.01)
	for s in [-1.,1.]:
		_dust(stage.king.palm(s).slide(Vector3.UP),.91)
	Bus.mode_moment.emit(&"royal_bow",move.goal,1.)
	for who in trip.team:
		if not _ready(who) or move.bow_gap(who.driver.global_position)>.0:
			continue
		var power := 10.46 if trip.hard else 9.65
		if _guard(who,power)>0:
			continue
		if _hurt(who,power,_outwards(who),.216):
			flattened += 1


## No moving floor under the gem. A fast kick or a perfectly
## guarded slam can leave a player right under the forehead. Make
## room gently, sliding a glancing blow past the cheek. Using the
## same lateral correction as two plushies bumping keeps jumps free.
func _cushion(move: RoyalMove, dt: float) -> void:
	var forward := move.goal.normalized()
	var across := Vector3.UP.cross(forward)
	for who in trip.team:
		if not trip.active(who) or who.state!=Fighter.State.ACTIVE:
			continue
		var feet := who.driver.global_position
		if feet.y<-.253 or feet.y>3.58:
			continue
		var here := feet.slide(Vector3.UP)
		var head := here-forward*2.735
		var gem := here-move.goal
		var deep := 2.13-head.length()
		var stone := 1.025-gem.length()
		if maxf(deep,stone)<=.0:
			continue
		var axis := head.normalized() if deep>stone else gem.normalized()
		if axis.dot(forward)<.04:
			var side := here.dot(across)
			var lean := signf(side) if absf(side)>.012 else (-1. if who.seat==0 else 1.)
			# Don't pin a player against the centre spool, or in
			# the crease between the crown and the forehead.
			axis = (across*lean+forward*.18).normalized()
		who.driver.nudge += axis*minf(dt*8.34,maxf(deep,stone)*.72)
		who.driver.flow -= axis*minf(.0,axis.dot(who.driver.flow))


func _soar(who: Fighter, n: int) -> void:
	skipped += 1
	Bus.mode_moment.emit(&"royal_skip",who.center(),.64)
	sparks.spray(Bursts.Kind.STAR,[IVORY,GOLD],6,who.driver.global_position,Vector3.UP,2.,1.32,
			.354,{size=.073,gravity=4.,spin=4.3})
	if n!=_leap:
		_leap = n
		_leapt.clear()
	if _leapt.is_empty():
		_leapt.append(who)
	elif who!=_leapt[0]:
		var title := "Top of the pops" if plan.cue.kind==K.ROAR else "Clean sweep"
		trip.notice(title,GOLD,1.08)
		trip.highlight(who,title,&"royal_leap",3.28,_leapt[0])


func _roar(move: RoyalMove, before: float, t: float) -> void:
	for n in move.count:
		var then := move.ring_at(before,n)
		var reach := move.ring_at(t,n)
		if reach<move.WAVE_FROM or then>move.WAVE_TO:
			continue
		if then<move.WAVE_FROM:
			Bus.mode_moment.emit(&"royal_roar",stage.king.head.global_position,.92)
			var at := (stage.king.bones[&"jaw"] as MeshInstance3D).global_position
			sparks.one(Bursts.Kind.RING,LILAC,at,stage.king.basis.z*1.8,.341,{size=.54,growth=3.6})
		for who in trip.team:
			if _passed[who.seat] & (1<<n) or not _ready(who):
				continue
			var foot := who.driver.global_position
			var r := foot.slide(Vector3.UP).length()
			if r<then-move.WAVE_DEPTH or r>reach+move.WAVE_DEPTH:
				continue
			_passed[who.seat] |= 1<<n
			if foot.y>=move.STEP or who.roll>.06:
				_soar(who,n)
				continue
			var power := (5.92 if trip.hard else 5.19)+.17*n
			var guard := _guard(who,power)
			if guard==2:
				continue
			if guard==1 or _hurt(who,power,_outwards(who),.232):
				wave_hits += 1
				if wave_hits==1:
					trip.notice("Jump the rings or parry!",LILAC,1.31)


func wave_eta(who: Fighter) -> float:
	var move := plan.cue
	if move.kind!=K.ROAR:
		return INF
	var r := who.driver.global_position.slide(Vector3.UP).length()
	for n in move.count:
		if _passed[who.seat] & (1<<n):
			continue
		if move.ring_at(plan.clock,n)>r+move.WAVE_DEPTH:
			continue
		return move.due+n*move.gap+(r-move.WAVE_DEPTH-move.WAVE_FROM)/move.speed-plan.clock
	return INF


func _shower(move: RoyalMove, before: float, t: float) -> void:
	for n in move.count:
		var begin := move.due+move.gap*n
		if t<begin:
			break
		var star := stage.wishes[n]
		if before<begin:
			var live: Array[Vector3] = []
			for hero in trip.team:
				if trip.active(hero) and hero.center().y>-.41:
					live.append(hero.global_position)
			var goal := plan.point_for(n,live)
			star.cast(n,stage.king.heart(),goal,move.fall,move.side if n%2==0 else -move.side)
			shots += 1
			Bus.mode_moment.emit(&"royal_wish",goal,.777)
		if not star.live:
			continue
		star.pose(t-begin,stage.court.holes,stage.king.heart())
		if before-begin<star.touch and t-begin>=star.touch:
			if star.returned:
				var spent := plan.returned()
				var point := stage.king.heart()
				trip.flourish(point,MINT,1.63)
				Bus.mode_moment.emit(&"wish_returned",point,.957)
				parried.emit(star.sender,point,spent)
			else:
				_land(star)
		if t-begin>star.touch+.194:
			star.rest_star()


func _inside(who: Fighter, at: Vector3) -> bool:
	return _ready(who) and who.driver.global_position.slide(Vector3.UP).distance_squared_to(at)<=RoyalMove.STAR**2


func _land(star: RoyalWish) -> void:
	var at := star.target
	var power := 8.35 if trip.hard else 7.23
	# A well-timed block from either seat protects BOTH players inside
	# the seal. Resolve those first, before spending the other's guard.
	for who in trip.team:
		if not _inside(who,at) or not who.strikes.perfect or _guard(who,power)!=2:
			continue
		star.reflect(who,who.center()+Vector3.UP*.37,stage.king.heart())
		Bus.mode_moment.emit(&"wish_caught",who.center(),.841)
		trip.highlight(who,"Wish granted!",&"wish_caught",3.71)
		return
	for who in trip.team:
		if not _inside(who,at) or _guard(who,power)>0:
			continue
		if _hurt(who,power,_outwards(who),.32):
			hit_stars += 1
	trip.flourish(at+Vector3.UP*.64,LILAC,.934)
	Bus.mode_moment.emit(&"wish_fall",at,.773)


func incoming(who: Fighter, radius := RoyalMove.STAR) -> RoyalWish:
	var closest: RoyalWish
	var time := INF
	var foot := who.driver.global_position.slide(Vector3.UP)
	for star in stage.wishes:
		if not star.live or star.returned or star.age>=star.touch:
			continue
		if foot.distance_squared_to(star.target)>radius*radius:
			continue
		if star.arriving(star.age)<time:
			time = star.arriving(star.age)
			closest = star
	return closest
