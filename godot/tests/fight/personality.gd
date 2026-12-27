extends FightRig
## A real wind-up, a wall, a hold and a throw. No prompts or scripted stand-ins.


func run() -> void:
	await _read_punch()
	await _sight()
	await _look_back()
	await _brink()
	await _throw()
	await _recover()
	done()


func _read_punch() -> void:
	await fresh()
	var one := fighter(Vector3.ZERO)
	var by := fighter(Vector3(1.35, 0, 3.1), PI + 0.36)
	await step(0.25)
	var yaw := one.facing
	var start := one.global_position
	by.intent.punch = true
	var eyes_wide := false
	var wary := false
	for i in 160:
		if one.motion.wits.alarm > 0.0:
			eyes_wide = eyes_wide or one.skin.feeling == &"awe"
			wary = wary or one.skin.feeling == &"wary"
		if by.charge() >= 0.999:
			break
		await step(DT)
	await step(0.14)
	check(eyes_wide and wary, "notices the lifted paw, then watches it")
	check(one.motion.wits.alarm > 0.0 and one.skin.feeling == &"scared", "reads a full charge")
	check(one.skin._face.pupil < 0.72 and one.skin._springs.perk < -0.25, "eyes widen and ears flatten")
	check(one.facing == yaw and one.global_position.distance_to(start) < 0.02, "the glance never steers")
	one.intent.guard = true
	await step(0.08)
	check(one.strikes.guarding and one.skin.feeling == &"wary", "the real guard takes over immediately")
	Bus.blocked.emit(one, by, 10.0, one.center(), true)
	await step(0.1)
	check(one.skin.feeling == &"smug", "a perfect block earns a grin")
	one.intent.guard = false
	by.intent.punch = false
	await step(1.25)
	check(one.motion.wits.alarm <= 0.0 and one.motion.wits.parried <= 0.0, "the moment passes")


func _sight() -> void:
	await fresh()
	var one := fighter(Vector3.ZERO)
	var by := fighter(Vector3(0, 0, 3), PI)
	var wall := block(Vector3(0, 1, 1.5), Vector3(4, 3, 0.4))
	await step(0.3)
	Bus.charging.emit(by, true)
	check(one.motion.inputs.look_at == Vector3.INF and one.motion.wits.alarm == 0.0, "cannot read a wind-up through a wall")
	wall.free()
	await step(0.2)
	check(one.motion.inputs.look_at.is_finite(), "notices the rival when cover goes")
	one.team = 0
	by.team = 0
	Bus.charging.emit(by, true)
	Bus.thrown.emit(one, by, 9.0)
	check(one.motion.wits.alarm == 0.0 and one.motion.wits.proud == 0.0, "friends do not spook each other or gloat")
	by.team = 1
	by.facing = 0.0
	Bus.charging.emit(by, true)
	check(one.motion.wits.alarm == 0.0, "the wind-up points away")
	by.facing = PI
	one.facing = PI
	Bus.charging.emit(by, true)
	check(one.motion.wits.alarm == 0.0, "no backward stare")
	one.facing = 0.0
	Bus.charging.emit(by, true)
	check(one.motion.wits.alarm > 0.0, "same distance and facing one another")
	one.hurt.knock_out(0.7, by)
	await step(0.1)
	check(one.motion.wits.alarm == 0.0 and one.skin.mood == &"dizzy", "a knockout supersedes the reaction")


func _look_back() -> void:
	await fresh()
	var one := fighter(Vector3.ZERO)
	var by := fighter(Vector3(0.65, 0, -2.3), 0.0)
	fighter(Vector3(-1.6, 0, 1.3), PI)
	await step(0.3)
	one.take_hit(by, &"punch", 3.0, one.center(), Vector3.BACK)
	await step(0.65)
	var turn: float = one.motion._body._gaze.x
	check(one.skin.feeling == &"angry" and turn > 35.0 and turn <= 58.1, "after a hit, glances over the shoulder toward the attacker (%.1f degrees)" % turn)
	check(one.facing == 0.0, "the stick still decides which way to face")
	await step(1.6)
	check(one.motion._body._gaze.x < 0.0, "attention returns to the visible rival")


