extends SceneTree
## Each stamping machine needs its own counter. Use two live input
## devices, then re-run the machines with their hard springs fitted.

var kit: RefCounted
var game: Node
var trip: Node
var line: Node3D
var a: Node3D
var b: Node3D
var folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(folder)
	kit = load("res://tests/front_kit.gd").new(self,"factory_cycles")
	await kit.open_game()
	Settings.lineup.camera = int("shared" in OS.get_cmdline_user_args())
	if not await kit.fight([4,8],[7,2],{mode=&"adventure",arena=3,level=1,teams=true,toys=false,wins=1}):
		kit.check(false,"factory opened")
		await kit.finish()
		return
	game = kit.main.game
	line = game.arena
	trip = game.mode
	game.bots.clear()
	a = trip.team[0]
	b = trip.team[1]
	for claw in line.claws:
		claw.stop()
	for person in trip.guards:
		person.spawn(Vector3(0.,.1,10.45 + 1.4*(person.seat%2)),PI)
	await _wool()
	await _drive()
	await _double()
	await kit.finish()


func _image(label: String) -> void:
	if folder:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.95)


func _wool() -> void:
	var ram: Node3D = line.presses[0]
	var ring: Node3D = ram.wool
	for n in 3:
		var first := n == 0
		ram.reset(n==2)
		a.spawn(ram.global_position+Vector3(.93,.08,2.71),PI)
		b.spawn(ram.global_position+Vector3(-.93,.08,2.71),PI)
		a.safe = .0
		b.safe = .0
		for hero in [a,b]:
			game.eyes[hero.seat].cut()
		if not await kit.until(func()->bool: return ring.live,3.6):
			kit.check(false,"Ram released the rope")
			return
		kit.check(ring.radius==0. and ring.eta(a)>.18 and ring.eta(a)<.44,"telltale before wool reaches feet")
		if first:
			kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,true,1)
		else:
			kit.pad_state(JOY_BUTTON_Y,true,1)
		if n!=1:
			kit.pad_state(JOY_BUTTON_Y,true)
		await kit.frames(9)
		kit.pad_state(JOY_BUTTON_Y,false)
		kit.pad_state(JOY_BUTTON_Y,false,1)
		await _image("cord%d"%n)
		await kit.until(func()->bool: return ring.radius>2.9,1.)
		await _image("hop%d"%n)
		kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,false,1)
		await kit.until(func()->bool: return not ring.live,1.15)
		kit.check(not ring.braid.visible,"tucked away after the wave")
		if first:
			kit.check(trip.skips==1 and trip.braces==1 and trip.trips==0,"jump and guard both work")
		elif n==1:
			kit.check(trip.skips==2 and trip.trips==1 and trip.stamped==0,"rope hits only once and is no stamp")
		else:
			kit.check(trip.skips==4 and trip.trips==1,"two players over one Hard wave")
			kit.check(trip._jumpers.size()==2,"both in the same jump")
	ram.stop()
	a.spawn(Vector3(.13,.1,3.25),.0)
	b.spawn(Vector3(-1.37,.1,3.25),.0)


func _drive() -> void:
	var boar: Node3D = line.presses[1]
	var home: Node3D = line.belts[6]
	var distant: Node3D = line.belts[5]
	for n in 2:
		var hard := n==1
		line.hard = hard
		boar.reset(hard)
		# Let the previous drive coast down before looking for a fresh signal.
		await kit.seconds(1.3)
		var base: float = home.target * (1.43 if hard else 1.)
		var idle: float = distant.target * (1.43 if hard else 1.)
		await kit.until(func()->bool: return home.heat>.31,4.4)
		kit.check(boar.stroke==boar.Stroke.WARN and absf(home.speed-base)<.01,"belts glow before they accelerate")
		await kit.until(func()->bool: return boar.surge>1.68,1.72)
		await kit.seconds(.62)
		var surface: Vector3 = home.bed.constant_linear_velocity
		kit.check(home.heat>.93 and surface.length()>5.91 and surface.is_equal_approx(home.tangent*home.speed),
				"flashing tread and real floor at %.2f m/s"%surface.length())
		kit.check(distant.speed>6.5 if hard else absf(distant.speed-idle)<.02,
				"crossed drive on Hard" if hard else "other drives safe on Normal")
		for belt in line.belts:
			if belt.owner_press==0:
				kit.check(belt.speed==0. and belt.heat==.0,"nothing can restart a stopped press")
				break
		boar.stop()
		await kit.seconds(.88)
		kit.check(home.speed==.0 and home.heat==.0 and home.bed.constant_linear_velocity==Vector3.ZERO,
				"brake stops the quickest belt")
	line.hard = false


func _double() -> void:
	var owl: Node3D = line.presses[2]
	owl.reset(false)
	kit.check(not owl.double(),"single opening before the first lamp")
	a.spawn(owl.global_position+Vector3(.0,.09,1.32),PI)
	b.spawn(owl.global_position+Vector3(2.43,.09,2.41),PI)
	a.safe = .0
	b.safe = .0
	for hero in [a,b]:
		game.eyes[hero.seat].cut()
	await kit.frames(15)
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(16)
	kit.check(owl.lamps==1 and owl.double(),"first lamp wakes the Owl")
	a.spawn(owl.global_position+Vector3(-2.42,.05,2.34),PI)
	await _image("warning")
	if not await kit.until(func()->bool: return owl.stroke==owl.Stroke.ECHO,2.55):
		kit.check(false,"double stroke queued")
		return
	a.spawn(owl.global_position+Vector3(.0,.09,1.3),PI)
	a.safe = .0
	await kit.frames(19)
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(7)
	kit.check(not owl.target.enabled and not owl.ready_for(a) and owl.lamps==1 and owl.button.position.y < -.95,
			"no fake opening between the two strikes")
	await _image("peck")
	kit.check(await kit.until(func()->bool: return trip.stamped>0,1.1),"caught by the second stroke")
	await _image("flat")
	kit.check(await kit.until(func()->bool: return owl.ready_for(b),1.65),"switch comes back for the other player")
	owl.reset(true)
	kit.check(owl.double() and owl.ready_for(b),"Hard opens with a double")
