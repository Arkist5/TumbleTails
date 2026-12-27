extends SceneTree
## Real pot shards and loose railings start hidden. The recorder must catch
## their first moving frame, shrink and disappearance, including on a rematch.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "pieces")
	await kit.open_game()
	var ruins: int = load("res://front/match/match_setup.gd").level_named(&"ruins")
	if not await kit.fight([1, 4], [], {wins = 2, arena = ruins}):
		kit.check(false, "ruins opened")
		await kit.finish()
		return
	var arena: Node = kit.main.game.arena
	var tape: Node = kit.main._replay_show.tape
	var pot: RigidBody3D
	for item: RigidBody3D in arena.props:
		if not item._shards.is_empty():
			pot = item
			break
	kit.check(pot != null, "ruins include breakable pottery")
	if pot == null:
		await kit.finish()
		return
	var shard: RigidBody3D = pot._shards[0]
	var skin: Node3D = shard.get_child(1)
	var rail: RefCounted = arena.railings.spans[0]
	for lap in 2:
		await kit.frames(4)
		var bits := {}
		for track: RefCounted in tape.tracks:
			bits[track.node] = track
		kit.check(bits.has(shard) and bits.has(skin) and bits.has(rail.bit), "body, art and flying plank in cast")
		if not (bits.has(shard) and bits.has(skin) and bits.has(rail.bit)):
			break
		var motion: RefCounted = bits[shard]
		var size: RefCounted = bits[skin]
		var plank: RefCounted = bits[rail.bit]
		kit.check(not motion.seen_at(tape.now) and not plank.seen_at(tape.now), "debris hidden at the start")
		kit.check(not tape._active.has(motion) and not tape._active.has(size), "hidden debris costs no transform reads")
		var before: float = tape.now
		pot.shatter()
		arena.railings._break(rail, Vector3.RIGHT * 4.0, false)
		await kit.frames(6)
		var after: float = tape.now
		kit.check(not motion.seen_at(before) and motion.seen_at(after) and plank.seen_at(after), "pieces appear on cue")
		kit.check(motion.times.size() > 2 and plank.times.size() > 2, "both trajectories recorded")
		kit.check(tape._active.count(motion) == 1 and tape._active.count(size) == 1, "only one live copy per part")
		pot._broken = 3.8
		await kit.frames(4)
		kit.check(size.spot_at(tape.now).basis.get_scale().x < 0.7, "shrinking art recorded with the body")
		await kit.seconds(0.6)
		kit.check(not motion.seen_at(tape.now) and motion.seen_at(after), "shard went away but the film kept it")
		if lap == 0:
			tape.stop()
			pot.reset()
			arena.railings.reset()
			tape.start(arena)
	await kit.finish()
