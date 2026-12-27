extends SceneTree
## An eaten cake can invalidate several previously static descendants
## between the recorder's passes. The next mobile item must keep its own
## transform even when the last entries have disappeared together.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "replay_vanish")
	for pattern in 4:
		var tape: Node = load("res://front/replay/tape.gd").new()
		var stage := Node3D.new()
		root.add_child(stage)
		stage.add_child(tape)
		var expected := {}
		var still := {}
		for ordinal in 97:
			var token := Node3D.new()
			stage.add_child(token)
			# A hidden fragment may lose its paint surface before the
			# first material scan too. Include live and dead geometry.
			var mesh := MeshInstance3D.new()
			token.add_child(mesh)
			tape._unread.append(mesh)
			token.position = Vector3(ordinal, 3, pattern)
			token.visible = ordinal % 3 != 0
			tape._others.append(token)
			tape._known.append(token.transform)
			tape._known_seen.append(int(token.visible))
			if pattern == 0 or ordinal > 83 or (ordinal + 3 * pattern) % 7 in [3, 4]:
				token.queue_free()
			elif ordinal % 3 == 1:
				expected[token] = [token.transform, token.visible]
				token.position.y += 1.0
			else:
				still[token] = token.transform
		await process_frame
		await process_frame
		tape.now = 1.5
		for tick in 8:
			tape._look_round()
		var used := {}
		var correct: bool = tape._others.size() == still.size() and tape.tracks.size() == expected.size()
		for track: RefCounted in tape.tracks:
			var node: Node3D = track.node
			correct = correct and expected.has(node) and not used.has(node)
			correct = correct and track.spot_at(1.4) == expected[node][0] and track.seen_at(1.4) == expected[node][1]
			correct = correct and track.spot_at(1.5) == node.transform
			used[node] = true
		for i in tape._others.size():
			var node: Node3D = tape._others[i]
			correct = correct and is_instance_valid(node) and tape._known[i] == still.get(node)
		kit.check(correct and tape._unread.is_empty() and tape._known.size() == tape._others.size() and tape._known_seen.size() == tape._others.size(), "removal pattern %d kept only live objects and matched their transforms" % pattern)
		stage.queue_free()
		await process_frame
	await kit.finish()
