extends SceneTree
## Two people with controllers in the castle battle: every rule, by real buttons.
## godot --headless --fixed-fps 60 --path godot -s tests/castle_rules.gd

var kit: RefCounted
var game: Node
var mode: Node
var a: Node3D
var b: Node3D


func _initialize() -> void:
	_run.call_deferred()


var dares := {}


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "castle_rules")
	await kit.open_game()
	# The shared camera never turns, so the stick is always north, south, east and west here.
	Settings.lineup.camera = 1
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "two people, no bots")
	game = kit.main.game
	mode = game.mode
	root.get_node("Bus").dared.connect(func(who: Node3D, what: StringName) -> void: dares[what] = who)
	a = game.fighters[0]
	b = game.fighters[1]
	kit.check(a.team == 0 and b.team == 1, "on opposite sides")
	kit.check(a.global_position.x < -15.0 and b.global_position.x > 15.0, "each in their own castle")
	await _carry()
	await _score()
	await _cake()
	await _jelly()
	await _fly()
	await _bomb()
	await _lost()
	await _end()
	for what: String in ["deliver", "air", "shot", "bomb", "jelly", "choc", "heave"]:
		kit.check(dares.has(StringName("castle_" + what)), "seen for the sticker book: " + what)
	kit.check(kit.main.book.earned.has(&"castle_deliver") and kit.main.book.earned.has(&"castle_win"), "and stuck in it")
	await kit.finish()


func _put(who: Node3D, at: Vector3, toward: Vector3) -> void:
	who.spawn(at, atan2(toward.x - at.x, toward.z - at.z))
	await kit.seconds(0.4)


func _stick(x: float, y: float, device := 0) -> void:
	kit.axis(JOY_AXIS_LEFT_X, x, device)
	kit.axis(JOY_AXIS_LEFT_Y, y, device)


func _grab(on: bool, device := 0) -> void:
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if on else 0.0, device)


func _take_king(king: Node) -> bool:
	var beside: Vector3 = king.home + Vector3(-CastleMap.way(king.side) * 1.25, 0.1, 0)
	await _put(a, beside, king.home)
	_grab(true)
	return await kit.until(func() -> bool: return a.holding() == king, 1.5)


func _pace(x: float) -> float:
	_stick(x, 0.0)
	await kit.seconds(0.6)
	var from := a.global_position
	await kit.seconds(0.8)
	_stick(0, 0)
	return Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length() / 0.8


func _carry() -> void:
	var own: Node = mode.kings[0]
	var theirs: Node = mode.kings[1]
	kit.check(not await _take_king(own), "my own king stays on his throne")
	_grab(false)
	await kit.seconds(0.4)
	kit.check(await _take_king(theirs), "theirs comes along")
	var light: float = await _pace(-1.0)
	kit.check(light > 3.0, "an empty king is quick to carry, %.1f m/s" % light)
	kit.check(theirs.global_position.distance_to(a.center()) < 1.4, "hugged close")
	kit.check(mode.count("steals") == 1, "stolen once")
	_grab(false)
	await kit.seconds(0.5)
	kit.check(theirs.carrier() == null and theirs.global_position.y > 0.0, "let go, he lies there")
	theirs.reset()
	theirs.bites = 4
	theirs._weigh()
	kit.check(await _take_king(theirs), "a full king can still be lifted")
	var heavy: float = await _pace(-1.0)
	kit.check(heavy < light * 0.55 and heavy > 0.8, "but he is slow work, %.1f m/s" % heavy)
	# A friend helps.
	b.team = 0
	await _put(b, a.global_position + Vector3(-1.4, 0.2, 0.9) if false else theirs.global_position + Vector3(0, 0, 1.3), theirs.global_position)
	_grab(true, 1)
	kit.check(await kit.until(func() -> bool: return b.holding() == theirs and b.grip.helping, 1.5), "an ally takes the other side of him")
	kit.check(a.holding() == theirs, "and I keep my hold")
	_stick(-1.0, 0.0, 1)
	var both: float = await _pace(-1.0)
	_stick(0, 0, 1)
	kit.check(both > heavy * 1.4, "two are quicker, %.1f m/s" % both)
	_grab(false)
	await kit.seconds(0.2)
	kit.check(b.holding() == theirs and not b.grip.helping, "I let go and my friend has him alone")
	_grab(false, 1)
	b.team = 1
	theirs.reset()


