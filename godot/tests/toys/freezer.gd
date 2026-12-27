extends ToyRig
## Freeze ray: an animal in a block of ice, what can be done with that, and a slippery floor when it misses.


func run() -> void:
	var slow := await _frozen(false)
	var quick := await _frozen(true)
	check(quick < slow * 0.7, "mashing gets out in %.1f s instead of %.1f" % [quick, slow])
	await _puck()
	await _smashed()
	await _over_the_edge()
	await _guard()
	await _miss()
	await _asleep()
	done()


func _freeze(far := 3.0) -> Array[Fighter]:
	var f := await holder(&"freezer")
	var b := fighter(Vector3(0, 0, far), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	for i in 100:
		await step(0.02)
		if b.hand.trap:
			break
	return [f, b]


func _frozen(mash: bool) -> float:
	await scene()
	var two := await _freeze()
	var b := two[1]
	check(b.hand.trap is ToyIce and hits_by(&"toy_freezer") == 1 and hits[0].by == two[0], "frozen")
	var fit := b.hand.trap.global_transform.affine_inverse() * b.body.bodies[Ragdoll.HEAD].global_position
	var off := [0.0]
	var inside := [0.0]
	var low := [9.0]
	await step(4.0, func(t: float) -> void:
		b.intent.punch = mash and fmod(t, 0.2) < 0.1
		if b.hand.trap:
			inside[0] += DT
			var ice := b.hand.trap
			off[0] = maxf(off[0], b.body.bodies[Ragdoll.HEAD].global_position.distance_to(ice.global_transform * fit) if inside[0] > 0.1 else 0.0)
			low[0] = minf(low[0], ice.global_basis.y.y))
	b.intent.punch = false
	check(off[0] < 0.12 and low[0] > 0.99, "stiff as a board (moves %.2f m), standing up" % off[0])
	check(b.hand.trap == null and b.state == Fighter.State.ACTIVE and heard.has(&"toy_ice_break"), "out again, on their feet")
	return inside[0]


func _puck() -> void:
	await scene()
	var two := await _freeze(2.4)
	var c := fighter(Vector3(5.0, 0, 2.6), PI)
	await step(0.3)
	var from := two[1].center()
	two[1].take_hit(two[0], &"kick", 8.0, two[1].center(), Vector3(1, 0, 0))
	await step(0.8)
	check(two[1].center().x - from.x > 2.0, "kicked, it slides %.1f m in 0.8 s" % (two[1].center().x - from.x))
	check(hits_by(&"toy_ice") == 1 and hits[-1].on == c and hits[-1].by == two[0], "over whoever is in the way, power %.1f" % hits[-1].power)
	check(two[1].hurt.gathered < 0.5 if &"gathered" in two[1].hurt else true, "without hurting the one inside")


func _smashed() -> void:
	await scene()
	block(Vector3(5.5, 1.5, 2.4), Vector3(0.4, 3, 8))
	var two := await _freeze(2.4)
	await step(0.2)
	two[1].take_hit(two[0], &"haymaker", 12.0, two[1].center(), Vector3(1, 0, 0))
	await step(0.8)
	check(two[1].hand.trap == null and heard.has(&"toy_ice_break") and hits_by(&"toy_ice") == 1, "a wall breaks it")


func _over_the_edge() -> void:
	await fresh(9.0)
	hits.clear()
	heard.clear()
	var two := await _freeze(2.4)
	await step(0.2)
	var out := [false]
	Bus.fell_out.connect(func(who: Fighter, by: Fighter) -> void: out[0] = who == two[1] and by == two[0], CONNECT_ONE_SHOT)
	two[1].take_hit(two[0], &"kick", 8.0, two[1].center(), Vector3(0, 0, 1))
	await step(3.0)
	check(two[1].global_position.y < -2.0 or two[1].state == Fighter.State.OUT, "it slides off the edge")
	print("  told of a fall: ", out[0])


func _guard() -> void:
	await scene()
	var f := await holder(&"freezer")
	var b := fighter(Vector3(0, 0, 3.0), PI)
	b.intent.guard = true
	await step(0.6)
	await press(f, Fighter.PUNCH)
	await step(1.0)
	check(b.hand.trap == null and f.hand.trap == null, "a guard shatters it")
	# Raised at the last moment it goes back.
	await scene()
	f = await holder(&"freezer")
	b = fighter(Vector3(0, 0, 4.0), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	for i in 120:
		await step(DT)
		var shots := get_tree().get_nodes_in_group(&"toy_bits")
		if shots and (shots[0] as Node3D).global_position.distance_to(b.center()) < 1.6:
			b.intent.guard = true
			break
	await step(1.0)
	b.intent.guard = false
	check(b.hand.trap == null and f.hand.trap is ToyIce, "a perfect guard sends it back")


func _miss() -> void:
	await scene()
	var f := await holder(&"freezer")
	await press(f, Fighter.PUNCH)
	await step(2.0)
	var bits := get_tree().get_nodes_in_group(&"toy_bits").filter(func(bit: Node) -> bool: return bit is ToySlick)
	check(bits.size() == 1, "a miss leaves a slippery patch")
	if bits.is_empty():
		return
	var at: Vector3 = (bits[0] as Node3D).global_position
	var slides := []
	for on: bool in [false, true]:
		var b := fighter(at + (Vector3.ZERO if on else Vector3(12, 0, 0)) + Vector3(0, 0, -1.2))
		await step(0.3)
		b.driver.flow = Vector3(0, 0, 5)
		var from := b.global_position.z
		await step(0.6)
		slides.append(b.global_position.z - from)
	check(slides[1] > slides[0] * 1.6, "people slide %.1f m on it instead of %.1f" % [slides[1], slides[0]])
	await step(ToyTuning.SLICK.lasts)
	check(get_tree().get_nodes_in_group(&"toy_bits").is_empty(), "and it melts")


func _asleep() -> void:
	await scene()
	var f := await holder(&"freezer")
	var b := fighter(Vector3(0, 0, 2.0), PI)
	await step(0.3)
	b.take_hit(f, &"haymaker", 12.0, b.center(), Vector3(0, 0.1, 1).normalized())
	await step(1.6)
	await press(f, Fighter.PUNCH)
	await step(4.5)
	check(b.hand.trap == null, "nobody is stuck in there for good")
	await step(3.0)
	check(b.state == Fighter.State.ACTIVE, "and gets up again")
