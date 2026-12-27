extends ToyRig
## Bubble wand: catches, floats, can be batted, and mashing gets you out sooner.


func run() -> void:
	var slow := await _caught(false)
	var quick := await _caught(true)
	check(quick < slow * 0.65, "mashing gets out in %.1f s instead of %.1f" % [quick, slow])
	await _bat()
	await _guard()
	await _empty()
	done()


func _caught(mash: bool) -> float:
	await scene()
	var f := await holder(&"wand")
	var b := fighter(Vector3(0, 0, 3.0), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	var inside := [0.0]
	var high := [0.0]
	var off := [0.0]
	await step(5.5, func(t: float) -> void:
		b.intent.punch = mash and fmod(t, 0.2) < 0.1
		if b.hand.trap:
			inside[0] += DT
			high[0] = maxf(high[0], b.center().y)
			off[0] = maxf(off[0], b.center().distance_to(b.hand.trap.global_position)))
	b.intent.punch = false
	check(hits_by(&"toy_bubble") == 1 and hits[0].by == f and high[0] > 1.2, "swallowed and floats up to %.1f m" % high[0])
	check(off[0] < 0.7, "stays inside (at most %.2f m off the middle)" % off[0])
	check(b.hand.trap == null and b.state == Fighter.State.ACTIVE and heard.has(&"toy_bubble_pop"), "out again, on their feet")
	return inside[0]


func _bat() -> void:
	await scene()
	var f := await holder(&"wand")
	var b := fighter(Vector3(0, 0, 2.2), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	for i in 200:
		await step(0.02)
		if b.hand.trap:
			break
	var from := b.center()
	await step(0.2)
	b.take_hit(f, &"kick", 7.0, b.center(), Vector3(1, 0, 0))
	await step(0.6)
	check(b.center().x - from.x > 2.0 and heard.has(&"toy_bubble_bat"), "batted %.1f m in 0.6 s" % (b.center().x - from.x))
	check(b.state != Fighter.State.KNOCKED_OUT, "without being hurt")


func _guard() -> void:
	await scene()
	var f := await holder(&"wand")
	var b := fighter(Vector3(0, 0, 3.0), PI)
	b.intent.guard = true
	await step(0.3)
	await press(f, Fighter.PUNCH)
	await step(2.0)
	check(b.hand.trap == null and hits_by(&"toy_bubble") == 0, "a guard bursts it")


func _empty() -> void:
	await scene()
	var f := await holder(&"wand")
	await press(f, Fighter.PUNCH)
	await step(4.0)
	check(heard.has(&"toy_bubble_pop") and get_tree().get_nodes_in_group(&"toy_bits").is_empty(), "an empty bubble pops by itself")
