extends FightRig
## A seeded mess of eight, with things to throw, watched every tick. `-- seed=3` tries another one.


func run() -> void:
	limit = 400.0
	await fresh(22.0)
	for wall: Array in [[Vector3(0, 1, 9), Vector3(20, 2, 1)], [Vector3(0, 1, -9), Vector3(20, 2, 1)], [Vector3(9, 1, 0), Vector3(1, 2, 20)], [Vector3(-9, 1, 0), Vector3(1, 2, 20)]]:
		block(wall[0], wall[1])
	block(Vector3(0, 0.5, 0), Vector3(3, 1, 3))
	crate(Vector3(3, 0.5, 3), 0.7, 9.0)
	crate(Vector3(-3, 0.5, 3), 0.6, 5.0)
	var crew: Array[Fighter] = []
	for i in 8:
		var turn := TAU * i / 8.0
		var f := fighter(Vector3(cos(turn) * 4.0, 0, sin(turn) * 4.0), 0.0, i > 1)
		crew.append(f)
	var tally := {hit = 0, ko = 0, woke = 0, grabbed = 0, released = 0, thrown = 0, out = 0, blocked = 0}
	Bus.hit.connect(func(_a: Fighter, _b: Fighter, _c: StringName, _d: float, _e: Vector3, _f: Vector3) -> void: tally.hit += 1)
	Bus.knocked_out.connect(func(_a: Fighter, _b: Fighter, _c: float) -> void: tally.ko += 1)
	Bus.woke.connect(func(_a: Fighter) -> void: tally.woke += 1)
	Bus.grabbed.connect(func(_a: Fighter, _b: Node3D) -> void: tally.grabbed += 1)
	Bus.released.connect(func(_a: Fighter, _b: Node3D) -> void: tally.released += 1)
	Bus.thrown.connect(func(_a: Fighter, _b: Node3D, _c: float) -> void: tally.thrown += 1)
	Bus.fell_out.connect(func(_a: Fighter, _b: Fighter) -> void: tally.out += 1)
	Bus.blocked.connect(func(_a: Fighter, _b: Fighter, _c: float, _d: Vector3, _e: bool) -> void: tally.blocked += 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for word in OS.get_cmdline_user_args():
		if word.begins_with("seed="):
			rng.seed = word.trim_prefix("seed=").to_int()
	var plan: Array = []
	for f in crew:
		plan.append({until = 0.0, act = 0})
	var fast := 0.0
	var gap := 0.0
	var gap_what := ""
	var low := 9.0
	var low_what := ""
	var over := {}
	var stuck := 0.0
	var idle: PackedFloat32Array = [0, 0, 0, 0, 0, 0, 0, 0]
	var loose_ticks := 0
	var broken := 0
	var why := {}
	var seconds := 60.0
	for tick in roundi(seconds / DT):
		var t := tick * DT
		for k in 8:
			var f := crew[k]
			var p: Dictionary = plan[k]
			if t >= p.until:
				p.until = t + rng.randf_range(0.15, 0.7)
				p.act = rng.randi_range(0, 9)
				p.run = rng.randf() < 0.35
				p.foe = crew[rng.randi_range(0, 7)]
			var i := f.intent
			var foe: Fighter = p.foe
			var way := foe.center() - f.center()
			i.move = Vector2(way.x, way.z).normalized() if foe != f else Vector2.ZERO
			i.run = p.run
			i.jump = p.act == 0 and fmod(t, 0.3) < 0.15
			i.punch = p.act == 1 and fmod(t, 0.3) < 0.1 or p.act == 2 or p.act == 6 and p.until - t < 0.1
			i.kick = p.act == 3
			i.headbutt = p.act == 4
			i.grab = p.act >= 5 and p.act <= 7
			i.guard = p.act == 8
		await get_tree().physics_frame
		var any := false
		for k in 8:
			var f := crew[k]
			if f.state == Fighter.State.OUT:
				over.erase(f)
				f.spawn(Vector3(rng.randf_range(-5, 5), 2, rng.randf_range(-5, 5)), 0.0)
				continue
			var apart := f.body.worst_joint()
			if apart > gap:
				gap = apart
				gap_what = "%s at %.1f s" % [Fighter.State.keys()[f.state], t]
			if apart > 0.12:
				broken += 1
				var by := f.held_by()
				var key := "%s%s%s joint %s" % [Fighter.State.keys()[f.state], (" held, drag %s hoist %.1f pins %s%s" % [by.grip._dragging, by.grip._hoist(), by.grip._pins[0].is_valid(), by.grip._pins[1].is_valid()]) if by else "", " holding" if f.holding() else "", Ragdoll.BONES[f.body.worst_part()]]
				why[key] = why.get(key, 0) + 1
			for part in Ragdoll.COUNT:
				var b := f.body.bodies[part]
				fast = maxf(fast, b.linear_velocity.length())
				if not b.global_position.is_finite():
					check(false, "a body went nowhere")
					done()
					return
				var under := b.global_position.y - f.body.radius(part)
				# Over the wall and off the edge is fair; through the floor is not.
				if maxf(absf(b.global_position.x), absf(b.global_position.z)) > 9.5:
					if b.global_position.y > 1.5:
						over[f] = true
					elif under < -0.35 and not over.has(f):
						check(false, "%s left the yard without going over the wall" % Fighter.State.keys()[f.state])
						over[f] = true
				elif under < low:
					low = under
					low_what = "%s %s%s" % [Fighter.State.keys()[f.state], Ragdoll.BONES[part], " held" if f.held_by() else ""]
			var down := f.is_limp() or f.state == Fighter.State.RECOVERING
			idle[k] = idle[k] + DT if down else 0.0
			stuck = maxf(stuck, idle[k])
			any = any or down
		loose_ticks += int(any)
	print("       ", tally)
	if broken:
		print("       loose joints: ", why)
	check(tally.hit > 60 and tally.ko > 10 and tally.grabbed > 10 and tally.thrown > 3, "plenty happened")
	check(fast < 45.0, "fastest body %.1f m/s" % fast)
	check(gap < 0.35 and broken < 120, "widest joint gap %.3f m (%s), %d of %d samples over 0.12" % [gap, gap_what, broken, roundi(seconds / DT) * 8])
	check(low > -0.35, "lowest limb %.2f m (%s)" % [low, low_what])
	check(stuck < 9.0, "longest anyone was down: %.1f s" % stuck)
	check(tally.out < 4, "%d fell through or over the walls" % tally.out)
	for f in crew:
		f.intent = Intent.new()
	await step(8.0)
	var up := 0
	for f in crew:
		up += int(f.state == Fighter.State.ACTIVE and f.body.tone > 0.99 and f.holding() == null and f.held_by() == null)
	check(up == 8, "%d of 8 standing eight seconds later" % up)
	done()
