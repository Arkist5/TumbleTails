extends ToyRig
## Magnet: reels people in, robs them of their toy, and fires them off again. A guard digs its heels in.


func run() -> void:
	await _pull_and_push()
	await _guard()
	await _rob()
	await _things()
	await _wall()
	await _uses()
	done()


func _pull_and_push() -> void:
	await scene()
	var f := await holder(&"magnet")
	var b := fighter(Vector3(0, 0, 5.0), PI)
	await step(0.3)
	b.intent.move = Vector2(0, 1)
	f.intent.punch = true
	var least := [9.0]
	await step(1.3, func(_t: float) -> void: least[0] = minf(least[0], b.center().distance_to(f.center())))
	check(least[0] < 1.7 and least[0] > 0.6, "somebody running away from 5 m ends up at %.1f m" % least[0])
	check(b.state == Fighter.State.ACTIVE and heard.has(&"toy_magnet_hum"), "still on their feet")
	b.intent.move = Vector2.ZERO
	f.intent.punch = false
	await step(0.7)
	check(hits_by(&"toy_magnet") == 1 and b.global_position.z > 3.0, "and is fired off again: %.1f m after 0.7 s" % b.global_position.z)
	check(f.hand.toy and f.hand.toy.uses == 2 and not f.hand.toy.busy, "ready for the next go")


func _guard() -> void:
	await scene()
	var f := await holder(&"magnet")
	var b := fighter(Vector3(0, 0, 4.5), PI)
	b.intent.guard = true
	await step(0.3)
	await press(f, Fighter.PUNCH, 1.2)
	check(b.center().distance_to(f.center()) > 2.6, "a guard only slides to %.1f m" % b.center().distance_to(f.center()))


func _rob() -> void:
	await scene()
	var f := await holder(&"magnet")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	await step(0.2)
	var prize := give(b, &"mallet")
	await step(0.8)
	f.intent.punch = true
	await step(1.0)
	check(b.hand.toy == null and heard.has(&"toy_magnet_snatch"), "their toy jumps out of the paw")
	check(prize.global_position.distance_to(f.global_position) < 1.7, "and comes over (%.1f m)" % prize.global_position.distance_to(f.global_position))
	f.intent.punch = false
	await step(0.2)


func _things() -> void:
	await scene()
	var f := await holder(&"magnet")
	var box := crate(Vector3(0, 0.3, 4.0), 0.6, 3.0)
	await step(0.3)
	f.intent.punch = true
	await step(1.0)
	var near := box.global_position.distance_to(f.global_position)
	f.intent.punch = false
	await step(0.6)
	check(near < 2.2 and box.global_position.z > 4.0, "a box is fetched to %.1f m and shot off to %.1f" % [near, box.global_position.z])


func _wall() -> void:
	await scene()
	block(Vector3(0, 1.5, 2.2), Vector3(6, 3, 0.3))
	var f := await holder(&"magnet")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH, 1.0)
	check(b.global_position.z > 3.8, "nothing comes through a wall")


func _uses() -> void:
	await scene()
	var f := await holder(&"magnet")
	for i in 3:
		await press(f, Fighter.PUNCH, 0.5)
		await step(0.8)
	await step(0.3)
	check(f.hand.toy == null and heard.has(&"toy_break"), "three goes and it falls apart")
