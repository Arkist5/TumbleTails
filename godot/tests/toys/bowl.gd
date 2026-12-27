extends ToyRig
## Bowling ball: rolls, knocks over everybody it meets, can be fetched back, and falls apart after three.


func run() -> void:
	await _strike()
	await _again()
	await _guard()
	await _wall()
	await _kicked()
	done()


func _strike() -> void:
	await scene()
	var f := await holder(&"bowl")
	var toy := f.hand.toy
	var pins: Array[Fighter] = []
	for at: Vector3 in [Vector3(0, 0, 4.0), Vector3(0.1, 0, 5.4), Vector3(-0.1, 0, 6.8)]:
		pins.append(fighter(at, PI))
	await step(0.3)
	await press(f, Fighter.PUNCH)
	await step(1.6)
	var down := pins.filter(func(pin: Fighter) -> bool: return pin.is_limp()).size()
	check(down == 3 and hits_by(&"toy_bowl") == 3, "%d pins down in one roll" % down)
	check(heard.has(&"toy_strike"), "strike!")
	check(is_instance_valid(toy) and toy.global_position.z > 6.0 and f.hand.toy == null, "the ball rolls on to %.1f m" % toy.global_position.z)
	check(f.state == Fighter.State.ACTIVE and not f.is_limp(), "whoever rolled it is fine")


func _again() -> void:
	await scene()
	var f := await holder(&"bowl")
	var toy := f.hand.toy
	for i in 3:
		await press(f, Fighter.PUNCH)
		await step(2.4)
		if i == 2:
			break
		check(is_instance_valid(toy) and toy.is_free() and toy.uses == 2 - i, "go %d done, the ball lies there" % (i + 1))
		f.spawn(Vector3(0, 0, -25), 0.0)
		f.hand.take(toy)
		await step(0.5)
	await step(9.0)
	check(not is_instance_valid(toy) and heard.has(&"toy_break"), "after the third it falls apart")


func _guard() -> void:
	await scene()
	var f := await holder(&"bowl")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	b.intent.guard = true
	await step(0.6)
	await press(f, Fighter.PUNCH)
	await step(1.6)
	check(not b.is_limp() and b.state == Fighter.State.ACTIVE, "a guard stops it")
	b.intent.guard = false


func _wall() -> void:
	await scene()
	block(Vector3(0, 1.0, 5.0), Vector3(6, 2, 0.4))
	var f := await holder(&"bowl")
	var toy := f.hand.toy
	await press(f, Fighter.PUNCH)
	await step(1.2)
	check(toy.global_position.z < 4.7 and toy.global_position.y < 0.9 and toy.global_position.y > -0.5, "bounces off a wall")
	# Right up against one.
	await scene()
	block(Vector3(0, 1.0, 1.0), Vector3(6, 2, 0.4))
	f = await holder(&"bowl")
	toy = f.hand.toy
	await press(f, Fighter.PUNCH)
	await step(1.2)
	check(toy.global_position.z < 0.9 and toy.global_position.y > -0.6 and f.global_position.y > -0.1, "nor does it go through one from close by")


func _kicked() -> void:
	await scene()
	var f := fighter(Vector3.ZERO)
	var b := fighter(Vector3(0, 0, 4.5), PI)
	var toy := lay(&"bowl", Vector3(0, 0.05, 1.0))
	await step(0.8)
	toy.struck(f, &"kick", 7.0, toy.global_position, Vector3(0, 0, 1))
	await step(1.4)
	check(hits_by(&"toy_bowl") == 1 and hits[0].on == b and hits[0].by == f, "kicked, it rolls at people too (power %.1f)" % (hits[0].power if hits else 0.0))
