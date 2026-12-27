class_name FightRig
extends Node
## Base for the fight tests: a flat yard, fighters, and stepping by physics tick as fast as the
## machine allows. Subclasses write run(), call check() and end with done().

const DT := 1.0 / 120.0

var world: Node3D
var failed := 0
## Seconds of fight before the test gives up.
var limit := 240.0

var _done := false
var _ticks := 0


func _ready() -> void:
	process_physics_priority = -100
	# How busy this machine is must not decide how a test ends.
	Overload.held = true
	seed(7)
	await run()
	if not _done:
		printerr("test stopped early")
		get_tree().quit(3)


func _physics_process(_delta: float) -> void:
	_ticks += 1
	if _ticks > 120 * limit:
		printerr("test ran too long")
		get_tree().quit(4)


func run() -> void:
	pass


func done() -> void:
	_done = true
	print("PASS" if failed == 0 else "FAILED %d" % failed)
	get_tree().quit(0 if failed == 0 else 1)


func check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		failed += 1


func fresh(size := 60.0) -> void:
	if world:
		world.free()
		await get_tree().physics_frame
	world = Node3D.new()
	add_child(world)
	block(Vector3(0, -0.5, 0), Vector3(size, 1, size))


func block(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	world.add_child(body)
	return body


func crate(at: Vector3, size: float, mass: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 1 | 2 | 4 | 8
	body.mass = mass
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3.ONE * size
	body.add_child(shape)
	body.position = at
	world.add_child(body)
	return body


func fighter(at: Vector3, yaw := 0.0, bot := false) -> Fighter:
	var f := Fighter.new()
	f.position = at
	f.facing = yaw
	f.is_bot = bot
	f.seat = Fighter.all.size()
	world.add_child(f)
	return f


## Run ticks, calling each(t) before every one of them.
func step(seconds: float, each := Callable()) -> void:
	for i in roundi(seconds / DT):
		if each.is_valid():
			each.call(i * DT)
		await get_tree().physics_frame
