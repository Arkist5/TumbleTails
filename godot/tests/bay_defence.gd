extends SceneTree
## Hold both guard controls on the rolling ship, bail, revive a crew
## member, aim a gun, return a cannonball and make a last-second block.
## The test sets up positions and attack times. Every action goes through
## the controller or keyboard, including the second player's parry.

var kit: RefCounted
var trip: Node
var game: Node
var bay: Node3D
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
	kit = load("res://tests/front_kit.gd").new(self,"bay_defence")
	await kit.open_game()
	Settings.lineup.camera = 0
	kit.main.players.sit(1,kit.main.players.halves[1])
	kit.main.passport.stamp(0,false,2,0,54000)
	kit.main.passport.stamp(1,false,2,0,64000)
	if not await kit.fight([0,6],[1,3,8],{mode=&"adventure",arena=2,level=1,teams=true,toys=false,wins=1}):
		kit.check(false,"sail together")
		await kit.finish()
		return
	_record()
	if "retry" not in OS.get_cmdline_user_args():
		await _repair()
		await _guns()
		await _returns()
		await _retire()
		await _plank()
	await _finish()
	await kit.finish()


func _record() -> void:
	game = kit.main.game
	trip = game.mode
	bay = game.arena
	a = trip.team[0]
	b = trip.team[1]
	game.bots.clear()
	# Take the raiders off watch during these exercises.
	trip.book.orders.clear()
	for i in trip.guards.size():
		trip.guards[i].spawn(bay.ship.to_global(Vector3(-8.+4.*i,.17,1.78)),PI)
	kit.check(trip.leaks==1 and trip.patches==0 and bay.pumps[1].broken and trip.book.wave==0,"one warning at the far rail")


func _place(who: Node3D, fixture: Node3D, x := .0, distance := 1.37) -> void:
	var where: Vector3 = fixture.porch(distance)+Vector3(x,.073,0.)
	who.spawn(where,PI if fixture.side<0 else .0)


func _repair() -> void:
	var pump: Node3D = bay.pumps[1]
	_place(a,pump,-.811)
	_place(b,pump,.811)
	await kit.frames(12)
	kit.check(trip.prompt(a)==&"guard" and trip.prompt(b)==&"guard","both crew get the appropriate patch button")
	trip.hull = 79.
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,true)
	kit.key_state(KEY_B,true)
	await kit.frames(17)
	kit.check(pump.work>.41 and pump.work<.71 and trip._on_duty.size()==2,"RB and B contribute to one repair")
	await _photo("01_together")
	await kit.frames(17)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,false)
	kit.key_state(KEY_B,false)
	await kit.frames(4)
	kit.check(not pump.broken and trip.patches==1 and trip.assisted==1 and trip.hull>84.,"two workers earn extra hull in less than half a second")
	# Regression for the case where P1 can supply the entire last tick.
	pump.leak()
	pump.patch(.993)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,true)
	kit.key_state(KEY_B,true)
	await kit.frames(4)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,false)
	kit.key_state(KEY_B,false)
	kit.check(trip.patches==2 and trip.assisted==2,"same-tick finish credits both players")
	await kit.frames(12)
	pump.leak()
	b.hurt.knock_out(4.5,null)
	await kit.frames(3)
	kit.check(trip.can_rescue(a),"revive takes priority at an open leak")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,0,30)
	kit.check(trip.revivals==1 and pump.broken and pump.work<.21,"one press does not make two jobs progress")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,0,74)
	kit.check(trip.patches==3 and trip.assisted==2 and not pump.broken,"one crew member can patch the leak")
	_place(b,bay.pumps[4])
	await kit.frames(10)


func _order(id: int, station: int, duration: float) -> RefCounted:
	var threat: RefCounted = bay.attacks[id]
	threat.order(station,duration)
	bay.pumps[station].danger = threat
	return threat


