extends ToyRig
## Squeaky mallet: a long wind-up, flat and far, and the ways out of it.


func run() -> void:
	await _lands()
	await _walk_away()
	await _hit_first()
	await _guard()
	await _wave()
	done()


func _swing(f: Fighter, seconds := 1.3, each := Callable()) -> void:
	await press(f, Fighter.PUNCH)
	await step(seconds, each)


func _lands() -> void:
	await scene()
	var f := await holder(&"mallet")
	var b := fighter(Vector3(0, 0, 1.45), PI)
	await step(0.3)
	var high := [0.0]
	var first := [-1.0]
	var flat := [false]
	var from := b.center()
	await _swing(f, 1.5, func(t: float) -> void:
		high[0] = maxf(high[0], b.center().y)
		flat[0] = flat[0] or b.hand._flat > 0.0
		if first[0] < 0.0 and hits_by(&"toy_mallet"):
			first[0] = t + 0.05)
	var far := Vector2(b.center().x - from.x, b.center().z - from.z).length()
	check(hits_by(&"toy_mallet") == 1 and hits[0].by == f and hits[0].on == b, "one hit, credited to the swinger")
	check(first[0] > 0.44, "after a wind-up of %.2f s" % first[0])
	check(far > 3.0 and high[0] > 1.0, "they fly %.1f m, up to %.1f" % [far, high[0]])
	check(flat[0] and heard.has(&"toy_mallet_hit"), "flat, with a squeak")
	check(b.state == Fighter.State.KNOCKED_OUT, "and out cold")
	check(f.hand.toy.uses == ToyTuning.MALLET.uses - 1 and not f.hand.toy.busy, "one use gone")


func _walk_away() -> void:
	await scene()
	var f := await holder(&"mallet")
	var b := fighter(Vector3(0, 0, 1.5), 0.0)
	await step(0.3)
	b.intent.move = Vector2(1, 1).normalized()
	b.intent.run = true
	await _swing(f)
	check(hits_by(&"toy_mallet") == 0, "running from the wind-up is enough")


func _hit_first() -> void:
	await scene()
	var f := await holder(&"mallet")
	var b := fighter(Vector3(0, 0, 1.2), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	await press(b, Fighter.PUNCH)
	await step(1.2)
	check(hits_by(&"punch") == 1 and hits_by(&"toy_mallet") == 0 and f.hand.toy != null, "a quick punch stops the swing")


func _guard() -> void:
	await scene()
	var f := await holder(&"mallet")
	var b := fighter(Vector3(0, 0, 1.4), PI)
	await step(0.3)
	b.intent.guard = true
	var blocks := [0]
	var count := func(_a: Fighter, _b: Fighter, _p: float, _at: Vector3, _w: bool) -> void: blocks[0] += 1
	Bus.blocked.connect(count)
	await _swing(f)
	Bus.blocked.disconnect(count)
	check(blocks[0] >= 1 and b.state != Fighter.State.KNOCKED_OUT, "a guard survives it")


func _wave() -> void:
	await scene()
	var f := await holder(&"mallet")
	var b := fighter(Vector3(1.0, 0, 1.75), PI)
	b.is_bot = true
	await step(0.3)
	await _swing(f)
	check(heard.has(&"toy_mallet_slam"), "a miss slams the floor")
	print("       wave %d, direct %d" % [hits_by(&"toy_mallet_wave"), hits_by(&"toy_mallet")])
