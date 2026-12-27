extends SceneTree
## A saved clip must outlive both halves of the rolling buffer, without
## retaining a second live recorder. Check actual poses and moving props.

var kit: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "slice")
	await kit.open_game()
	kit.check(await kit.fight([0, 8], [1, 2, 3, 4, 5, 6], {wins = 2, toys = false}), "eight animals")
	var game: Node = kit.main.game
	var live: Node = kit.main._replay_show.tape
	game.bots.clear()
	var one: Node3D = game.fighters[0]
	var two: Node3D = game.fighters[1]
	one.spawn(Vector3(0.65, 0.05, 3.1), 0)
	two.spawn(Vector3(0.71, 0.05, 4.7), PI)
	await kit.until(func() -> bool: return live.now > 8.1)
	one.skin.set_dipped(0.45)
	kit.axis(JOY_AXIS_LEFT_X, -0.78, 0)
	await kit.frames(17)
	kit.axis(JOY_AXIS_LEFT_X, 0, 0)
	await kit.pad(JOY_BUTTON_Y)
	var moment: float = live.now
	var pot: Node
	for item in game.arena.props:
		if item._shards:
			pot = item
			item.shatter()
			break
	await kit.frames(22)
	var middle: float = live.now
	var position: Vector3 = live.middle(0, middle)
	one.skin.set_dipped(0.0)
	await kit.frames(80)
	var start: float = moment - 0.58
	var begin: Array = live._around(start)
	var end: Array = live._around(live.now)
	kit.check(begin[0] > end[1], "the saved interval wraps past frame 539")
	var smoothed: Array = []
	for i in 41:
		var at := lerpf(start, live.now, i / 40.0)
		smoothed.append([at, live.middle(0, at), live.middle(1, at)])
	var before := OS.get_static_memory_usage()
	var began := Time.get_ticks_usec()
	var saved: Node = live.cut(start, live.now)
	var micros := Time.get_ticks_usec() - began
	kit.check(saved != null, "a playable slice")
	if not saved:
		await kit.finish()
		return
	print("SLICE us ", micros, " bytes ", OS.get_static_memory_usage() - before, " frames ", saved._count, " movers ", saved.tracks.size(), " / ", live.tracks.size())
	root.add_child(saved)
	kit.check(not saved.running and saved._count < live._count and saved._count * 8 * 16 == saved._turns.size(), "only this passage and no recording")
	kit.check(saved._times[0] <= start and saved._times[-1] >= live.now - 0.01 and saved._times[0] > start - 0.03, "sample at both cut boundaries")
	kit.check(saved._faces[0]._live == saved._count and saved._faces[0]._eyes.size() == saved._count + 1, "a live expression slot")
	var bits := {}
	for track: RefCounted in saved.tracks:
		bits[track.node] = track
	var shard: RigidBody3D = pot._shards[0]
	kit.check(bits.has(shard) and not bits[shard].seen_at(start) and bits[shard].seen_at(middle), "the moment the pot shatters")
	var count: int = saved.sparks.size()
	var length: int = saved.events.size()
	kit.check(count > 0 and length > 0, "kept sparks and actions")
	one.spawn(Vector3(0, 0.08, -1.35), PI)
	await kit.seconds(7.1)
	kit.check(live.starts_at() > saved.now, "every live frame has rolled off")
	var largest := 0.0
	for frame: Array in smoothed:
		for i in 2:
			largest = maxf(largest, saved.middle(i, frame[0]).distance_to(frame[i + 1]))
	kit.check(largest < 0.00002, "independent interpolated poses %.6f" % largest)
	kit.check(saved.sparks.size() == count and saved.events.size() == length and bits[shard].seen_at(middle), "the clip outlives the live events and motion")
	var old := one.skin.global_transform as Transform3D
	var previous: StringName = one.skin.mood
	saved.park_faces()
	saved.show_animal(0, middle)
	kit.check(is_equal_approx(one.skin._dipped, 0.45) and one.skin._wet > 0.7 and one.skin._on_tape, "chocolate and wet fur on the stored frame")
	kit.check(one.skin.global_position.distance_to(position) < 1.5, "skin at the recorded pose")
	saved.resume_faces()
	one.skin.global_transform = old
	kit.check(one.skin.mood == previous and not one.skin._on_tape and one.skin._wet == 0.0 and one.skin._dipped == 0.0, "live face and dry coat restored")
	live.start(game.arena)
	kit.check(saved._count > 80 and saved.events.size() == length and bits[shard].seen_at(middle), "independent even after a new take")
	saved.queue_free()
	await kit.finish()
