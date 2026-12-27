extends SceneTree
## Individual exchanges for the first chapter. Stage a situation, then use
## normal pad input, collision shapes, contacts, guard timing and hand-offs.

var kit: RefCounted
var trip: Node
var cake: RigidBody3D
var a: Node3D
var b: Node3D
var chef: Node3D
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			out = argument.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "bake_deliveries")
	await kit.open_game()
	if out:
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1920,1080)
	Settings.lineup.camera = 1 if "shared" in OS.get_cmdline_user_args() else 0
	if not await kit.fight([0, 10], [4], {mode = &"adventure", arena = 0, teams = true, toys = false, wins = 1}):
		kit.check(false, "bakery ready")
		await kit.finish()
		return
	trip = kit.main.game.mode
	trip.game.bots.clear()
	cake = trip.cake
	a = trip.team[0]
	b = trip.team[1]
	chef = trip.guards[0]
	trip.bells[0].struck(chef, &"punch", 3.0, chef.center(), chef.forward())
	kit.check(trip.struck == 0 and not cake.may_grab(a), "only the crew can order")
	for bell in trip.bells:
		for limb in 2:
			bell.struck(a, &"punch", 5.0, a.center(), a.forward())
	kit.check(trip.struck == 2 and not cake.may_grab(chef), "each bell rings once and the cook cannot hoard the cake")
	trip._timer = 999.0
	await _double()
	await _throw(true)
	await _throw(false)
	await _edge()
	await _butter()
	await _hatch()
	await kit.finish()


func _photo(label: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.98)


func _grab(on: bool, seat := 0) -> void:
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, float(on), seat)


func _stage(from: Vector3, distance: float) -> void:
	_grab(false)
	_grab(false, 1)
	cake.reset()
	a.spawn(from, -PI * 0.5)
	b.spawn(from + Vector3.LEFT * distance, PI * 0.5)
	chef.spawn(Vector3(-12.3,0.04,-5.8), 0)
	cake.open()
	cake._place(from + Vector3.LEFT * 1.25 + Vector3.UP * 0.72)
	await kit.seconds(0.6)
	_grab(true)
	kit.check(await kit.until(func() -> bool: return cake.carrier() == a, 0.9), "P1 has the order")
	await kit.seconds(0.54)


func _double() -> void:
	await _stage(Vector3(7.4,0.04,0.27), 2.5)
	var speed: float = cake.pace()
	_grab(true, 1)
	await kit.seconds(0.49)
	kit.check(cake.carrier() == a and cake.helping() and cake.pace() > speed and b.grip.prop == cake, "a second pair of paws lifts the load")
	await _photo("01_pair")
	_grab(false)
	await kit.seconds(0.52)
	kit.check(cake.carrier() == b and not cake.helping() and not cake.dropped, "pass the tray by hand")
	_grab(false, 1)
	await kit.seconds(0.93)
	kit.check(cake.dropped and not cake.carrier() and not (trip.medal_bits & 2), "a loose cake hitting the boards costs the second star")


func _throw(catch: bool) -> void:
	await _stage(Vector3(11.84,0.03,0.01), 8.61)
	kit.check(cake.aim(a) == b, "clear pass across a bridge")
	if catch:
		_grab(true, 1)
		await kit.frames(4)
		await _photo("02_aim")
	await kit.pad(JOY_BUTTON_X)
	_grab(false)
	await kit.frames(10)
	kit.check(cake.receiver == b and cake.position.y > 2.0 and not cake.carrier(), "free arc with no carrier")
	if catch:
		await _photo("03_air")
	await kit.seconds(1.23)
	if catch:
		kit.check(cake.carrier() == b and trip.passes == 1 and not cake.dropped and cake.by == b, "RT catches without losing the clean star")
		await _photo("04_catch")
	else:
		kit.check(not cake.receiver and not cake.carrier() and cake.dropped and trip.passes == 1, "no waiting paws, no catch")


func _edge() -> void:
	cake._place(Vector3(-8.3,-2.3,-3.7))
	var count: int = trip.collected
	await kit.seconds(1.5)
	kit.check(cake.position.distance_to(cake.home) < 0.4 and trip.struck == 2 and trip.collected == count and cake.ready_to_take,
			"replace a fallen order without resetting the kitchen")


func _butter() -> void:
	var roll: RefCounted = trip.ovens[1]
	a.spawn(Vector3(4.42, 0.05, 0), PI)
	b.spawn(Vector3(-2.7, 0.1, 1.8), PI * 0.5)
	chef.spawn(Vector3(4.42, 0.6, -4.55), 0)
	await kit.frames(21)
	roll.send(1.0)
	await kit.seconds(0.65)
	kit.check(roll._light.visible and roll.phase == 1 and roll._axle.visible == false, "tell precedes the hit")
	await _photo("05_warning")
	if await kit.until(func() -> bool: return roll.phase == 2 and roll.at.z > -3.83, 2.5):
		await _photo("06_wheel")
	# Place the cook back in its path to test a rebound at full speed.
	chef.spawn(Vector3(4.42, 0.6, -4.55), 0)
	await kit.until(func() -> bool: return roll.at.z > -1.99, 0.56)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, true)
	await kit.frames(10)
	kit.check(roll.batted == a and roll.direction == -1 and not a.is_limp(), "a fresh guard bats it back")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false)
	await kit.frames(11)
	await _photo("07_bat")
	await kit.frames(11)
	kit.check(chef.is_limp() and chef.last_hit_by == a, "return to baker credits the player")
	await kit.seconds(1.42)
	kit.check(roll.phase == 0 and not roll._axle.visible and not roll._light.visible, "wheel clears after crossing")


func _hatch() -> void:
	await _stage(Vector3(-10.75,0.04,0.72), 2.72)
	b.spawn(Vector3(-12.12,0.05,4.1), PI)
	await kit.frames(12)
	await kit.pad(JOY_BUTTON_X)
	_grab(false)
	await kit.until(func() -> bool: return trip.settled, 1.69)
	kit.check(trip.success and trip.result == "Through the hatch!" and not cake.dropped and trip.medal_bits & 2, "throwing it clean through the hatch works too")
	await _photo("08_slam")
	await kit.frames(18)
	await _photo("09_receipt")
	await kit.frames(32)
	kit.check(not cake.visible and not cake.carrier() and not cake.collision_layer, "order disappears through the serving window")
	await _photo("10_peel_out")
