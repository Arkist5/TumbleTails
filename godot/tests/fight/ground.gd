extends FightRig
## What the feet stand on, and what limp bodies lie on.


func run() -> void:
	await _stairs()
	await _ramp()
	await _platforms()
	await _pushes()
	await _drape()
	await _heap()
	done()


func _stairs() -> void:
	await fresh()
	for i in 5:
		block(Vector3(0, 0.175 * (i + 1), 2.0 + i * 0.6), Vector3(3, 0.35 * (i + 1), 0.6))
	block(Vector3(0, 0.875, 7), Vector3(3, 1.75, 4.4))
	block(Vector3(6, 0.3, 3), Vector3(3, 0.6, 2))
	var f := fighter(Vector3.ZERO)
	var g := fighter(Vector3(6, 0, 0))
	await step(0.2)
	var jolt := [0.0, 0]
	await step(2.0, func(_t: float) -> void:
		f.intent.move = Vector2(0, 1)
		g.intent.move = Vector2(0, 1)
		jolt[0] = maxf(jolt[0], f.body.worst_joint())
		jolt[1] += int(not f.is_grounded()))
	check(absf(f.global_position.y - 1.75) < 0.02 and f.global_position.z > 5.5, "walks up 0.35 m stairs to %.2f m, %.1f m along" % [f.global_position.y, f.global_position.z])
	check(jolt[1] < 4 and jolt[0] < 0.05, "never off the ground (%d ticks), joints %.3f" % [jolt[1], jolt[0]])
	check(g.global_position.y < 0.05 and g.global_position.z < 2.0, "a 0.6 m block stops them")
	jolt = [0.0, 0]
	await step(2.6, func(_t: float) -> void:
		f.intent.move = Vector2(0, -1)
		jolt[1] += int(not f.is_grounded()))
	check(f.global_position.y < 0.4, "and walks down again, %d ticks in the air" % jolt[1])


func _ramp() -> void:
	await fresh()
	var ramp := block(Vector3(0, 0, 5), Vector3(4, 0.4, 12))
	ramp.rotation.x = -deg_to_rad(28)
	var f := fighter(Vector3(0, 0, -1))
	await step(0.1)
	var up := [0]
	await step(2.0, func(t: float) -> void:
		f.intent.move = Vector2(0, 1)
		up[0] += int(t > 0.1 and not f.is_grounded()))
	var high := f.global_position.y
	check(high > 1.2 and up[0] < 4, "climbs a 28 degree ramp to %.2f m, %d ticks in the air" % [high, up[0]])
	f.intent.move = Vector2.ZERO
	await step(0.6)
	var stood := f.global_position
	await step(1.0)
	check(f.global_position.distance_to(stood) < 0.01, "and stands still on it")
	up[0] = 0
	await step(0.6, func(_t: float) -> void:
		f.intent.move = Vector2(0, -1)
		f.intent.run = true
		up[0] += int(not f.is_grounded()))
	check(up[0] < 4, "runs down without hopping: %d ticks in the air" % up[0])


func _slab(at: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3, 0.4, 3)
	body.add_child(shape)
	body.position = at
	world.add_child(body)
	return body


func _platforms() -> void:
	await fresh()
	var slab := _slab(Vector3(0, 2, 0))
	var f := fighter(Vector3(0.6, 2.2, 0.3))
	await step(0.2)
	var off := [0.0, 0]
	var where := func(t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 0.8), Vector3(sin(t * 1.6) * 2.5, 2.0 + sin(t * 2.2) * 1.2, 0))
	var started := slab.global_transform.affine_inverse() * f.global_position
	await step(4.0, func(t: float) -> void:
		slab.global_transform = where.call(t)
		off[0] = maxf(off[0], (slab.global_transform.affine_inverse() * f.global_position).distance_to(started))
		off[1] += int(not f.is_grounded()))
	check(off[0] < 0.15 and off[1] == 0, "rides a platform that slides, rises, sinks and turns: strays %.3f m" % off[0])
	f.intent.jump = true
	await step(0.05)
	check(f.velocity().length() > 6.0, "a jump leaves with the platform's own speed too")
	f.intent.jump = false
	await step(1.0)
	slab.free()
	await step(1.2)
	check(f.global_position.y < 0.01 and f.is_grounded(), "and lands when it is gone")


