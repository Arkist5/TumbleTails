extends FightRig
## Each signal, and how often it came.

var _heard := {}


func _count(signal_name: String, about := -1) -> void:
	var key := signal_name
	_heard[key] = _heard.get(key, 0) + 1
	if about >= 0:
		_heard[key + str(about)] = _heard.get(key + str(about), 0) + 1


func _only(expected: Dictionary, what: String) -> void:
	var got := {}
	for key: String in expected:
		got[key] = _heard.get(key, 0)
	check(got == expected, "%s: %s" % [what, str(got).replace("&", "")])
	_heard = {}


func run() -> void:
	Bus.hit.connect(func(_a, _b, _c, _d, _e, _f) -> void: _count("hit"))
	Bus.blocked.connect(func(_a, _b, _c, _d, _e) -> void: _count("blocked"))
	Bus.knocked_out.connect(func(_a, _b, _c) -> void: _count("knocked_out"))
	Bus.woke.connect(func(_a) -> void: _count("woke"))
	Bus.swung.connect(func(_a, _b) -> void: _count("swung"))
	Bus.charging.connect(func(_a, full) -> void: _count("charging", int(full)))
	Bus.grabbed.connect(func(_a, _b) -> void: _count("grabbed"))
	Bus.released.connect(func(_a, _b) -> void: _count("released"))
	Bus.thrown.connect(func(_a, _b, _c) -> void: _count("thrown"))
	Bus.jumped.connect(func(_a) -> void: _count("jumped"))
	Bus.landed.connect(func(_a, _b) -> void: _count("landed"))
	Bus.stepped.connect(func(_a, _b, _c) -> void: _count("stepped"))
	Bus.ledge_caught.connect(func(_a) -> void: _count("ledge_caught"))
	Bus.emoted.connect(func(_a, _b) -> void: _count("emoted"))
	Bus.fell_out.connect(func(_a, _b) -> void: _count("fell_out"))

	await fresh()
	block(Vector3(20, 1.2, 3), Vector3(4, 2.4, 2))
	var a := fighter(Vector3.ZERO)
	await step(0.4)
	_heard = {}
	await step(1.5, func(_t: float) -> void: a.intent.move = Vector2(0, 1))
	var steps: int = _heard.get("stepped", 0)
	check(steps >= 4 and steps <= 14, "footsteps in 1.5 s of walking: %d" % steps)
	a.intent.move = Vector2.ZERO
	await step(0.3)
	_heard = {}
	await step(1.2, func(t: float) -> void: a.intent.jump = t < 0.3)
	_only({jumped = 1, landed = 1}, "a jump")
	a.intent.emote = 1
	await step(0.5)
	a.intent.emote = 0
	_only({emoted = 1}, "a wave")
	await step(0.5, func(_t: float) -> void: a.intent.move = Vector2(0, 1))
	a.intent.move = Vector2.ZERO
	_heard = {}
	await step(1.6, func(t: float) -> void: a.intent.punch = t < 1.2)
	_only({charging0 = 1, charging1 = 1, swung = 2, hit = 0}, "a jab held into a full haymaker")

	await fresh()
	a = fighter(Vector3.ZERO)
	var b := fighter(Vector3(0, 0, 1.1), PI)
	await step(0.4)
	_heard = {}
	await step(0.6, func(t: float) -> void: a.intent.kick = t < 0.05)
	_only({swung = 1, hit = 1, blocked = 0}, "a kick")
	await step(1.0)
	a.spawn(Vector3.ZERO, 0.0)
	b.spawn(Vector3(0, 0, 1.1), PI)
	_heard = {}
	b.intent.guard = true
	await step(0.6, func(t: float) -> void: a.intent.punch = t > 0.3 and t < 0.35)
	b.intent.guard = false
	_only({swung = 1, hit = 0, blocked = 1}, "a blocked punch")
	await step(0.5)
	a.spawn(Vector3.ZERO, 0.0)
	b.spawn(Vector3(0, 0, 1.2), PI)
	await step(0.2)
	_heard = {}
	b.take_hit(a, &"bell", 12.0, b.center(), Vector3(0, 0, 0.05))
	await step(1.0)
	_only({hit = 1, knocked_out = 1, woke = 0}, "a knockout")
	await step(4.0)
	_only({woke = 1, knocked_out = 0}, "waking")

	a.spawn(Vector3.ZERO, 0.0)
	b.spawn(Vector3(0, 0, 0.9), PI)
	_heard = {}
	a.intent.grab = true
	await step(1.0)
	_only({grabbed = 1, released = 0}, "taking hold")
	a.intent.punch = true
	await step(0.3)
	a.intent = Intent.new()
	await step(0.3)
	_only({thrown = 1, released = 0, swung = 0}, "throwing")
	await step(2.0)
	a.spawn(Vector3.ZERO, 0.0)
	b.spawn(Vector3(0, 0, 0.9), PI)
	a.intent.grab = true
	await step(0.3)
	_heard = {}
	a.intent.grab = false
	await step(0.3)
	_only({released = 1, thrown = 0}, "letting go")

	await fresh()
	block(Vector3(0, 1.2, 3), Vector3(4, 2.4, 2))
	a = fighter(Vector3(0, 0, 0.6), 0.0)
	await step(0.2)
	_heard = {}
	await step(1.0, func(t: float) -> void:
		a.intent.move = Vector2(0, 1)
		a.intent.jump = t < 0.3
		a.intent.grab = t > 0.2)
	_only({ledge_caught = 1, jumped = 1}, "catching a ledge")
	a.intent = Intent.new()
	a.spawn(Vector3(0, -20, 40), 0.0)
	await step(0.5)
	_only({fell_out = 1}, "falling out")
	done()
