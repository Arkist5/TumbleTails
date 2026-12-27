extends SceneTree
## Stage the group around the mechanisms, then operate them through two
## controllers. Exercise the escape routes, physical hits, failure, retry,
## pause, reward and the transition to the audience with the king.

var kit: RefCounted
var trip: Node
var game: Node
var line: Node3D
var a: Node3D
var b: Node3D
var captures := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("out="):
			captures = opt.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(captures)
	kit = load("res://tests/front_kit.gd").new(self,"factory_shift")
	await kit.open_game()
	Settings.lineup.camera = int("shared" in OS.get_cmdline_user_args())
	for n in 3:
		kit.main.passport.stamp(n,false,2,0,78 if n==2 else 65100)
	if not await kit.fight([9,3],[1,7],{mode=&"adventure",arena=3,level=1,teams=true,toys=false,wins=1}):
		kit.check(false,"enter the factory")
		await kit.finish()
		return
	_record()
	await _photo("00_call")
	await _free()
	await _swing()
	await _drop()
	await _strike()
	await _charge()
	await _presents()
	await _retry()
	await kit.finish()


func _record() -> void:
	game = kit.main.game
	trip = game.mode
	line = game.arena
	game.bots.clear()
	a = trip.team[0]
	b = trip.team[1]
	for i in trip.guards.size():
		trip.guards[i].spawn(Vector3((i*2-1)*12.8,1.17,-10.4),.0)
	kit.check(line.presses.size()==3 and line.claws.size()==2 and line.parcels.size()==3 and trip.machines==0,
			"three presses, two cranes and three gifts")


func _photo(label: String) -> void:
	if captures:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(captures.path_join(label+".jpg"),.96)


func _free() -> void:
	var claw: Node3D = line.claws[0]
	a.spawn(Vector3(-1.15,.08,10.9),PI)
	b.spawn(Vector3(.58,.08,10.9),-PI*.5)
	if not await kit.until(func()->bool: return claw.prize==a,3.8):
		kit.check(false,"picked up the first player")
		return
	kit.check(not a.in_control() and a.driver.collision_layer==0 and trip.grabbed==1,"claw carries the first player")
	await kit.frames(8)
	await _photo("01_grip")
	await kit.pad(JOY_BUTTON_X,1)
	await kit.frames(12)
	kit.check(trip.rescued==1 and a.in_control() and not claw.prize and not claw.latch.enabled,"second controller frees the first with a punch")
	await _photo("02_freed")


func _swing() -> void:
	var claw: Node3D = line.claws[0]
	claw.reset(false)
	a.spawn(Vector3(-1.14,.086,10.87),PI)
	b.spawn(Vector3(.0,.086,4.21),PI)
	if not await kit.until(func()->bool: return claw.prize==a and a.center().y>3.9,4.8):
		kit.check(false,"lifted three metres")
		return
	await _photo("03_up")
	kit.main.pause(kit.main.players.seats[0])
	await kit.frames(11)
	var t: float = claw.clock
	var p: Vector3 = a.center()
	await _photo("04_pause")
	await kit.frames(25)
	kit.check(paused and t==claw.clock and p==a.center(),"the player and the rig pause together")
	await kit.pad(JOY_BUTTON_B)
	for i in 5:
		if claw.prize:
			await kit.pad(JOY_BUTTON_Y)
	kit.check(not paused and a.in_control() and not claw.prize and trip.escapes==1,
			"tapping Y opens the claw before the drop")
	await kit.frames(14)
	await _photo("05_wiggle")
	await kit.frames(56)
	kit.check(a.is_grounded() and a.driver.collision_layer!=0,"land on a working belt")
	claw.stop()


func _drop() -> void:
	var claw: Node3D = line.claws[1]
	claw.reset(true)
	claw._cool = .3
	# A quiet sliver of footboard beside the moving incline.
	b.spawn(Vector3(2.77,.62,-3.2),PI)
	if not await kit.until(func()->bool: return claw.prize==b,4.9):
		kit.check(false,"second lane grabs the other player")
		return
	await kit.until(func()->bool: return b.center().y>4.86,1.74)
	await _photo("06_prize")
	await kit.until(func()->bool: return not claw.prize,3.2)
	await _photo("07_drop")
	kit.check(b.is_limp() and trip.escapes==1 and not claw.latch.enabled,"no input drops a tumbling animal")
	kit.check(await kit.until(func()->bool: return game.fallen.has(b),2.47),"over the machinery")
	kit.check(trip.falls==1 and trip.penalties==3.,"lost time, never a seat")
	kit.check(await kit.until(func()->bool: return b.is_grounded() and not game.fallen.has(b),4.12),"returned to a landing")
	claw.stop()


