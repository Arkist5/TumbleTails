extends ToyRig
## Rocket: rides, steers, clears gaps, knocks people over, explodes on walls, and flies on alone.


func run() -> void:
	await _ride()
	await _steer()
	await _gap()
	await _saves()
	await _wall()
	await _alone()
	await _hit_off()
	done()


func _ride() -> void:
	await scene()
	var f := await holder(&"rocket")
	var b := fighter(Vector3(0, 0, 7.0), PI)
	await step(0.2)
	await press(f, Fighter.PUNCH)
	var high := [0.0]
	await step(1.4, func(_t: float) -> void: high[0] = maxf(high[0], f.global_position.y))
	check(hits_by(&"toy_rocket") == 1 and b.state == Fighter.State.KNOCKED_OUT, "knocks out whoever is in the way")
	check(f.global_position.z > 7.5 and f.state == Fighter.State.ACTIVE, "and goes on (%.1f m)" % f.global_position.z)
	check(high[0] > 0.25 and high[0] < 0.9, "just over the floor (%.2f m)" % high[0])
	await step(2.0)
	check(f.hand.toy == null and f.state == Fighter.State.ACTIVE and f.is_grounded() and heard.has(&"toy_rocket_out"), "burns out and lets its rider down gently after %.1f m" % f.global_position.z)


func _steer() -> void:
	await scene()
	var f := await holder(&"rocket")
	await press(f, Fighter.PUNCH)
	f.intent.move = Vector2(1, 0)
	await step(1.5)
	check(f.global_position.x > 6.0 and absf(angle_difference(f.facing, PI / 2)) < 0.2, "turns to where the stick points (%.1f m across)" % f.global_position.x)
	f.intent.move = Vector2.ZERO


func _gap() -> void:
	await fresh(8.0)
	heard.clear()
	hits.clear()
	block(Vector3(0, -0.5, 16.0), Vector3(8, 1, 12))
	var f := await holder(&"rocket")
	await press(f, Fighter.PUNCH)
	await step(3.0)
	check(f.global_position.z > 10.0 and f.global_position.y > -0.2, "flies over a gap of 6 m")


func _saves() -> void:
	await fresh(8.0)
	heard.clear()
	block(Vector3(0, -0.5, -20.0), Vector3(1, 1, 1))
	var f := await holder(&"rocket", Vector3(0, 0, 3.0), PI)
	# Thrown over the edge backwards, still facing home.
	f.spawn(Vector3(0, -0.6, 6.5), PI)
	give(f, &"rocket")
	await step(0.15)
	f.intent.punch = true
	f.intent.jump = true
	await step(0.1)
	f.intent.punch = false
	await step(1.2)
	check(f.global_position.y > -0.3, "used in the air it carries you home (%.1f m high)" % f.global_position.y)
	f.intent.jump = false


func _wall() -> void:
	await scene()
	block(Vector3(0, 1.5, 6.0), Vector3(6, 3, 0.4))
	var f := await holder(&"rocket")
	var b := fighter(Vector3(1.4, 0, 5.0), PI)
	await step(0.2)
	await press(f, Fighter.PUNCH)
	await step(1.1)
	check(heard.has(&"toy_rocket_bang") and f.hand.toy == null, "a wall: boom")
	check(f.is_limp() and b.is_limp(), "rider and bystander go flying")
	await step(2.5)
	check(f.state == Fighter.State.ACTIVE, "the rider is up again first")


func _alone() -> void:
	await scene()
	var f := await holder(&"rocket")
	var b := fighter(Vector3(0, 0, 10.0), PI)
	await step(0.2)
	await press(f, Fighter.PUNCH)
	await step(0.55)
	await press(f, Fighter.PUNCH)
	await step(0.2)
	check(f.global_position.y > 0.5 and f.hand.toy == null, "punch again and you hop off")
	await step(1.2)
	check(b.state == Fighter.State.KNOCKED_OUT and heard.has(&"toy_rocket_bang") and hits[-1].by == f, "it flies on alone and goes off at %.1f m" % 10.0)
	check(f.state == Fighter.State.ACTIVE and f.global_position.z < 6.5, "its rider stayed behind")
	check(get_tree().get_nodes_in_group(&"toy_bits").is_empty(), "nothing is left")


func _hit_off() -> void:
	await scene()
	var f := await holder(&"rocket")
	var b := fighter(Vector3(5, 0, 5), PI)
	await press(f, Fighter.PUNCH)
	await step(0.6)
	f.take_hit(b, &"haymaker", 12.0, f.center(), Vector3(1, 0.3, 0).normalized())
	await step(0.5)
	check(f.state == Fighter.State.KNOCKED_OUT and f.hand.toy == null and f.motion.playing() != &"toy_ride", "knocked off it")
