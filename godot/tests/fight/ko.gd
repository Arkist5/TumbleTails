extends FightRig
## Knockout lengths, mashing, getting up and the grace that follows.


func _knock(power: float, mash := false) -> Array:
	await fresh()
	var a := fighter(Vector3(0, 0, -6))
	var b := fighter(Vector3.ZERO, 0.0)
	await step(0.3)
	var log := {ko = 0, woke = 0, told = 0.0}
	var on_ko := func(who: Fighter, _by: Fighter, seconds: float) -> void:
		if who == b:
			log.ko += 1
			log.told = seconds
	var on_woke := func(who: Fighter) -> void:
		if who == b:
			log.woke += 1
	Bus.knocked_out.connect(on_ko)
	Bus.woke.connect(on_woke)
	var from := b.global_position
	b.take_hit(a, &"haymaker", power, b.center() + Vector3(0, 0.3, -0.2), Vector3(0, 0, 1))
	var out := 0.0
	var back := 0.0
	var soft := true
	while back == 0.0 and out < 9.0:
		b.intent.punch = mash and fmod(out, 0.14) < 0.07
		await get_tree().physics_frame
		out += DT
		if b.state == Fighter.State.KNOCKED_OUT:
			soft = soft and b.body.limp
		if b.state == Fighter.State.ACTIVE:
			back = out
	var asleep: float = log.told
	Bus.knocked_out.disconnect(on_ko)
	Bus.woke.disconnect(on_woke)
	return [asleep, back, log.ko == 1 and log.woke == 1 and soft, b, a, b.global_position.distance_to(from)]


func run() -> void:
	for power: float in [9.2, 11.0, 13.0, 15.5]:
		var r: Array = await _knock(power)
		check(r[2] and r[0] >= Tuning.KO_SHORT - 0.01 and r[0] <= Tuning.KO_LONG + 0.01, "power %.1f: out for %.2f s, playing again at %.2f s, moved %.1f m, one knocked_out and one woke" % [power, r[0], r[1], r[5]])
	var plain: Array = await _knock(13.0)
	var mashed: Array = await _knock(13.0, true)
	check(mashed[1] < plain[1] - 0.2 and mashed[1] > plain[1] * 0.6, "mashing: %.2f s becomes %.2f s" % [plain[1], mashed[1]])
	# Straight after waking, the same blow cannot do it again.
	var again: Array = await _knock(13.0)
	var b: Fighter = again[3]
	b.take_hit(again[4], &"haymaker", 13.0, b.center(), Vector3(0, 0, 1))
	await step(0.1)
	check(b.state == Fighter.State.ACTIVE, "grace: no second knockout straight away")
	await step(1.4)
	b.take_hit(again[4], &"haymaker", 13.0, b.center(), Vector3(0, 0, 1))
	check(b.state == Fighter.State.KNOCKED_OUT, "after the grace it can happen again")
	# Three jabs' worth of light hits add up.
	await fresh()
	b = fighter(Vector3.ZERO)
	await step(0.2)
	b.take_hit(null, &"punch", 5.7, b.center(), Vector3(0, 0, 1))
	check(b.state == Fighter.State.ACTIVE, "one light hit only rocks them")
	await step(0.3)
	b.take_hit(null, &"punch", 7.0, b.center(), Vector3(0, 0, 1))
	check(b.state == Fighter.State.KNOCKED_OUT, "light hits gather into a knockout")
	done()
