extends FightRig
## Following: quiet at rest, close on the pose while running, whole after a fall.


func _gap(f: Fighter) -> float:
	var worst := 0.0
	for part in Ragdoll.COUNT:
		worst = maxf(worst, f.body.goal(part).distance_to(f.body.bodies[part].global_position))
	return worst


func run() -> void:
	await fresh()
	var f := fighter(Vector3.ZERO)
	await step(0.5)
	var worst := [0.0, 0.0, 0.0]
	await step(1.0, func(_t: float) -> void:
		worst[0] = maxf(worst[0], f.body.worst_joint())
		worst[1] = maxf(worst[1], _gap(f)))
	check(worst[1] < 0.012, "at rest the body is within %.4f m of the pose, joints %.4f" % [worst[1], worst[0]])
	worst = [0.0, 0.0, 0.0]
	f.intent.run = true
	await step(2.0, func(t: float) -> void:
		f.intent.move = Vector2(sin(t * 5.0), cos(t * 5.0))
		f.intent.jump = fmod(t, 0.9) < 0.2
		worst[0] = maxf(worst[0], f.body.worst_joint())
		worst[1] = maxf(worst[1], _gap(f)))
	check(worst[1] < 0.15, "running hard it is within %.3f m (one tick of travel is 0.059), joints %.4f" % [worst[1], worst[0]])
	check(worst[0] < 0.03, "joints hold while running")

	# A dead weight dropped from height onto the edge of a block.
	await fresh()
	block(Vector3(0, 1, 0), Vector3(1.2, 2, 3))
	f = fighter(Vector3(0.45, 4, 0), 0.3)
	await step(0.02)
	f.hurt.knock_out(4.2, null)
	worst = [0.0, 0.0, 0.0]
	var low := [9.0]
	await step(3.6, func(t: float) -> void:
		worst[0] = maxf(worst[0], f.body.worst_joint())
		for part in Ragdoll.COUNT:
			var b := f.body.bodies[part]
			low[0] = minf(low[0], b.global_position.y - f.body.radius(part))
			worst[1] = maxf(worst[1], b.linear_velocity.length())
			if t > 3.0:
				worst[2] = maxf(worst[2], b.linear_velocity.length()))
	check(worst[0] < 0.09, "falling 4 m the worst joint gap is %.3f m" % worst[0])
	check(low[0] > -0.06, "nothing sinks into the floor: %.3f m" % low[0])
	check(worst[2] < 0.35, "it comes to rest: %.3f m/s after three seconds" % worst[2])
	await _rising(1.0, "face down")
	await _rising(-1.0, "on the back")
	await _striking()
	done()


## Getting up starts from the pose on the ground: nothing may jump, and the body has to keep up.
func _rising(side: float, what: String) -> void:
	await fresh()
	var f := fighter(Vector3.ZERO, 0.4)
	await step(0.1)
	f.hurt.knock_out(1.4, null)
	var way := f.forward() * side
	f.body.fling(way * 0.8, Vector3(way.z, 0, -way.x) * 3.0)
	for i in 480:
		await step(DT)
		if f.state == Fighter.State.RECOVERING:
			break
	var worst := [0.0, 0.0, 0.0]
	var down := [f.body.chest_forward().y < 0.0]
	var was := []
	for b in f.body.bodies:
		was.append(b.global_position)
	var took := [0.0]
	var low := [9.0]
	await step(1.4, func(t: float) -> void:
		if f.state == Fighter.State.RECOVERING:
			took[0] = t
		for part in Ragdoll.COUNT:
			var now := f.body.bodies[part].global_position
			low[0] = minf(low[0], now.y - f.body.radius(part))
			worst[0] = maxf(worst[0], now.distance_to(was[part]))
			was[part] = now
		if t > 0.3:
			worst[1] = maxf(worst[1], _gap(f)))
	check(down[0] == (side > 0.0) and worst[0] < 0.1 and worst[1] < 0.1, "gets up %s in %.2f s: %.3f m in one tick at most, body within %.3f m of the pose" % [what, took[0], worst[0], worst[1]])
	check(low[0] > -0.06, "without sinking in: %.3f m" % low[0])


## The bodies stay on the animation through every move thrown at the air.
func _striking() -> void:
	await fresh()
	var f := fighter(Vector3.ZERO)
	await step(0.3)
	for move: StringName in Tuning.ATTACKS:
		f.strikes.begin(move, Vector3.ZERO)
		var worst := [0.0]
		await step(1.0, func(_t: float) -> void: worst[0] = maxf(worst[0], _gap(f) - f.velocity().length() * DT))
		check(worst[0] < 0.1, "%s: body within %.3f m of the pose" % [move, worst[0]])
