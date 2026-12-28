extends SceneTree
## The same random mashing as globe_chaos, for the first five chapters.
## -- seed=1 chapter=0

var kit: RefCounted
var main: Node
var dice := RandomNumberGenerator.new()
var bad := {}
var counts := {}
var _stuck := {}


func _initialize() -> void:
	_run.call_deferred()


func _option(key: String, other: int) -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key+"="):
			return arg.get_slice("=",1).to_int()
	return other


func _run() -> void:
	var number := _option("seed",1)
	kit = load("res://tests/front_kit.gd").new(self,"adventure_chaos_%d"%number)
	dice.seed = number
	await kit.open_game()
	main = kit.main
	for i in 5:
		main.passport.stamp(i,false,2,0,79 if i==2 else 78990)
	main.passport.stamp(5,false,2,0,78990)
	var chapter := _option("chapter",number%5)
	for turn in 1:
		var solo := dice.randf()<.4
		var crew := [3] if solo else [3,2]
		if not await kit.fight(crew,[],{mode=&"adventure",arena=chapter,teams=true,level=1+int(dice.randf()<.5),wins=1,toys=false}):
			_oops("could not start")
			break
		for again in 2:
			await _mash(dice.randi_range(9,20),crew.size())
			await _finish_somehow()
			if not await kit.until(func()->bool: return kit.page()=="chapter_end" and not main.wipe.busy,14.):
				_oops("no ending: page %s, phase %s, paused %s"%[kit.page(),main.game.phase if main.game else -1,paused])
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
	if trip.success or trip.falls!=0:
		_oops("a retry remembers the last game")
	_stuck.clear()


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
		if roll<.012 and trip.active(who):
			who.fall_out()
			_did("fell")
		elif roll<.02:
			_did("paused")
			await _pause()
		elif roll<.026:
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
		trip.clear("Chaos",trip.team[0])
	await kit.seconds(1.)


func _look(trip: Node) -> void:
	if not is_instance_valid(trip) or main.game==null or main.game.phase!=3:
		return
	for who: Node3D in trip.team:
		var at: Vector3 = who.center()
		if not at.is_finite():
			_oops("a player left the world")
		_stuck[who] = _stuck.get(who,0)+1 if who.state==who.State.SNARED else 0
		if _stuck[who]>90:
			_oops("snared for 15 seconds")
