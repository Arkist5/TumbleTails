extends SceneTree
## Plays a whole round at normal speed and lists the slowest frames, to catch shader or loading hitches.
## godot --path godot --resolution 1920x1080 -s art/arena/hitch_ruins.gd -- from=0 until=50


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena: Node = (load("res://arena/ruins.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	if not arena.get(&"look"):
		quit(1)
		return
	var camera := Camera3D.new()
	camera.fov = 38.0
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0, 12.5, 20.5), Vector3(0, 1.2, -1.2))
	camera.make_current()
	arena.look.set_quality(2)
	await create_timer(1.5).timeout
	arena.begin_round()
	arena.map.clock = _arg("from", 0.0)
	arena.bell.body.linear_velocity = Vector3(1, 0, 6)
	for prop: RigidBody3D in arena.props:
		prop.linear_velocity = Vector3(0, 12, 0)
	var slow: Array[Vector2] = []
	var total := 0.0
	var count := 0
	var before := Time.get_ticks_usec()
	while arena.map.clock < _arg("until", 50.0):
		await process_frame
		var now := Time.get_ticks_usec()
		var took := (now - before) / 1000.0
		before = now
		total += took
		count += 1
		slow.append(Vector2(took, arena.map.clock))
	slow.sort()
	print("frames %d, mean %.2f ms, median %.2f, 99%% under %.2f" % [count, total / count, slow[count / 2].x, slow[count * 99 / 100].x])
	for i in 6:
		print("  %.1f ms at %.2f s" % [slow[-1 - i].x, slow[-1 - i].y])
	quit()


func _arg(name: String, usual: float) -> float:
	for entry in OS.get_cmdline_user_args():
		if entry.begins_with(name + "="):
			return entry.get_slice("=", 1).to_float()
	return usual
