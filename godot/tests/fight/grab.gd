extends FightRig
## Throw lengths, escapes, props, ledges and hanging.


func _throw(out: bool, wind := 0.0, drag := false) -> Array:
	await fresh()
	var a := fighter(Vector3.ZERO, 0.0)
	var b := fighter(Vector3(0, 0, 1.1), PI)
	await step(0.2)
	if out:
		b.hurt.knock_out(4.2, null)
		await step(0.9)
	a.stamina = 100.0
	var held := [false, 0.0, 0.0]
	var release := 1.3 + wind
	await step(release, func(t: float) -> void:
		var gap := b.center() - a.center()
		a.intent.move = Vector2(gap.x, gap.z).normalized() * 0.7 if not a.holding() else Vector2.ZERO
		a.intent.grab = true
		a.intent.kick = drag and t < 0.6
		a.intent.run = wind > 0.0 and t > 1.0
		held[0] = held[0] or a.holding() == b
		held[1] = maxf(held[1], b.center().y))
	var from := a.global_position
	var way := a.forward()
	a.intent.punch = true
	await step(0.05)
	a.intent.punch = false
	a.intent.grab = false
	a.intent.run = false
	var t := 0.0
	var still := 0.0
	while t < 6.0 and still < 0.12:
		await get_tree().physics_frame
		t += DT
		still = still + DT if b.body.mean_velocity().length() < 0.5 else 0.0
	var landed := b.global_position - from
	landed.y = 0.0
	return [held[0], held[1], landed.length(), landed.normalized().dot(way), a, b, t]


func _settled(f: Fighter) -> bool:
	return f.state == Fighter.State.ACTIVE and f.holding() == null and f.held_by() == null and f.body.tone > 0.99 and not f.body.limp