func _brink() -> void:
	for order in ["over", "jump", "wall"]:
		await fresh(8.0)
		if order == "wall":
			block(Vector3(0, 0.7, 3.94), Vector3(8, 1.4, 0.1))
		var one := fighter(Vector3.ZERO)
		await step(0.25)
		one.intent.move = Vector2.DOWN
		one.intent.run = true
		var warned := false
		var flailed := false
		for tick in 115:
			await step(DT)
			if one.is_grounded() and one.global_position.z < 3.95 and one.motion.upper == Motion.Upper.TEETER and one.skin.feeling == &"scared":
				warned = true
				if order == "jump":
					one.intent.jump = true
			if not one.is_grounded() and one.motion.fright > 0.5:
				flailed = true
		match order:
			"wall":
				check(not warned and one.is_grounded(), "no false cliff warning at a railing")
			"jump":
				check(warned and one.global_position.y > 0.25 and not flailed, "a last-second jump still takes off cleanly")
			"over":
				check(warned and flailed and one.global_position.z > 5.0, "at running speed the paws come up before the cliff and flail afterwards")


func _throw() -> void:
	await fresh()
	var one := fighter(Vector3.ZERO)
	var other := fighter(Vector3(0, 0, 1.1), PI)
	await step(0.2)
	Bus.thrown.emit(one, world, 8.0)
	check(one.motion.wits.proud == 0.0, "no gloating over throwing props")
	await step(1.3, func(_t: float) -> void:
		var gap := other.center() - one.center()
		one.intent.move = Vector2(gap.x, gap.z).normalized() * 0.7 if not one.holding() else Vector2.ZERO
		one.intent.grab = true)
	check(one.holding() == other, "a real hoist")
	one.intent.punch = true
	await step(0.05)
	one.intent = Intent.new()
	check(one.motion.playing() == &"throw_forward" and one.skin.feeling == &"roar", "the throw still leads with the action pose")
	var grin := false
	var laugh := false
	for i in 132:
		await step(DT)
		grin = grin or one.skin.feeling == &"smug"
		laugh = laugh or one.skin.feeling == &"laugh"
	check(grin and laugh, "a grin and a short laugh when the rival goes flying")
	one.intent.punch = true
	await step(0.08)
	check(one.attack() == &"punch" and one.skin.feeling == &"effort", "a new swing owns the face and the paws")


func _recover() -> void:
	for action in ["idle", "move", "punch", "hit", "busy", "trip", "spawn"]:
		await fresh()
		var one := fighter(Vector3.ZERO)
		await step(0.22)
		if action == "trip":
			one.hurt.tumble(0.5)
		else:
			one.hurt.knock_out(0.78, null)
		var began := -1
		for tick in 320:
			if action == "busy" and one.state == Fighter.State.RECOVERING:
				one.intent.move = Vector2.RIGHT
			if one.motion.playing() == &"dust_off" and one.state == Fighter.State.ACTIVE:
				began = tick
				break
			await step(DT)
		print("  ", action, " brush tick ", began)
		if action == "busy" or action == "trip":
			check(began < 0 and one.state == Fighter.State.ACTIVE, "no brush under steering or after an ordinary stumble (%s)" % action)
			continue
		check(began > 0 and one.state == Fighter.State.ACTIVE, "unoccupied after a knockout, already playable (%s)" % action)
		if began < 0:
			continue
		await step(0.23)
		match action:
			"idle":
				check(one.skin.feeling == &"focused", "checking the fur")
				await step(0.67)
				check(one.skin.feeling == &"smug" and one.motion._next_cue == 2, "two flicks, then chin up")
				await step(0.35)
				check(one.motion.playing() == &"", "finishes on its own")
				continue
			"move": one.intent.move = Vector2.LEFT
			"punch": one.intent.punch = true
			"hit": one.take_hit(null, &"punch", 4.0, one.center(), Vector3.BACK)
			"spawn": one.spawn(one.global_position, 0.0)
		await step(2.0 * DT)
		check(one.motion.playing() != &"dust_off", "drops the flourish immediately (%s)" % action)
		if action == "punch":
			check(one.attack() == &"punch", "the new punch was accepted")