func _score() -> void:
	var theirs: Node = mode.kings[1]
	await _take_king(theirs)
	var cushion := CastleMap.at(0, CastleMap.CUSHION)
	await _hop(a, cushion + Vector3(3.2, 0.1, 0))
	kit.check(a.holding() == theirs, "still in my arms")
	_stick(-1.0, 0.0)
	kit.check(await kit.until(func() -> bool: return mode.score[0] == 1, 3.0), "on my cushion he is a point")
	_stick(0, 0)
	_grab(false)
	await kit.seconds(1.0)
	kit.check(theirs.is_home() and a.holding() == null and game.phase == 3, "he is back on his throne and play goes on")
	kit.check(mode.score == [1, 0], "one point, not two")


## Somebody and what they carry, somewhere else.
func _hop(who: Node3D, to: Vector3) -> void:
	var king: RigidBody3D = who.holding()
	var by: Vector3 = to - who.driver.global_position
	who.driver.global_position = to
	for body in who.body.bodies:
		body.global_position += by
	king.global_position += by
	await kit.seconds(0.3)


func _cake() -> void:
	var cake: Node = mode.cakes().filter(func(one: Node) -> bool: return one.global_position.x < -4.0)[0]
	var own: Node = mode.kings[0]
	await _put(a, cake.global_position + Vector3(1.0, 0.2, 0), cake.global_position)
	_grab(true)
	kit.check(await kit.until(func() -> bool: return a.holding() == cake, 1.5), "cake can be carried")
	await _hop(a, own.home + Vector3(2.6, 0.1, 0))
	_stick(-1.0, 0.0)
	kit.check(await kit.until(func() -> bool: return own.bites == 1, 2.0), "my king eats it")
	kit.check(not dares.has(&"castle_cake"), "one cake does not fill him")
	_stick(0, 0)
	_grab(false)
	await kit.seconds(0.4)


func _board(which: int, catapult: Node) -> bool:
	await _put(a, catapult.seat_at(which) + Vector3(0, 0.1, 0), catapult.seat_at(which) + Vector3.RIGHT)
	return await kit.until(func() -> bool: return catapult.riders[which] == a, 1.5)


## The jelly by the wall is the quick way up, for a guest just as well as for the owner.
func _jelly() -> void:
	for side in 2:
		var spot := CastleMap.at(side, CastleMap.JELLY)
		await _put(a, spot + Vector3(0, 0.1, 3.0), spot)
		_stick(0.0, -1.0)
		var up: bool = await kit.until(func() -> bool: return a.global_position.y > 3.6, 2.5)
		_stick(0, 0)
		kit.check(up, "jelly %d throws me up" % side)
		await kit.until(func() -> bool: return a.is_grounded(), 2.5)
		await kit.seconds(0.3)
		kit.check(CastleMap.in_castle(a.global_position, side) and not a.is_limp(), "and I land on my feet in the yard, at %.1v" % a.global_position)


func _fly() -> void:
	var catapult: Node = mode.place.catapults[0]
	kit.check(await _board(0, catapult), "standing on the spoon gets me on it")
	kit.check(mode.prompt(a) == &"punch", "and the button to press is shown")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.seconds(0.2)
	kit.check(catapult.riders[0] == null, "block gets me off again")
	await kit.seconds(1.2)
	await _board(0, catapult)
	var was: Vector3 = catapult.aim
	_stick(-1.0, 0.0)
	await kit.seconds(0.3)
	_stick(0, 0)
	kit.check(catapult.aim.x < was.x - 2.0, "the stick moves the ring")
	kit.check(a.global_position.distance_to(catapult.spoon()) < 0.6, "and not me")
	_stick(1.0, 0.0)
	await kit.seconds(0.3)
	_stick(0, 0)
	await kit.seconds(0.1)
	was = catapult.aim
	var top := 0.0
	await kit.pad(JOY_BUTTON_X)
	for index in 170:
		await process_frame
		if OS.get_cmdline_user_args().has("trace") and index % 6 == 0:
			print("    ", a.global_position, " flow ", a.driver.flow, " glide ", a.glide)
		top = maxf(top, a.global_position.y)
		if index > 30 and a.is_grounded():
			break
	var off := Vector2(a.global_position.x - was.x, a.global_position.z - was.z).length()
	kit.check(top > 5.0, "up over the walls, %.1f m high" % top)
	if off > 1.3:
		print("    ring ", was, " landed ", a.global_position)
	kit.check(off < 1.3, "down where the ring was, %.1f m off" % off)
	await kit.seconds(0.3)
	kit.check(a.in_control() and not a.is_limp(), "on my feet")
	# Home again with their king, through the air.
	var theirs: Node = mode.kings[1]
	var back: Node = mode.place.catapults[1]
	for bites: int in [3, 0]:
		theirs.reset()
		theirs.bites = bites
		theirs._weigh()
		await _take_king(theirs)
		await _hop(a, back.spoon() + Vector3(0, 0.1, 0))
		kit.check(await kit.until(func() -> bool: return back.riders[0] == a, 1.5) and a.holding() == theirs, "on their catapult with their king")
		var cushion := CastleMap.at(0, CastleMap.CUSHION)
		for index in 240:
			var gap: Vector3 = cushion - back.aim
			_stick(clampf(gap.x * 0.5, -1, 1), clampf(gap.z * 0.5, -1, 1))
			await process_frame
			if Vector2(gap.x, gap.z).length() < 0.4:
				break
		_stick(0, 0)
		await kit.seconds(0.1)
		var points: int = mode.score[0]
		if bites:
			kit.check(back.aim.distance_to(cushion) > 5.0, "full of cake he does not get that far")
			await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
			await kit.seconds(1.3)
		else:
			await kit.pad(JOY_BUTTON_X)
			kit.check(await kit.until(func() -> bool: return mode.score[0] == points + 1, 4.0), "an empty king flies all the way to my cushion")
		_grab(false)
		await kit.seconds(0.4)


