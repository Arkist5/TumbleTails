extends Node
## The checks of gravity_states.gd, apart from it because they need the autoloads to exist first.

var arena: Node
var failed := 0
var one: Fighter
var two: Fighter


func check(good: bool, what: String) -> void:
	print("  ok    " if good else "  FAIL  ", what)
	failed += 0 if good else 1


func wait(seconds: float) -> void:
	for i in roundi(seconds * 120.0):
		await get_tree().physics_frame


func _add(at: Vector3) -> Fighter:
	var out := Fighter.new()
	out.position = at
	get_tree().root.add_child(out)
	return out


func _state(pull: int) -> void:
	arena.gravity.pull = pull
	arena.gravity.force = StarGravity.FORCE[pull]
	arena.gravity._tell_props()


func run() -> void:
	arena = (load("res://levels/gravity/gravity.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(arena)
	await wait(0.3)
	var home := {}
	for id: StringName in arena.stones:
		home[id] = arena.stones[id].global_transform
	await wait(0.7)
	var rest := {}
	for prop: Node3D in arena.props:
		rest[prop] = prop.global_position
	one = _add(Vector3(0, 0, 6.2))
	two = _add(Vector3(3.2, 0, 5.4))
	await wait(0.6)
	var heights: Array[float] = []
	var flights: Array[float] = []
	for pull in 3:
		_state(pull)
		one.spawn(Vector3(0, 0.02, 6.2), 0.0)
		await wait(0.4)
		var ground := one.driver.global_position.y
		one.intent.jump = true
		var top := 0.0
		var air := 0.0
		await wait(0.05)
		while not one.is_grounded() and air < 6.0:
			await get_tree().physics_frame
			air += 1.0 / 120.0
			top = maxf(top, one.driver.global_position.y - ground)
			one.intent.jump = air < 0.2
		heights.append(top)
		check(air < 5.0 and one.state == Fighter.State.ACTIVE, "gravity %d: jumps %.2f m, %.2f s in the air, lands on its feet" % [pull, top, air])
		# Thrown across the floor.
		one.spawn(Vector3(-5.8, 0.02, 0.6), PI / 2.0)
		await wait(0.3)
		var from := one.center()
		one.hurt.thrown(two, Vector3(5.0, 5.0, 3.0), Vector3(4, 0, 0), 0.0)
		var clock := 0.0
		var flew := 0.0
		while clock < 9.0 and not (one.state == Fighter.State.ACTIVE and one.is_grounded()) and one.state != Fighter.State.OUT:
			await get_tree().physics_frame
			clock += 1.0 / 120.0
			flew = maxf(flew, Vector2(one.center().x - from.x, one.center().z - from.z).length())
		flights.append(flew)
		check(clock < 8.0 and one.state != Fighter.State.OUT, "gravity %d: thrown %.1f m, up again after %.1f s" % [pull, flew, clock])
	check(heights[1] > heights[0] * 2.0 and heights[2] < heights[0] * 0.8, "moon jumps are enormous, heavy ones low")
	check(flights[1] > flights[0] * 1.3 and flights[2] <= flights[0], "throws sail on the moon")
	# A stomp from a height staggers a neighbour.
	_state(2)
	arena.gravity.running = true
	arena.gravity.left = 99.0
	one.spawn(Vector3(0, 2.2, 6.2), 0.0)
	two.spawn(Vector3(1.4, 0.02, 6.2), 0.0)
	var felt := [0.0]
	var bus := get_tree().root.get_node("Bus")
	bus.connect(&"hit", func(target: Node, by: Node, move: StringName, power: float, _a: Vector3, _d: Vector3) -> void:
		if target == two and by == one and move == &"stomp":
			felt[0] = power)
	await wait(1.0)
	check(felt[0] > 2.0, "a heavy landing staggers whoever is near, power %.1f" % felt[0])
	# The dial.
	arena.begin_round()
	await wait(2.0)
	var pull_was: int = arena.gravity.pull
	arena.dial.struck(one, &"punch", 6.0, Vector3.ZERO, Vector3.RIGHT)
	await wait(StarGravity.SPIN + 0.1)
	check(arena.gravity.pull == (pull_was + 1) % 3 and arena.gravity.by == one, "a blow turns the dial, in the hitter's name")
	# The star.
	arena.pull.spot = Vector3(4.5, 0, 4.0)
	arena.pull.phase = StarPull.Phase.COMING
	arena.pull.left = 0.05
	one.spawn(Vector3(4.2, 0.02, 2.0), 0.0)
	two.spawn(Vector3(-6, 0.02, 0), 0.0)
	await wait(2.4)
	var caught := one.center().distance_to(arena.pull.heart())
	check(caught < 2.2, "standing still near the star, you end up in it: %.1f m" % caught)
	await wait(1.6)
	check(arena.pull.phase == StarPull.Phase.WAITING, "it pops")
	# Running away works.
	arena.pull.spot = Vector3(0, 0, 8.6)
	arena.pull.phase = StarPull.Phase.PULLING
	arena.pull.left = StarPull.PULLING
	_state(0)
	one.spawn(Vector3(-1.4, 0.02, 6.5), PI)
	one.intent.move = Vector2(-0.35, -0.93)
	one.intent.run = true
	await wait(1.4)
	var ran := one.center().distance_to(Vector3(0, 1.0, 8.6))
	check(ran > 5.0, "running from close by gets you clear: %.1f m" % ran)
	one.fall_out()
	two.fall_out()
	# Everything comes back.
	arena.map.clock = 83.0
	await wait(9.0)
	check(arena.stones[&"mid0"].state >= 2 and arena.stones[&"core"].state == 0, "the floors have gone, the middle stays")
	arena.begin_round()
	arena.end_round()
	await wait(0.1)
	var off := 0.0
	for id: StringName in home:
		off = maxf(off, home[id].origin.distance_to(arena.stones[id].global_position))
	await wait(0.9)
	var strayed := 0.0
	for prop: Node3D in rest:
		var gone: float = rest[prop].distance_to(prop.global_position)
		strayed = maxf(strayed, gone)
		if gone > 0.08:
			print("        %s is at %s, not %s" % [prop.name, prop.global_position, rest[prop]])
	check(off < 0.001 and strayed < 0.08 and arena.gravity.pull == 0, "a new round starts exactly as the first: floors %.3f, props %.3f" % [off, strayed])
	print("FAILED %d" % failed if failed else "ok")
	get_tree().quit(1 if failed else 0)
