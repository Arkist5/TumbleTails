extends ToyRig
## Roller skates: quicker, hardly any brakes, a body check at full tilt, and both paws still free.


func run() -> void:
	await _speed()
	await _ram()
	await _punch()
	await _runs_out()
	await _dropped()
	done()


func _go(f: Fighter, seconds: float) -> void:
	f.intent.move = Vector2(0, 1)
	f.intent.run = true
	await step(seconds)
	f.intent.move = Vector2.ZERO
	f.intent.run = false


func _speed() -> void:
	await scene()
	var plain := fighter(Vector3(3, 0, -12))
	await step(0.5)
	await _go(plain, 1.5)
	var usual := plain.velocity().z
	var from := plain.global_position.z
	await step(1.0)
	var stops := plain.global_position.z - from
	await scene()
	var f := await holder(&"skates", Vector3(0, 0, -12))
	await _go(f, 1.5)
	var fast := f.velocity().z
	from = f.global_position.z
	await step(1.0)
	var rolls := f.global_position.z - from
	check(fast > usual * 1.3, "%.1f m/s instead of %.1f" % [fast, usual])
	check(rolls > stops * 2.0, "and rolls on for %.1f m instead of %.1f" % [rolls, stops])
	var foot := f.body.bone_at(Ragdoll.HIPS).origin.y
	check(f.motion.skates > 0.0 and foot > 0.0, "taller on wheels")


func _ram() -> void:
	await scene()
	var f := await holder(&"skates", Vector3(0, 0, -6))
	var b := fighter(Vector3(0, 0, 1.0), PI)
	await step(0.3)
	await _go(f, 1.2)
	check(hits_by(&"toy_skates") == 1 and b.global_position.z > 2.0, "a body check of power %.1f" % (hits[0].power if hits else 0.0))
	check(f.state == Fighter.State.ACTIVE, "without falling over")


func _punch() -> void:
	await scene()
	var f := await holder(&"skates")
	var b := fighter(Vector3(0, 0, 1.0), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	await step(0.4)
	check(hits_by(&"punch") == 1, "the punch button still punches")
	b.spawn(f.global_position + f.forward() * 0.95, PI)
	await step(0.3)
	f.intent.grab = true
	await step(0.6)
	check(f.holding() == b, "and grab still grabs")
	f.intent.grab = false


func _runs_out() -> void:
	await scene()
	var f := await holder(&"skates")
	await step(ToyTuning.SKATES.lasts)
	check(f.hand.toy == null and f.motion.skates == 0.0 and heard.has(&"toy_break"), "gone after %.0f s" % ToyTuning.SKATES.lasts)


func _dropped() -> void:
	await scene()
	var f := await holder(&"skates")
	var b := fighter(Vector3(0, 0, -1.2))
	f.take_hit(b, &"haymaker", 12.0, f.center(), Vector3(0, 0.3, 1).normalized())
	await step(0.6)
	check(f.hand.toy == null and f.motion.skates == 0.0 and Toy.all.size() == 1, "a knock-out has them off")
