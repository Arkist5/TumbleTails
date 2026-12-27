extends ToyRig
## Umbrella: blocks the front, not the back, parachutes, keeps wind off, and snaps shut in a face.


func run() -> void:
	await _block_side(1.0, true)
	await _block_side(-1.0, false)
	await _burst()
	await _glide()
	await _wind()
	await _swat()
	done()


func _block_side(side: float, stopped: bool) -> void:
	await scene()
	var f := await holder(&"umbrella")
	f.intent.punch = true
	await step(0.5)
	var b := fighter(Vector3(0, 0, 1.3 * side), PI if side > 0.0 else 0.0)
	await step(0.3)
	hits.clear()
	await press(b, Fighter.PUNCH)
	await step(0.6)
	check((hits_by(&"punch") == 0) == stopped, "a punch from the %s is %s" % ["front" if side > 0.0 else "back", "stopped" if stopped else "not"])


func _burst() -> void:
	await scene()
	var f := await holder(&"umbrella")
	f.intent.punch = true
	await step(0.5)
	var b := fighter(Vector3(0, 0, 1.4), PI)
	await step(0.2)
	f.take_hit(b, &"haymaker", 11.0, f.center() + Vector3(0, 0, 0.4), Vector3(0, 0, -1))
	await step(0.1)
	check(f.hand.toy == null and f.state == Fighter.State.ACTIVE, "a full haymaker turns it inside out, once")


func _fall(open: bool) -> float:
	await scene()
	block(Vector3(0, 5, 0), Vector3(2, 1, 2))
	var f := fighter(Vector3(0, 5.6, 0))
	await step(0.2)
	give(f, &"umbrella")
	await step(0.6)
	f.intent.move = Vector2(0, 1)
	var time := [0.0]
	await step(6.0, func(_t: float) -> void:
		f.intent.punch = open and f.global_position.z > 1.0
		if f.global_position.y > 0.1 and f.global_position.y < 5.0:
			time[0] += DT)
	return time[0]


func _glide() -> void:
	var stone := await _fall(false)
	var slow := await _fall(true)
	check(slow > stone * 1.8, "falls 5 m in %.1f s instead of %.1f" % [slow, stone])


func _wind() -> void:
	var went := {}
	for open: bool in [false, true]:
		await scene()
		var f := await holder(&"umbrella")
		f.intent.punch = open
		await step(0.6)
		var from := f.global_position.z
		await step(1.5, func(_t: float) -> void: f.push(Vector3(0, 0, -16)))
		went[open] = from - f.global_position.z
	check(went[true] < went[false] * 0.5, "wind in the face moves it %.1f m instead of %.1f" % [went[true], went[false]])


func _swat() -> void:
	await scene()
	var f := await holder(&"umbrella")
	var b := fighter(Vector3(0, 0, 1.3), PI)
	b.is_bot = true
	await step(0.3)
	f.intent.punch = true
	await step(0.25)
	f.intent.punch = false
	await step(1.2)
	check(hits_by(&"toy_umbrella_puff") == 1, "opening it blows them back")
	check(f.hand.toy.uses == ToyTuning.UMBRELLA.uses - 1, "one use gone")
	b.spawn(f.global_position + Vector3(0, 0, 1.5), PI)
	await step(0.6)
	hits.clear()
	# Tapped rather than held it only gets to be a stick.
	await press(f, Fighter.PUNCH, 0.03)
	await step(1.0)
	check(hits_by(&"toy_umbrella") + hits_by(&"toy_umbrella_puff") >= 1, "a tap swats")
