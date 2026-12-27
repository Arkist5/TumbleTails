extends "res://tests/arena_kit.gd"
## The bell launches by its real speed, hangs still when left alone, keeps its chain, and tolls.

var _tolls := 0


func run() -> void:
	root.get_node("Bus").arena_moment.connect(func(id: StringName, _p: Vector3, _s: float) -> void: _tolls += int(id == &"bell"))
	var bell: Node = arena.bell
	await wait(3.0)
	check(bell.body.linear_velocity.length() < 0.15, "bell will not rest: %s" % bell.body.linear_velocity)
	var rest: Vector3 = bell.body.global_position
	check(absf(rest.y - 0.85) < 0.2, "bell sags to %.2f" % rest.y)
	check(arena.is_safe(Vector3(0, 0, 1.5), 1.0), "a still bell is no threat")
	var powers: Array[float] = []
	for speed: float in [0.8, 3.0, 5.0, 8.0]:
		powers.append(await _swing(speed))
	print("power by swing speed ", powers)
	check(powers[0] == 0.0, "a nudge must not hurt")
	check(powers[1] > 1.5 and powers[1] < powers[2] and powers[2] < powers[3], "power must grow with speed")
	check(powers[3] > 9.15, "a full swing knocks out")
	check(_tolls > 0, "it should toll")
	await _hang()


func _swing(speed: float) -> float:
	arena.reset()
	await wait(0.3)
	var victim: Node3D = load("res://fighter/fighter.gd").new()
	root.add_child(victim)
	victim.spawn(Vector3(0, 0.02, -2.7 + 0.92 + 0.55), 0.0)
	var hits: Array[Dictionary] = []
	var note := func(target: Node, _by: Node, move: StringName, power: float, _point: Vector3, _way: Vector3) -> void:
		if target == victim:
			hits.append({move = move, power = power})
	var bus := root.get_node("Bus")
	bus.connect(&"hit", note)
	await wait(0.2)
	victim.safe = 0.0
	arena.bell.body.linear_velocity = Vector3(0, 0, speed)
	if speed >= 3.0:
		check(not arena.is_safe(Vector3(0, 0, -1.2), 1.0), "bots should see the bell coming at %.0f" % speed)
	var longest := 0.0
	for i in 200:
		await physics_frame
		longest = maxf(longest, arena.bell.body.to_global(Vector3(0, 1.95, 0)).distance_to(Vector3(0, 8.7, -2.7)))
	check(longest < 6.4, "chain stretched to %.2f" % longest)
	var power := 0.0
	for hit in hits:
		check(hit.move == &"bell", "hit is called bell")
		power = maxf(power, hit.power)
	bus.disconnect(&"hit", note)
	victim.free()
	return power


## The weight of someone holding on: the chain and joint carry them without coming apart.
func _hang() -> void:
	arena.reset()
	await wait(0.3)
	var rider := RigidBody3D.new()
	rider.mass = 40.0
	rider.collision_layer = 0
	rider.collision_mask = 0
	var holder := CollisionShape3D.new()
	holder.shape = CapsuleShape3D.new()
	rider.add_child(holder)
	root.add_child(rider)
	rider.global_position = arena.bell.body.global_position + Vector3(0, 0.2, 1.3)
	var grip := PinJoint3D.new()
	root.add_child(grip)
	grip.global_position = arena.bell.body.global_position + Vector3(0, 0.9, 0.8)
	grip.node_a = arena.bell.body.get_path()
	grip.node_b = rider.get_path()
	arena.bell.struck(null, &"kick", 8.0, arena.bell.body.global_position + Vector3(0, 1, 0), Vector3(0, 0, -1))
	var farthest := 0.0
	for i in 600:
		await physics_frame
		farthest = maxf(farthest, absf(arena.bell.body.global_position.z + 2.7))
		check(arena.bell.body.global_position.y > 0.4, "bell dropped to %.2f with a rider" % arena.bell.body.global_position.y)
	print("carried a rider out ", farthest)
	check(farthest > 1.0, "a kick should swing a loaded bell")
	grip.free()
	rider.free()
