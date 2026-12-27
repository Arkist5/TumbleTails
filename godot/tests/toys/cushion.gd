extends ToyRig
## Whoopee cushion: arms itself, spares its owner the first step, and up they go.


func run() -> void:
	await _other()
	await _owner()
	await _age()
	done()


func _put(f: Fighter) -> ToyPad:
	await press(f, Fighter.PUNCH)
	await step(0.6)
	return ToyPad.all[0] if ToyPad.all else null


func _other() -> void:
	await scene()
	var f := await holder(&"cushion")
	var pad := await _put(f)
	check(pad != null and pad.global_position.distance_to(Vector3(0, 0, 0.85)) < 0.4, "put down in front")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	b.is_bot = true
	b.intent.move = Vector2(0, -1)
	var high := [0.0]
	await step(3.0, func(_t: float) -> void:
		high[0] = maxf(high[0], b.center().y)
		if heard.has(&"toy_cushion"):
			b.intent.move = Vector2.ZERO)
	check(heard.has(&"toy_cushion") and high[0] > 2.5 and high[0] < 6.0, "the next one along goes up %.1f m" % high[0])
	check(b.last_hit_by == f, "credit to whoever put it there")
	check(ToyPad.all.is_empty(), "once")


func _owner() -> void:
	await scene()
	var f := await holder(&"cushion")
	await _put(f)
	f.intent.move = Vector2(0, 1)
	await step(1.0)
	f.intent.move = Vector2(0, -1)
	await step(1.6, func(_t: float) -> void:
		if heard.has(&"toy_cushion"):
			f.intent.move = Vector2.ZERO)
	check(heard.has(&"toy_cushion"), "it does not spare whoever put it down")


func _age() -> void:
	await scene()
	var f := await holder(&"cushion")
	await _put(f)
	f.intent.move = Vector2(0, -1)
	await step(1.0)
	f.intent.move = Vector2.ZERO
	await step(ToyTuning.CUSHION.lasts)
	check(ToyPad.all.is_empty() and heard.has(&"toy_cushion_leak"), "leaks if nobody comes")