func _guns() -> void:
	var gun: Node3D = bay.guns[0]
	_place(a,gun,0.,1.29)
	var threat := _order(1,2,4.036)
	await kit.frames(23)
	kit.check(gun.aim==threat and trip.prompt(a)==&"punch" and not bay.guns[2].aim,"only this broadside lights up")
	await _photo("02_fire")
	await kit.pad(JOY_BUTTON_X)
	await kit.until(func()->bool: return threat.reserved, .67)
	kit.check(not gun.loaded() and gun.operator==a and threat.reserved,"X fires, one cannon reserves the moving target")
	await kit.until(func()->bool: return trip.guns==1,1.11)
	kit.check(trip.guns==1 and trip.shots==1 and trip.impacts==0 and not threat.incoming(),"interception before the bite")
	await _photo("03_intercepted")
	await kit.until(func()->bool: return gun.loaded(),4.4)
	kit.check(gun.loaded() and not gun.aim and not bay.pumps[2].danger,"rearm without a ghost target")


func _returns() -> void:
	var pump: Node3D = bay.pumps[4]
	_place(a,pump,-.81)
	_place(b,pump,.81)
	var shot := _order(2,4,2.63)
	await kit.until(func()->bool: return shot.due<=.26,3.)
	kit.check(shot.launched and shot.ball.visible and trip.prompt(b)==&"guard","block at the rail after the gun fires")
	await _photo("04_brace")
	await kit.until(func()->bool: return shot.due<=.112,.53)
	await kit.key(KEY_B,11)
	kit.check(trip.parries==1 and not pump.broken and trip.impacts==0 and not a.is_limp() and not b.is_limp(),
			"last-second keyboard guard from P2 saves both crew and the ship")
	await _photo("05_reversal")
	_place(a,bay.pumps[1],.0)
	var bite := _order(1,1,3.64)
	await kit.until(func()->bool: return bite.due<=.107,4.2)
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,0,11)
	kit.check(trip.parries==2 and trip.impacts==0 and not bay.pumps[1].broken and bite._foiled,"perfect RB turns the shark back")
	await _photo("06_chomp")
	_place(a,pump,-.76)
	_place(b,pump,.77)
	var slow := _order(2,4,1.923)
	await kit.until(func()->bool: return slow.due<.83,2.)
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,0,54)
	kit.check(not a.is_limp() and trip.parries==2 and trip.impacts==1 and pump.broken and trip.hull<96.,
			"holding early braces the player, but cannot save the hull")
	await _photo("07_damage")
	# Wait out the brief hit stop and prove the keyboard can bail.
	await kit.frames(32)
	_place(a,bay.pumps[0])
	_place(b,pump)
	await kit.frames(10)
	await kit.key(KEY_B,73)
	kit.check(trip.patches==4 and not pump.broken,"other crew member can repair alone")


func _retire() -> void:
	var prior: float = trip.hull
	var foe: Node3D = trip.guards[0]
	foe.spawn(Vector3(-1.,-5.,11.),0.)
	b.spawn(Vector3(2.,-5.,11.),0.)
	await kit.until(func()->bool: return game.fallen.has(b) and game.fallen.has(foe),1.)
	kit.check(trip.falls==1 and trip.penalties==0 and absf(trip.hull-prior+4.)<.001,"fall costs hull once, no timer penalty")
	await kit.seconds(2.1)
	kit.check(trip.active(b) and not trip.active(foe) and bay.is_safe(b.global_position),"one return timer per team")
	await kit.until(func()->bool: return trip.active(foe),5.)
	kit.check(trip.active(foe) and bay.is_safe(foe.global_position),"a boarder returns from the other end")


