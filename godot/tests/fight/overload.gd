extends FightRig
## Overload rises and falls as it should, and the animals walk, jump and hit the same at every level.

const PLAY := 3.0


func _feed(took: float, ticks: int) -> int:
	for i in ticks:
		Overload.note(took)
	return Overload.level


## The same few seconds of buttons for one fighter and one target; what it did, tick by tick.
func _play(level: int) -> Dictionary:
	await fresh()
	seed(11)
	Overload.level = level
	var f := fighter(Vector3.ZERO)
	var b := fighter(Vector3(0, 0, 2.6), PI)
	await step(0.6)
	var path := PackedVector3Array()
	var hits: Array[int] = []
	var clock := [0]
	var note := func(_target: Fighter, _by: Fighter, _move: StringName, _power: float, _point: Vector3, _way: Vector3) -> void:
		hits.append(clock[0])
	Bus.hit.connect(note)
	await step(PLAY, func(t: float) -> void:
		clock[0] += 1
		f.intent.move = Vector2(0, 1) if t < 0.3 else Vector2.ZERO if t < 1.5 else Vector2.from_angle(t * 2.0)
		f.intent.run = t > 1.9
		f.intent.punch = t > 0.6 and t < 0.65 or t > 0.95 and t < 1.0
		f.intent.jump = t > 2.3 and t < 2.45
		path.append(f.driver.global_position))
	Bus.hit.disconnect(note)
	var alive := b.state != Fighter.State.OUT
	return {path = path, hits = hits, alive = alive}


## Farthest any part's pose gets from a tired machine's animal in the two seconds after it stops running.
func _stand_after_run() -> float:
	await fresh()
	Overload.level = Overload.MOST
	var f := fighter(Vector3.ZERO)
	var far := [0.0]
	await step(3.0, func(t: float) -> void:
		f.intent.move = Vector2(0, 1) if t < 0.8 else Vector2.ZERO
		for part: Transform3D in f._pacer.pose:
			far[0] = maxf(far[0], part.origin.length()))
	return far[0]


func run() -> void:
	Overload.reset()
	Overload.held = false
	check(_feed(2.5, 600) == 0, "a machine that keeps up drops nothing")
	check(_feed(12.0, 3) == 0, "nor does one hitch of three ticks")
	check(_feed(4.2, 240) == 1, "4.2 ms a tick is met with level 1")
	check(_feed(7.5, 240) == Overload.MOST, "7.5 ms with everything there is")
	check(_feed(1.8, 180) == Overload.MOST, "one good second is not trusted yet")
	check(_feed(1.8, 1200) == 0, "a good while brings it all back")
	Overload.held = true
	var usual: Dictionary = await _play(0)
	check(usual.hits.size() >= 2, "both punches land (%s)" % [usual.hits])
	for level in [1, 2, 3]:
		var now: Dictionary = await _play(level)
		var before_hit: int = usual.hits[0]
		var off := 0.0
		for i in before_hit:
			off = maxf(off, usual.path[i].distance_to(now.path[i]))
		check(off < 0.005, "level %d: the same steps to the tick (%.4f m apart)" % [level, off])
		var last := (now.path as PackedVector3Array)[-1].distance_to(usual.path[-1])
		check(last < 0.05, "level %d: and the same way to the end (%.3f m apart)" % [level, last])
		var late := 99
		if now.hits.size() == usual.hits.size():
			late = 0
			for i in usual.hits.size():
				late = maxi(late, absi(now.hits[i] - usual.hits[i]))
		check(late <= 2, "level %d: blows land when they always do (%s)" % [level, now.hits])
	check(await _stand_after_run() < 2.0, "an animal that stops and stands about keeps its limbs on")
	Overload.reset()
	done()
