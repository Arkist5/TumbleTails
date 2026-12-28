extends SceneTree
## Two people press everything in the snow globe while controllers drop out,
## the game pauses, time runs out, and players fall or win mid-snowball.
## Nobody may be left stuck, stretched, under the ice or without a way out.
## -- seed=1 turns=1

var kit: RefCounted
var main: Node
var dice := RandomNumberGenerator.new()
var bad := {}
var counts := {}


func _initialize() -> void:
	_run.call_deferred()


func _option(key: String, other: int) -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key+"="):
			return arg.get_slice("=",1).to_int()
	return other


func _run() -> void:
	var number := _option("seed",1)
	kit = load("res://tests/front_kit.gd").new(self,"globe_chaos_%d"%number)
	dice.seed = number
	await kit.open_game()
	main = kit.main
	for i in 5:
		main.passport.stamp(i,false,2,0,79 if i==2 else 78990)
	main.passport.stamp(5,false,2,0,78990)
	for turn in _option("turns",1):
		var solo := dice.randf()<.4
		var crew := [3] if solo else [3,2]
		if not await kit.fight(crew,[],{mode=&"adventure",arena=5,teams=true,level=1+int(dice.randf()<.5),wins=1,toys=false}):
			_oops("could not start")
			break
		for again in 2:
			await _mash(dice.randi_range(9,20),crew.size())
			await _finish_somehow()
			if not await kit.until(func()->bool: return kit.page()=="chapter_end" and not main.wipe.busy,14.):
				_oops("no ending: page %s, phase %s, paused %s, clock %s, act %s, move %s at %s, closing %s"%[kit.page(),main.game.phase if main.game else -1,paused,main.game.clock if main.game else -1,main.game.mode.plan.act,main.game.mode.plan.move.kind,main.game.mode.plan.clock,main.game.mode.closing])
				break
			if again==0:
				main.go(&"rematch")
				if not await kit.until(func()->bool: return main.game!=null and main.game.phase==3 and not main.wipe.busy,16.):
					_oops("no retry")
					break
				_fresh()
		main.go(&"home")
		await kit.until(func()->bool: return kit.page()=="home" and not main.wipe.busy,8.)
	print("  did ",counts)
	kit.check(bad.is_empty(),"nothing went wrong: %s"%bad)
	await kit.finish()


func _oops(what: String) -> void:
	if not bad.has(what):
		print("  OOPS ",what)
	bad[what] = bad.get(what,0)+1


func _did(what: String) -> void:
	counts[what] = counts.get(what,0)+1


func _fresh() -> void:
	var trip: Node = main.game.mode
	if trip.plan.act!=0 or trip.plan.grit!=trip.plan.capacity or trip.closing or trip.success or trip.falls!=0:
		_oops("a retry remembers the last game")
	for ball: Node in trip.stage.balls:
		if ball.rider or ball.state!=ball.State.AWAY and ball.giant():
			_oops("a retry keeps an old snowball")
	if main.sound.music.track!="music_globe":
		_oops("a retry keeps the last act's music")


func _mash(seconds: int, seats: int) -> void:
	const KEYS := [JOY_BUTTON_X,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER]
	for i in seconds*6:
		if main.game==null or main.game.phase!=3:
			return
		var trip: Node = main.game.mode
		for seat in seats:
			if dice.randf()<.3:
				kit.axis(JOY_AXIS_LEFT_X,dice.randf_range(-1.,1.),seat)
				kit.axis(JOY_AXIS_LEFT_Y,dice.randf_range(-1.,1.),seat)
			kit.pad_state(KEYS[dice.randi()%KEYS.size()],dice.randf()<.5,seat)
		var roll := dice.randf()
		var who: Node = trip.team[dice.randi()%trip.team.size()]
		var ball: Node = trip.stage.balls[dice.randi()%trip.stage.balls.size()]
		if roll<.05 and ball.state==ball.State.FREE and ball.rider==null and trip.active(who) and who.state==who.State.ACTIVE:
			ball.radius = 1.3
			trip._scoop(ball,who)
			_did("scooped")
		elif roll<.06 and trip.active(who):
			who.fall_out()
			_did("fell")
		elif roll<.075 and trip.on_clock():
			trip.plan.grit = mini(trip.plan.grit,1)
			_did("weakened")
		elif roll<.082:
			_did("paused")
			await _pause()
		elif roll<.087:
			_did("unplugged")
			await _unplug(dice.randi()%seats)
		await kit.frames(10)
		_look(trip)


func _pause() -> void:
	for seat in 2:
		for button: JoyButton in [JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER]:
			kit.pad_state(button,false,seat)
	await kit.frames(3)
	await kit.pad(JOY_BUTTON_START)
	await kit.frames(20)
	if paused:
		await kit.pad(JOY_BUTTON_START)
	if not await kit.until(func()->bool: return not paused,3.):
		await kit.pad(JOY_BUTTON_B)
		if not await kit.until(func()->bool: return not paused,3.):
			_oops("stuck paused on "+kit.page())


func _unplug(seat: int) -> void:
	Input.joy_connection_changed.emit(seat,false)
	await kit.frames(12)
	Input.joy_connection_changed.emit(seat,true)
	await kit.frames(8)
	for i in 4:
		if paused:
			await kit.pad(JOY_BUTTON_START,seat)
			await kit.frames(12)
	if paused:
		_oops("stuck after a controller came back on "+kit.page())
		main.go(&"resume")
		await kit.frames(8)


func _finish_somehow() -> void:
	if main.game==null or main.game.phase!=3:
		return
	var trip: Node = main.game.mode
	if dice.randf()<.5:
		_did("time ran out")
		main.game.clock = minf(main.game.clock,.3)
	else:
		_did("won")
		trip.plan._begin(2)
		trip.plan.grit = 0
	await kit.seconds(1.)


func _look(trip: Node) -> void:
	if not is_instance_valid(trip) or main.game==null or main.game.phase!=3:
		return
	for who: Node3D in trip.team:
		var at: Vector3 = who.center()
		if not at.is_finite() or at.length()>70. and trip.active(who):
			_oops("a player left the world")
		if who.state==who.State.SNARED:
			var rides := false
			for ball: Node3D in trip.stage.balls:
				rides = rides or ball.rider==who
			if not rides:
				_oops("snared with no snowball")
	for ball: Node3D in trip.stage.balls:
		if not ball.position.is_finite() or ball.state==ball.State.FREE and ball.position.slide(Vector3.UP).length()>16.:
			_oops("a snowball left the ice")
		if ball.state==ball.State.FREE and (ball.radius<.4 or ball.radius>1.4):
			_oops("a snowball of %.2f"%ball.radius)
		if ball.rider and ball.ride>8.:
			_oops("stuck in a snowball")