func _plank() -> void:
	kit.check(trip.thrown==0 and (trip.medal_bits & 1)==0,"no credit when a pirate slips unassisted")
	await kit.seconds(1.31)
	_place(b,bay.pumps[0])
	for index in trip.guards.size():
		var foe: Node3D = trip.guards[index]
		var x := 5.31 if index==1 else -5.31
		a.spawn(bay.ship.to_global(Vector3(x,.064,1.57)),.0)
		foe.spawn(bay.ship.to_global(Vector3(x,.082,2.89)),PI)
		await kit.frames(13)
		foe.hurt.knock_out(3.2,null)
		await kit.frames(5)
		kit.check(trip.thrown==index and (trip.medal_bits & 1)==0,"a KO alone does not earn a trip overboard")
		kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
		await kit.until(func()->bool: return a.grip.prey==foe,.604)
		if not a.grip.prey:
			# The pirate may have fallen away from the first reach.
			var delta: Vector3 = foe.center()-a.center()
			var stick := Vector2(delta.x,delta.z).normalized().rotated(game.yaw_of(a))*.57
			kit.axis(JOY_AXIS_LEFT_X,stick.x)
			kit.axis(JOY_AXIS_LEFT_Y,stick.y)
			await kit.until(func()->bool: return a.grip.prey==foe,.431)
			kit.axis(JOY_AXIS_LEFT_X,.0)
			kit.axis(JOY_AXIS_LEFT_Y,.0)
		await kit.frames(29)
		if a.grip.prey!=foe:
			print("grip ",a.state," ",a.global_position," ",a.forward()," leash ",a.grip._cool,
					" vs ",foe.state," ",foe.center()," safe ",foe.safe," tip ",a.grip._want)
		kit.check(a.grip.prey==foe,"RT takes hold of pirate %d"%(index+1))
		await kit.pad(JOY_BUTTON_X)
		kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
		kit.check(await kit.until(func()->bool: return game.fallen.has(foe),2.11),"X sends the pirate over the rail")
		await kit.frames(5)
	kit.check(trip.thrown==3 and (trip.medal_bits & 1)==1,"three pirates overboard light the first star")


func _finish() -> void:
	trip.hull = .005
	bay.pumps[2].leak()
	if not await _over():
		return
	kit.check(not trip.success and bay._adrift and not kit.main.passport.cleared(2),"at zero hull the ship goes down, no victory")
	await _photo("08_sunk")
	print("SUNK y=",bay.ship.global_position.y," start=",bay.spawn_points()[0].origin)
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func()->bool: return kit.main.game != null and kit.main.game.phase==3,14.):
		kit.check(false,"retry")
		return
	var ready := true
	for fighter in game.fighters:
		if not trip.active(fighter) or fighter.center().y<bay.ship.global_position.y-.05:
			ready = false
			print("OUT ",fighter.seat," ",fighter.center()," state=",fighter.state," deck=",bay.ship.global_position.y)
	kit.check(ready,"every player and pirate on deck after a sinking")
	await _photo("08_retry")
	if not ready:
		return
	_record()
	kit.check(trip.hull>99.8 and trip.guns==0 and trip.falls==0 and trip.parries==0 and kit.main.game.clock>89.,
			"fresh crew, ship and clock")
	# Move from the actual restart spots, without arranging the crew.
	var pump: Node3D = bay.pumps[1]
	kit.axis(JOY_AXIS_LEFT_Y,-1.)
	kit.key_state(KEY_UP,true)
	await kit.until(func()->bool: return maxf(a.global_position.z,b.global_position.z) < pump.global_position.z+.9,1.68)
	kit.axis(JOY_AXIS_LEFT_Y,.0)
	kit.key_state(KEY_UP,false)
	await kit.frames(8)
	print("RETRY ",a.global_position," ",b.global_position," pump ",pump.global_position)
	kit.check(a.global_position.z<-.8 and b.global_position.z<-.8 and trip.active(a) and trip.active(b),
			"both crew respond to controls on the restored deck")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,true)
	kit.key_state(KEY_B,true)
	await kit.frames(25)
	await _photo("08_patch")
	await kit.frames(33)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,false)
	kit.key_state(KEY_B,false)
	kit.check(trip.patches==1 and trip.assisted==1 and not pump.broken,"crew can seal the new leak together on Retry")
	# A final leak can leave a fraction. Record one point, never zero.
	pump.leak()
	trip.hull = .09
	trip.game.clock = .11
	if await _over():
		kit.check(trip.success and not bay._adrift and trip.value==1 and kit.main.passport.best(2,false,2)==1 and kit.main.passport.unlocked(3),
				"the ship survives the last tick. Best hull and next stop saved.")
		await _photo("09_sailed")


func _over() -> bool:
	var ok: bool = await kit.until(func()->bool: return kit.page()=="chapter_end",15.)
	kit.check(ok,"reached the result")
	if ok:
		await kit.seconds(1.31)
	return ok


func _photo(label: String) -> void:
	if captures:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(captures.path_join(label+".jpg"),.95)
