extends SceneTree
## What the mountain itself costs in a physics tick, fighters not counted: at rest, and in the worst moment.
## godot --headless --path godot -s tests/earth_cost.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var level: Node3D = (load("res://levels/earth/earth.tscn") as PackedScene).instantiate()
	world.add_child(level)
	level.begin_round()
	await create_timer(0.3).timeout
	level.set_physics_process(false)
	var calm := _time(level, 600)
	level.map.clock = 23.9
	level.waves.runes[level.map.by_cell[Vector2i.ZERO]] = 0.0
	level.waves.stomp(level.columns[level.map.by_cell[Vector2i.ZERO]].position, null)
	var busy := _time(level, 280)
	var from := Time.get_ticks_usec()
	for index in 400:
		level.map.forget_ways()
		level.path_step(Vector3(-6, 1, 3), Vector3(6, 1, -4))
	var fresh := (Time.get_ticks_usec() - from) / 400.0
	from = Time.get_ticks_usec()
	for index in 4000:
		level.is_safe(Vector3(index % 7 - 3, 1, 2), 1.0)
	print("  a tick at rest %.3f ms, in a rumble and a wave at once %.3f ms, a new route %.0f us, is_safe %.2f us" % [calm, busy, fresh, (Time.get_ticks_usec() - from) / 4000.0])
	print("earth_cost: ", "passed" if calm < 0.4 and busy < 0.8 else "1 failed")
	quit(0 if calm < 0.4 and busy < 0.8 else 1)


## The middle one of many, so another program waking up does not count.
func _time(level: Node3D, ticks: int) -> float:
	var list := PackedFloat32Array()
	for index in ticks:
		var from := Time.get_ticks_usec()
		level._physics_process(1.0 / 120.0)
		list.append((Time.get_ticks_usec() - from) / 1000.0)
	list.sort()
	return list[ticks / 2]