func _pushes() -> void:
	await fresh()
	var f := fighter(Vector3.ZERO)
	var left := fighter(Vector3(-4, 0, 0))
	var right := fighter(Vector3(4, 0, 0))
	var calm := fighter(Vector3(0, 0, -5))
	await step(0.1)
	for animal in [left, right, calm]:
		animal.hurt.knock_out(4.0, null)
	await step(0.6)
	# A knockout is still toppling backwards here. How far the chest rolls
	# along Z varies between physics builds, even with no wind. Blow across
	# the fall in both directions and compare with an unforced animal.
	var a := left.body.mass_center().x
	var b := right.body.mass_center().x
	var c := calm.body.mass_center().x
	await step(1.0, func(_t: float) -> void:
		f.push(Vector3(0, 0, 12))
		left.push(Vector3.LEFT * 12.0)
		right.push(Vector3.RIGHT * 12.0))
	check(f.global_position.z > 0.4 and f.global_position.z < 3.0, "wind moves someone standing %.2f m in a second" % f.global_position.z)
	var drift := calm.body.mass_center().x - c
	var west := a - left.body.mass_center().x
	var east := right.body.mass_center().x - b
	check(west > 0.5 and west + drift > 0.5, "limp in a left gust %.2f m, calm drift %+.2f m" % [west, drift])
	check(east > 0.5 and east - drift > 0.5, "limp in a right gust %.2f m, calm drift %+.2f m" % [east, drift])
	await step(0.3, func(_t: float) -> void: f.push(Vector3.UP * 45.0))
	check(f.global_position.y > 0.5, "an updraft lifts them %.2f m" % f.global_position.y)


func _drape() -> void:
	await fresh()
	block(Vector3(0, 0.8, 0), Vector3(5, 1.6, 0.5))
	var f := fighter(Vector3(0, 2.4, -0.5), 0.0)
	await step(0.01)
	f.hurt.knock_out(4.2, null)
	f.body.fling(Vector3(0, 0, 1.0), Vector3(4.5, 0, 0))
	await step(3.0)
	var low := 9.0
	var high := 0.0
	var fast := 0.0
	for part in f.body.bodies:
		low = minf(low, part.global_position.y)
		high = maxf(high, part.global_position.y)
		fast = maxf(fast, part.linear_velocity.length())
	check(f.body.worst_joint() < 0.05 and fast < 0.4, "limp over a wall: lowest %.2f, highest %.2f m, %.2f m/s, joints %.3f" % [low, high, fast, f.body.worst_joint()])


func _heap() -> void:
	await fresh()
	var crew: Array[Fighter] = []
	for i in 8:
		crew.append(fighter(Vector3(sin(i * 2.4) * 0.35, 0.3 + i * 1.7, cos(i * 2.4) * 0.35), i * 1.1))
	await step(0.01)
	for f in crew:
		f.hurt.knock_out(4.2, null)
	var worst := [0.0, 0.0, 0.0, 9.0]
	await step(4.0, func(t: float) -> void:
		for f in crew:
			worst[0] = maxf(worst[0], f.body.worst_joint())
			for part in Ragdoll.COUNT:
				var b := f.body.bodies[part]
				worst[1] = maxf(worst[1], b.linear_velocity.length())
				worst[3] = minf(worst[3], b.global_position.y - f.body.radius(part))
				if t > 3.6:
					worst[2] = maxf(worst[2], b.linear_velocity.length()))
	check(worst[0] < 0.15 and worst[1] < 26.5, "eight fall in a heap: joints %.3f m, fastest %.1f m/s" % [worst[0], worst[1]])
	check(worst[3] > -0.1, "nobody is pressed into the floor: %.3f m" % worst[3])
	check(worst[2] < 0.8, "the heap settles: %.2f m/s at most" % worst[2])
	await step(3.0)
	var up := 0
	for f in crew:
		up += int(f.state == Fighter.State.ACTIVE)
	check(up == 8, "%d of 8 climb out of it" % up)
