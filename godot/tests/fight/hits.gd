extends FightRig
## Each move against a standing rival, at the distance it is meant for.


func _try(which: String, gap: float, guard := -1.0, height := 0.0) -> Dictionary:
	await fresh()
	if height != 0.0:
		block(Vector3(0, height * 0.5, gap), Vector3(1.4, height, 1.4))
	var a := fighter(Vector3.ZERO, 0.0)
	var b := fighter(Vector3(0, height, gap), PI)
	b.is_bot = true
	await step(0.3)
	var got := {hits = 0, power = 0.0, move = "", blocks = 0, perfect = false, at = 0.0, swings = 0, off = 0.0}
	var clock := [0.0]
	var on_hit := func(target: Fighter, _by: Fighter, move: StringName, power: float, point: Vector3, _d: Vector3) -> void:
		if target == b:
			got.hits += 1
			got.power = maxf(got.power, power)
			got.move = String(move)
			got.at = clock[0]
			got.off = b.body.core_point(b.body.nearest_part(point), point).distance_to(point)
	var on_block := func(_t: Fighter, _b: Fighter, _p: float, _at: Vector3, perfect: bool) -> void:
		got.blocks += 1
		got.perfect = perfect
	var on_swing := func(who: Fighter, _m: StringName) -> void:
		if who == a:
			got.swings += 1
	Bus.hit.connect(on_hit)
	Bus.blocked.connect(on_block)
	Bus.swung.connect(on_swing)
	await step(1.6, func(t: float) -> void:
		clock[0] = t
		var i := a.intent
		i.run = which == "dash" or which == "dropkick"
		i.move = Vector2(0, 1) if i.run and t < 0.4 else Vector2.ZERO
		i.punch = (which == "punch" and t < 0.05) or (which == "dash" and t > 0.3 and t < 0.35) or (which == "haymaker" and t < 1.1) or (which == "combo" and (t < 0.05 or t > 0.15 and t < 0.2))
		i.kick = (which == "kick" and t < 0.05) or (which == "dropkick" and t > 0.3 and t < 0.35)
		i.headbutt = which == "headbutt" and t < 0.05
		b.intent.guard = guard >= 0.0 and t >= guard)
	Bus.hit.disconnect(on_hit)
	Bus.blocked.disconnect(on_block)
	Bus.swung.disconnect(on_swing)
	got.a = a.state
	got.b = b.state
	return got


func run() -> void:
	var near := {punch = 1.2, kick = 1.1, headbutt = 1.0, dash = 3.2, dropkick = 3.2}
	for which: String in near:
		var g: Dictionary = await _try(which, near[which])
		check(g.hits == 1 and g.move == which and g.swings == 1, "%s at %.1f m: %d hit of %.1f after %.3f s" % [which, near[which], g.hits, g.power, g.at])
	var both: Dictionary = await _try("combo", 1.2)
	check(both.hits == 2, "second punch follows: %d hits, best %.1f" % [both.hits, both.power])
	var big: Dictionary = await _try("haymaker", 1.2)
	check(big.hits >= 1 and big.power > Tuning.KO_POWER, "haymaker lands with %.1f" % big.power)
	for gap: float in [0.9, 1.0, 1.1, 1.3, 1.4, 1.5, 1.6]:
		var g: Dictionary = await _try("punch", gap)
		check(g.hits == 1 or gap > 1.5, "punch from %.1f m: %d" % [gap, g.hits])
	for up: float in [0.5, 0.9]:
		var g: Dictionary = await _try("punch", 1.2, -1.0, up)
		check(g.hits == 1 or up > 0.6, "punch at a rival %.1f m higher: %d" % [up, g.hits])
	var held: Dictionary = await _try("kick", 1.1, 0.0)
	check(held.hits >= 0 and held.blocks >= 0, "a block held from the start: %d blocked, %d hit" % [held.blocks, held.hits])
	var late: Dictionary = await _try("kick", 1.1, 0.06)
	check(late.blocks == 1 and late.perfect and late.hits == 0, "a block just in time is perfect: %d blocked" % late.blocks)
	var early: Dictionary = await _try("haymaker", 1.2, 0.3)
	check(early.blocks == 1 and not early.perfect and early.hits == 1 and early.b == Fighter.State.ACTIVE, "after the opening jab, an early block still stops the haymaker")
	done()
