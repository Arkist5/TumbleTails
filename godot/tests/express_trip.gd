extends SceneTree
## Presses and coupling seams, return tickets, jumps and an earned stop.
## The route pilot in tests/drivers/express.gd separately plays end to end.

var kit: RefCounted
var trip: Node
var train: Node3D
var p1: Node3D
var p2: Node3D
var boss: Node3D
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "express_trip")
	await kit.open_game()
	Settings.lineup.camera = 0
	for i in 2:
		kit.main.passport.stamp(i,false,1,0,72000)
	seed(131)
	if not await kit.fight([2, 3], [0, 4, 8, 9], {mode = &"adventure", arena = 1, level = 2, teams = true, toys = false, wins = 1}):
		kit.check(false, "midnight train arrives")
		await kit.finish()
		return
	game = kit.main.game
	trip = game.mode
	train = game.arena
	p1 = trip.team[0]
	p2 = trip.team[1]
	boss = trip.guards[-1]
	game.bots.clear()
	_edges()
	await _tickets()
	await _collapse()
	await _escort()
	await _bell()
	await kit.finish()


func _edges() -> void:
	kit.check(train.cars.size() == 6 and train.engine.position.x > 40, "six playable roofs and a locomotive")
	for i in train.cars.size() - 1:
		var at: Vector3 = train.cars[i].home + Vector3.RIGHT * (train.STEP*.5)
		kit.check(train.is_safe(at) and not train.is_safe(at+Vector3.BACK*1.75), "walk the link or jump the gap %d" % i)
		var path: Vector3 = train.path_step(train.cars[i].home + Vector3.BACK*2.8, train.cars[i+1].home)
		kit.check(path.x < at.x and absf(path.z)<.02, "steer onto link %d" % i)
	kit.check(trip.bell.enabled and not trip.bell.ready_lamp, "the engine is locked at the start")
	_hit(trip.bell,p1)
	kit.check(not trip.settled, "a shortcut cannot win")


func _hit(item: Node3D, animal: Node3D, attack := &"punch") -> void:
	item.struck(animal,attack,5.6,item.global_position+Vector3.UP,Vector3.RIGHT)


func _tickets() -> void:
	var coupon: Node3D = trip.punches[0]
	_hit(coupon,boss)
	_hit(coupon,p1,&"kick")
	kit.check(trip.tickets == 0 and coupon.enabled, "a guard or a boot cannot collect a ticket")
	p1.spawn(coupon.global_position + Vector3(-1.45, .025, 0), PI*.5)
	await kit.frames(12)
	kit.check(trip.prompt(p1)==&"punch", "ticket punch glyph")
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(24)
	kit.check(coupon.counted and not coupon.enabled and trip.tickets == 1, "a real paw stamps ticket one")
	_hit(coupon,p1)
	_hit(coupon,p2)
	kit.check(trip.tickets == 1, "no double count")
	for i in [1,2]:
		_hit(trip.punches[i],p2)
	kit.check(trip.medal_bits == 7 and trip.pending_bits == 6, "both can work toward the same collectible star")


func _collapse() -> void:
	var rear: Node3D = train.cars[0]
	p1.spawn(rear.position+Vector3(1.3,.05,0),PI*.5)
	p2.spawn(train.cars[1].position+Vector3(1.6,.05,0),PI*.5)
	trip.fuse = .81
	await kit.frames(5)
	kit.check(rear.warning > 0.0 and trip.alert and not train.is_safe(p1.global_position,1.2), "a warning before the roof gives way")
	kit.check(trip.checkpoint(p1).origin.x > rear.position.x + 6., "never return on a failing coach")
	var save := p1.position
	var seam: float = (rear.position.x + train.cars[1].position.x)*.5
	for dx: float in [.05,-.11,.18,-.04,.49]:
		p1.position.x = seam+dx
		trip._watch_link()
		trip._score()
		kit.check(trip.alert, "one steady warning on the wobbling coupling at %+.2f"%dx)
	p1.position.x = seam+.8
	trip._watch_link()
	trip._score()
	kit.check(not trip.alert, "warning clears over the next roof")
	p1.position = save
	await kit.until(func() -> bool: return game.fallen.has(p1), 3.5)
	kit.check(trip.tail == 1 and rear.dropping and game.waiting.has(p1), "a passenger on the loose roof tumbles and returns")
	kit.check(trip.penalties == 5. and trip.falls == 1 and trip.medal_bits == 5, "one Hard penalty and no clean-run star")
	await kit.until(func() -> bool: return trip.active(p1), 2.4)
	await kit.frames(21)
	kit.check(trip.active(p1) and p1.global_position.x > rear.home.x + 6 and train.is_safe(p1.global_position), "safe landing on a remaining roof")
	kit.check(not rear.visible and rear.collision_layer == 0 and trip.punches[0].collision_layer == 0, "nothing left to stand on after a carriage falls")


func _escort() -> void:
	var first: Node3D = trip.guards[0]
	first.hurt.knock_out(.61,p1)
	kit.check(first.is_limp() and not game.fallen.has(first) and trip.lost==0,"a dazed conductor has to be thrown")
	for i in 3:
		var guard: Node3D = trip.guards[i]
		guard.fall_out()
		kit.check(game.fallen.has(guard) and not game.waiting.has(guard) and trip.lost == i+1,"ordinary guard %d stays out" % i)
	boss.fall_out()
	kit.check(game.waiting.has(boss) and trip.lost == 3 and not trip.bell.ready_lamp, "gold guard can redeem one return ticket")
	await kit.until(func() -> bool: return trip.active(boss), 2.5)
	kit.check(trip.active(boss) and not game.waiting.has(boss) and train.car_at(boss.global_position.x)==5, "conductor returns on the last roof")
	boss.fall_out()
	kit.check(trip.lost == trip.guards.size() and not game.waiting.has(boss) and trip.bell.ready_lamp,"last guard frees the bell")
	kit.check(trip.falls == 1 and trip.penalties == 5, "opponents cost no lives or time")


func _bell() -> void:
	p1.spawn(trip.BUTTON + Vector3(-1.58,.04,0),PI*.5)
	await kit.frames(9)
	kit.check(trip.prompt(p1)==&"punch", "ring prompt at the engine")
	await kit.pad(JOY_BUTTON_X)
	await kit.until(func() -> bool: return trip.settled, 1.3)
	kit.check(trip.success and not trip.bell.enabled and trip.medal_bits == 5, "a real swing stops the train")
	var rolling: float = train.mileage
	kit.check(await kit.until(func() -> bool: return train._coast > 1.15, 3.0), "brake before the replay")
	var parked: float = train.mileage
	kit.check(parked - rolling > 6.0 and parked - rolling < 10.4, "takes the wheels a few metres to stop")
	await kit.frames(6)
	kit.check(is_equal_approx(parked, train.mileage) and train._wind - parked > 7.0, "snow keeps falling on the stopped train")
	kit.check(await kit.until(func() -> bool: return kit.page()=="chapter_end", 18), "from replay to ticket desk")
	kit.check(kit.main.passport.cleared(1,true) and kit.main.passport.best(1,true,2)==trip.value and trip.report.new_stars==5,
			"two-player Hard record and two stars in the passport")
