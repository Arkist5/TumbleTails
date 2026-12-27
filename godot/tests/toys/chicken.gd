extends ToyRig
## Rubber chicken: quick slaps, each worse than the last, and a fifth you can see coming.


func run() -> void:
	await _combo()
	await _duck_out()
	done()


func _combo() -> void:
	await scene()
	var f := await holder(&"chicken")
	var b := fighter(Vector3(0, 0, 1.2), PI)
	b.is_bot = true
	await step(0.3)
	await step(2.2, func(t: float) -> void: f.intent.punch = fmod(t, 0.16) < 0.08)
	f.intent.punch = false
	var powers := hits.filter(func(hit: Dictionary) -> bool: return hit.move == &"toy_chicken").map(func(hit: Dictionary) -> float: return snappedf(hit.power, 0.1))
	print("       ", powers)
	check(powers.size() >= 5, "five slaps land in a row")
	check(powers.size() >= 5 and powers[1] > powers[0] and powers[3] > powers[2] and powers[4] > 8.0, "each worse than the last")
	check(heard.has(&"toy_chicken_wind") and heard.has(&"toy_chicken_big"), "the big one is announced")
	check(b.is_limp() or b.state == Fighter.State.RECOVERING, "and floors them")


func _duck_out() -> void:
	await scene()
	var f := await holder(&"chicken")
	var b := fighter(Vector3(0, 0, 1.2), PI)
	await step(0.3)
	var big := [false]
	await step(2.2, func(t: float) -> void:
		f.intent.punch = fmod(t, 0.16) < 0.08
		b.intent.guard = heard.has(&"toy_chicken_wind"))
	big[0] = b.state == Fighter.State.KNOCKED_OUT
	check(heard.has(&"toy_chicken_wind") and not big[0], "guarding after the wind-up saves them")