func _bomb() -> void:
	mode.score = [0, 0] as Array[int]
	mode._ending = false
	var catapult: Node = mode.place.catapults[0]
	var bomb: Node = mode.pumpkins().filter(func(one: Node) -> bool: return one.global_position.x < 0.0)[0]
	await _put(a, bomb.global_position + Vector3(1.0, 0.2, 0), bomb.global_position)
	_grab(true)
	kit.check(await kit.until(func() -> bool: return a.holding() == bomb, 1.5), "a pumpkin can be carried")
	await _hop(a, catapult.spoon() + Vector3(1.6, 0.1, 0))
	_stick(-1.0, 0.0)
	kit.check(await kit.until(func() -> bool: return a.holding() == null, 1.5), "carried to the spoon, it is put down there")
	_stick(0, 0)
	_grab(false)
	await kit.seconds(1.3)
	kit.check(catapult.is_loaded(), "and stays there")
	kit.check(await _board(1, catapult), "on the mat I aim it")
	await _put(b, catapult.aim + Vector3(0.6, 0.2, 0), catapult.aim)
	var hurt := [0.0]
	root.get_node("Bus").hit.connect(func(target: Node3D, _by: Node3D, _m: StringName, power: float, _p: Vector3, _d: Vector3) -> void:
		if target == b:
			hurt[0] = power)
	await kit.pad(JOY_BUTTON_X)
	kit.check(await kit.until(func() -> bool: return hurt[0] > 0.0, 3.0), "it goes off beside them, power %.1f" % hurt[0])
	kit.check(not is_instance_valid(bomb) or bomb.gone, "and is gone")
	await kit.seconds(1.5)


func _lost() -> void:
	var theirs: Node = mode.kings[1]
	await _put(a, CastleMap.at(0, Vector3(18, 3, 0)), Vector3.ZERO)
	theirs.go_home(&"start")
	theirs.global_position = Vector3(0, 0.5, -5.5)
	kit.check(await kit.until(func() -> bool: return theirs.is_home(), 4.0), "a king in the river is soon back on his throne")
	b.spawn(Vector3(0, 1.0, 5.0), 0.0)
	kit.check(await kit.until(func() -> bool: return game.fallen.has(b), 3.0), "the river takes whoever falls in")
	kit.check(mode.place.look._dipped.has(b), "and covers them in chocolate")
	await kit.seconds(0.6)
	kit.check(game.waiting.has(b), "who falls waits")
	kit.check(await kit.until(func() -> bool: return not game.fallen.has(b), 4.0) and b.global_position.x > 15.0, "and is back in their own castle")
	kit.check(mode.place.look._dipped.get(b, 0.0) > 0.7, "still dripping")


func _end() -> void:
	mode.score = [1, 1] as Array[int]
	game.clock = 0.2
	kit.check(await kit.until(func() -> bool: return mode.golden, 2.0), "level when the time is up: next king wins")
	var theirs: Node = mode.kings[1]
	theirs.by = a
	theirs.global_position = CastleMap.at(0, CastleMap.CUSHION) + Vector3.UP
	kit.check(await kit.until(func() -> bool: return game.winner != null, 5.0), "and it does")
	kit.check(game.winner == a and mode.headline().ends_with("2 - 1"), mode.headline())
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 12.0), "the podium follows")