func _strike() -> void:
	var press: Node3D = line.presses[1]
	press.reset(false)
	a.spawn(press.global_position+Vector3(0.,.06,1.31),PI)
	b.spawn(press.global_position+Vector3(0.,.06,-1.31),.0)
	a.safe = .0
	b.safe = .0
	await kit.frames(16)
	await _photo("08_lights")
	kit.check(trip.objective(a)==&"punch" and trip.objective(b)==&"punch","both paws can reach the same switch")
	kit.pad_state(JOY_BUTTON_X,true,0)
	kit.pad_state(JOY_BUTTON_X,true,1)
	await kit.frames(4)
	kit.pad_state(JOY_BUTTON_X,false,0)
	kit.pad_state(JOY_BUTTON_X,false,1)
	await kit.frames(10)
	kit.check(press.lamps==2 and press.alert() and not press.ready_for(a) and not press.ready_for(b),
			"two lights in one opening, one per player")
	await _photo("09_together")
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(12)
	kit.check(press.lamps==2 and not press.stopped(),"a repeated strike has to wait for the lift")
	await kit.until(func()->bool: return trip.stamped>=2,1.6)
	kit.check(trip.stamped==2 and not (trip.medal_bits & 2) and a.is_limp() and b.is_limp(),
			"both players under the ram cost one optional star")
	await kit.frames(5)
	await _photo("10_pop")
	await kit.seconds(2.58)
	kit.check(press.ready_for(a) and press.ready_for(b),"both can try again")
	# A tin guard and an overdriven belt can knock the stamped animal
	# right off the floor. Let the actual checkpoint return both controls
	# before staging the next test. A teleport cannot clear a lost seat.
	kit.check(await kit.until(func()->bool: return trip.active(a) and trip.active(b),4.),
			"both controls back after the Boar")


func _charge() -> void:
	var press: Node3D = line.presses[0]
	press.reset(false)
	b.spawn(Vector3(1.2,.1,3.),PI)
	a.spawn(press.global_position+Vector3(0.,.07,2.53),PI)
	await kit.frames(9)
	kit.pad_state(JOY_BUTTON_X,true)
	await kit.frames(34)
	kit.check(press.lamps==0 and a.charge()>.12,"start the charge out of reach")
	for frame in 32:
		var stick := Vector2(0.,-1.).rotated(game.yaw_of(a))
		kit.axis(JOY_AXIS_LEFT_X,stick.x)
		kit.axis(JOY_AXIS_LEFT_Y,stick.y)
		await kit.frames(1)
		if a.global_position.z-press.global_position.z<1.37:
			break
	kit.axis(JOY_AXIS_LEFT_X,0.)
	kit.axis(JOY_AXIS_LEFT_Y,0.)
	await kit.until(func()->bool: return a.charge()>=1.,.67)
	await _photo("11_charged")
	kit.pad_state(JOY_BUTTON_X,false)
	await kit.frames(23)
	kit.check(press.lamps==2 and trip.lights==4,"a full haymaker lights two lamps")
	await _photo("12_double")
	# Shift the controls clear and leave a tin guard inside.
	var guard: Node3D = trip.guards[0]
	guard.spawn(press.global_position+Vector3(0.,.05,1.25),PI)
	guard.safe = .0
	a.spawn(Vector3(.0,.08,3.2),PI)
	await kit.until(func()->bool: return trip.guard_stamps>0,2.3)
	kit.check(trip.guard_stamps==1 and trip.stamped==2,"the press can take out the toy guard too")


func _presents() -> void:
	for gift: Node3D in line.parcels:
		var place := gift.global_position+Vector3(.0,-.65,1.41)
		a.spawn(place,PI)
		await kit.frames(11)
		await kit.pad(JOY_BUTTON_X)
		await kit.frames(7)
		var pieces := 0
		for part: RigidBody3D in gift.panels:
			if not part.freeze and part.visible and part.linear_velocity.length()>.01:
				pieces += 1
		kit.check(gift.broken and pieces>=5 and gift.target.collision_layer==0,"shattered gift %d"%gift.slot)
		if gift.slot==1:
			await _photo("13_burst")
	kit.check(trip.crates==3 and (trip.medal_bits&1)==1,"three unique crates light a star")
	await kit.seconds(3.4)
	kit.check(line.parcels[0].panels.all(func(panel: RigidBody3D)->bool: return panel.freeze and not panel.visible),
			"settled panels retire from physics and rendering")


func _retry() -> void:
	game.clock = .083
	if not await kit.until(func()->bool: return kit.page()=="chapter_end",13.):
		kit.check(false,"factory result")
		return
	kit.check(not trip.success and not kit.main.passport.cleared(3),"timeout banks no stars")
	await kit.seconds(1.2)
	await _photo("14_lost")
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func()->bool: return kit.main.game and kit.main.game.phase==3,14.):
		kit.check(false,"retry")
		return
	_record()
	kit.check(trip.lights==0 and trip.stamped==0 and trip.crates==0 and trip.grabbed==0 and
			line.parcels[0].sealed.visible and not line.claws[1].prize and game.clock>144.,
			"retry rewinds the moving parts, crates, tally and clock")
	# Set up a last-light situation. A player can cancel a warning
	# with the last strike, even when a beat away from a knockout.
	for i in 2:
		line.presses[i].lamps = 3
		line.presses[i].stop()
	trip.lights = 8
	trip.machines = 2
	var owl: Node3D = line.presses[2]
	owl.lamps = 2
	owl._change(owl.Stroke.WARN,.74)
	a.spawn(owl.global_position+Vector3(0.,.08,1.31),PI)
	await kit.frames(12)
	await kit.pad(JOY_BUTTON_X)
	kit.check(await kit.until(func()->bool: return kit.page()=="chapter_end",15.),"last hit stopped the owl")
	await kit.seconds(1.2)
	kit.check(owl.stopped() and trip.lights==9 and trip.success and trip.stamped==0 and
			kit.main.passport.best(3,false,2)==trip.value and kit.main.passport.unlocked(4),"time, third press, final door")
	await _photo("15_clear")