func run() -> void:
	var r: Array = await _throw(true)
	check(r[0] and r[1] > 1.4, "a sleeping rival is hoisted to %.2f m" % r[1])
	check(r[2] > 5.5 and r[2] < 8.5 and r[3] > 0.9, "thrown %.1f m, straight to %.2f, still after %.1f s" % [r[2], r[3], r[6]])
	await step(5.0)
	check(_settled(r[4]) and _settled(r[5]), "both are themselves again afterwards")
	var plain: float = r[2]
	r = await _throw(true, 1.2)
	check(r[2] > plain + 0.8 and r[2] < 13.0, "wound up: %.1f m" % r[2])
	r = await _throw(false)
	check(r[0] and r[2] > 4.0 and r[2] < 8.5, "an awake rival is hoisted to %.2f and thrown %.1f m" % [r[1], r[2]])
	r = await _throw(true, 0.0, true)
	check(r[0] and r[1] < 1.2, "held by a leg they stay low (%.2f m) and go %.1f m" % [r[1], r[2]])

	# Letting go, and wriggling out.
	await fresh()
	var a := fighter(Vector3.ZERO, 0.0)
	var b := fighter(Vector3(0, 0, 1.0), PI)
	await step(0.2)
	a.intent.grab = true
	await step(0.9)
	check(b.held_by() == a and b.state == Fighter.State.HELD, "held")
	check(not b.grip.can_break(true), "late in the lift the cue returns to wriggling")
	a.intent.grab = false
	await step(2.2)
	check(_settled(a) and _settled(b), "letting go leaves both free")
	a.intent.grab = true
	var free_at := [0.0]
	await step(2.0, func(t: float) -> void:
		b.intent.jump = b.held_by() != null and fmod(t, 0.16) < 0.08
		if b.held_by() == null and t > 0.6 and free_at[0] == 0.0:
			free_at[0] = t)
	check(free_at[0] > 0.0 and free_at[0] < 1.9, "struggling breaks a hold by %.2f s" % free_at[0])
	a.intent.grab = false
	b.intent.jump = false

	# The badge gives an awake player a beat to read the counter.
	# A late press or empty stamina must never offer a free escape.
	await fresh()
	a = fighter(Vector3.ZERO, 0.0)
	b = fighter(Vector3(0, 0, 1.0), PI)
	await step(0.2)
	a.intent.grab = true
	var lifted := false
	for i in 90:
		if b.held_by() == a:
			lifted = true
			break
		await step(DT)
	check(lifted and b.grip.can_break(true) and not b.grip.can_break(), "guard cue leads the lift")
	await step(.232)
	check(b.grip.can_break(), "guard cue lights while the counter is available")
	var reserve := b.stamina
	b.stamina = 13.
	check(not b.grip.can_break(true), "no counter hint without stamina")
	b.stamina = reserve
	b.intent.guard = true
	await step(.033)
	check(b.held_by() == null and not b.grip.can_break(true) and a.flinch>.1, "a timed block parts their paws")

	# Both hold on.
	await fresh()
	a = fighter(Vector3.ZERO, 0.0)
	b = fighter(Vector3(0, 0, 1.0), PI)
	await step(0.2)
	a.intent.grab = true
	b.intent.grab = true
	await step(0.5)
	check(a.holding() == b and b.holding() == a, "tug of war starts")
	a.intent.move = Vector2(0, -1)
	await step(1.0)
	check(a.global_position.z < -0.4 and b.global_position.z < 0.9, "the one who pulls wins ground: %.1f" % a.global_position.z)

	# Props.
	await fresh()
	a = fighter(Vector3.ZERO, 0.0)
	var box := crate(Vector3(0, 0.4, 1.1), 0.7, 9.0)
	await step(0.3)
	a.intent.grab = true
	await step(1.0)
	check(a.holding() == box and box.global_position.y > 0.9, "a crate is lifted to %.2f m" % box.global_position.y)
	var off := 0.0
	for paw: int in [Ragdoll.PAW_L, Ragdoll.PAW_R]:
		off = maxf(off, a.body.tip(paw).distance_to(Grip._surface(box, a.body.tip(paw))))
	check(off < 0.05 and box.global_basis.y.y > 0.98, "level, with both paws on it: %.3f m off" % off)
	a.intent.punch = true
	await step(1.2)
	var far := Vector2(box.global_position.x, box.global_position.z).length()
	check(a.holding() == null and far > 4.0, "and thrown %.1f m" % far)
	a.intent.punch = false
	a.intent.grab = false

	# A prop that breaks or burns in the paws is forgotten, and the paws work again.
	await fresh()
	a = fighter(Vector3.ZERO, 0.0)
	box = crate(Vector3(0, 0.4, 1.1), 0.7, 9.0)
	await step(0.3)
	a.intent.grab = true
	await step(1.0)
	var had := a.holding() == box
	box.queue_free()
	await step(0.3)
	a.intent.grab = false
	check(had and a.holding() == null and is_same(a.grip.prop, null), "a crate that is gone is let go of")
	await step(0.5)
	b = fighter(a.global_position + a.forward(), a.facing + PI)
	await step(0.2)
	a.intent.grab = true
	await step(0.9)
	check(a.holding() == b, "and somebody else can be grabbed after it")
	a.intent.grab = false

	# Ledge: jump at a wall too high to jump, hang, climb.
	await fresh()
	block(Vector3(0, 1.2, 3), Vector3(4, 2.4, 2))
	a = fighter(Vector3(0, 0, 0.6), 0.0)
	await step(0.2)
	var caught := [false]
	await step(1.0, func(t: float) -> void:
		a.intent.move = Vector2(0, 1)
		a.intent.jump = t < 0.3
		a.intent.grab = t > 0.2
		caught[0] = caught[0] or a.state == Fighter.State.HANGING)
	check(caught[0] and a.state == Fighter.State.HANGING, "hangs from a ledge 2.4 m up")
	a.intent.jump = true
	await step(0.1)
	a.intent = Intent.new()
	await step(0.9)
	check(a.global_position.y > 2.35, "and climbs up to %.2f m" % a.global_position.y)

	# Something that hangs.
	await fresh()
	var post := block(Vector3(0, 5, 1.4), Vector3.ONE * 0.3)
	var weight := crate(Vector3(0, 2.4, 1.4), 0.5, 80.0)
	weight.add_to_group(&"hang")
	var pin := PinJoint3D.new()
	pin.position = Vector3(0, 4.8, 1.4)
	world.add_child(pin)
	pin.node_a = pin.get_path_to(post)
	pin.node_b = pin.get_path_to(weight)
	a = fighter(Vector3.ZERO, 0.0)
	await step(0.2)
	var worst := [0.0]
	var hung := [0.0]
	await step(2.4, func(t: float) -> void:
		a.intent.move = Vector2(0, 1) if t < 0.5 else Vector2.ZERO
		a.intent.jump = t < 0.3
		a.intent.grab = t > 0.15
		if a.state == Fighter.State.HANGING:
			hung[0] += DT
		worst[0] = maxf(worst[0], a.body.worst_joint()))
	check(hung[0] > 1.5, "hangs from a chained weight for %.1f s, joints within %.3f m" % [hung[0], worst[0]])
	a.intent.grab = false
	await step(2.0)
	check(_settled(a), "and drops off cleanly")

	# What it holds vanishes. The joints have to go first: freed afterwards they crash the physics now and then.
	await fresh()
	weight = crate(Vector3(0, 2.4, 1.4), 0.5, 80.0)
	weight.freeze = true
	weight.add_to_group(&"hang")
	a = fighter(Vector3.ZERO, 0.0)
	await step(0.2)
	await step(1.4, func(t: float) -> void:
		a.intent.move = Vector2(0, 1) if t < 0.5 else Vector2.ZERO
		a.intent.jump = t < 0.3
		a.intent.grab = t > 0.15)
	var joined: bool = a.grip._pins.any(func(joint: RID) -> bool: return joint.is_valid())
	var after := [true]
	weight.tree_exited.connect(func() -> void: after[0] = a.grip._pins.any(func(joint: RID) -> bool: return joint.is_valid()))
	weight.queue_free()
	await step(0.3)
	check(joined and not after[0], "lets go of something just before it vanishes")
	a.intent.grab = false
	await step(2.0)
	check(_settled(a), "and is fine")
	done()
