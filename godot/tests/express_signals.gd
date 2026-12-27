extends SceneTree
## Verify a warning → hit, jump, steady block and a last-instant return
## with regular controller events and the actual passing end of the pad.

var kit: RefCounted
var trip: Node
var game: Node
var train: Node3D
var rider: Node3D
var sweep: RefCounted
var tap := 0
var direction := Vector3.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "express_signals")
	await kit.open_game()
	Settings.lineup.camera = 0
	kit.main.passport.stamp(0,false,1,0,44000)
	if not await kit.fight([0], [2,3], {mode=&"adventure",arena=1, level=1, teams=true, toys=false, wins=1}):
		kit.check(false, "ride the train")
		await kit.finish()
		return
	game = kit.main.game
	trip = game.mode
	train = game.arena
	rider = trip.team[0]
	sweep = trip.signals[0]
	game.bots.clear()
	for i in trip.guards.size():
		trip.guards[i].spawn(Vector3(27 + 2*i, .04, -.5), -PI*.5)
	root.get_node("Bus").hit.connect(_ouch)
	await _bag()
	await _test_arm()
	await _test_rebound()
	await _test_left()
	await _test_cut()
	await kit.finish()


func _bag() -> void:
	var bag: Node3D = train.luggage[0]
	var start := bag.global_position
	rider.spawn(start + Vector3(-1.38, -.25, 0), PI*.5)
	await kit.frames(14)
	kit.check(train.luggage.size()==4 and trip.prompt(rider) == &"grab", "pickup by the baggage rack")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	await kit.frames(37)
	kit.check(rider.grip.prop==bag and trip.prompt(rider)==&"punch", "right trigger lifts the suitcase")
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(9)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	kit.check(bag.thrower==rider and rider.grip.prop==null and bag.global_position.x > start.x + .8, "X sends it flying")
	bag.global_position = Vector3(-26,-12,6)
	await kit.frames(2)
	kit.check(bag.is_gone() and bag.collision_layer == 0, "nothing left under the tracks")
	bag.reset()
	await kit.frames(4)
	kit.check(not bag.is_gone() and bag.global_position.distance_to(start) < .12 and bag.thrower == null,
			"rematch restores the case and clears its credit")


func _ouch(who: Node3D, _by: Node3D, move: StringName, _power: float, _point: Vector3, way: Vector3) -> void:
	if who == rider and move == &"prop":
		tap += 1
		direction = way


func _rear() -> void:
	# Keep the first roof attached through each experiment.
	trip.fuse = 38.0
	sweep.reset()
	rider.spawn(train.cars[1].home + Vector3.UP * .025, PI*.5)
	tap = 0
	direction = Vector3.ZERO


func _test_arm() -> void:
	_rear()
	await kit.frames(31)
	kit.check(sweep.arc.visible and sweep.phase == sweep.Phase.WARNING and sweep.swings == 0 and tap == 0, "a full second to read the arc")
	await kit.until(func() -> bool: return sweep.swings==1 and sweep.phase == sweep.Phase.IDLE, 3.6)
	kit.check(tap==1 and direction.x < -.6 and sweep.hits==1, "one hit along the tangent")
	kit.check(not sweep.arc.visible and sweep.facing<0 and sweep.clock>1., "the arm parks and waits to swing back")
	_rear()
	await kit.until(func()->bool: return sweep.approaching(rider, .36), 2.5)
	kit.check(trip.prompt(rider)==&"jump","Y appears with time to jump")
	await kit.pad(JOY_BUTTON_Y,0,13)
	await kit.frames(41)
	kit.check(tap==0 and sweep.hits==0 and rider.is_grounded(), "a jump clears the pad")
	_rear()
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER, 0, 131)
	kit.check(tap==0 and sweep.blocks==1 and sweep.batted==null, "hold RB to brace")


func _test_rebound() -> void:
	_rear()
	await kit.until(func()->bool: return sweep.approaching(rider,.137),2.5)
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,0,6)
	kit.check(sweep.batted==rider and tap==0 and sweep.facing<0, "a late RB returns the moving bar")
	var guard: Node3D = trip.guards[0]
	guard.spawn(train.cars[1].home + Vector3(2.38,.02,.96), -PI*.5)
	await kit.frames(29)
	kit.check(guard.last_hit_by==rider and tap==0 and sweep.hits==1, "a guard hit by the return credits the rider")
	guard.spawn(Vector3(27, .03, 0),-PI*.5)


func _test_left() -> void:
	trip.fuse = 20.
	sweep = trip.signals[1]
	sweep.reset()
	tap = 0
	rider.spawn(train.cars[3].home + Vector3.UP * .025, PI*.5)
	await kit.frames(138)
	kit.check(sweep.swings==1 and tap==1 and direction.x<-.67, "mirrored arm also swings from the engine")


func _test_cut() -> void:
	sweep.announce()
	var coach: Node3D = train.cars[3]
	coach.release()
	await kit.frames(3)
	kit.check(not sweep.arc.visible and sweep.phase==sweep.Phase.IDLE, "a detached coach disarms its signal")
	sweep.reset()
	kit.check(sweep.hits == 0 and sweep.blocks == 0 and sweep.swings == 0 and sweep.facing == 1., "rematch resets the machinery")
