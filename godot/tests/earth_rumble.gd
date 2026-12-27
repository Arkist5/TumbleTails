extends SceneTree
## The Big Rumble and the falling rim: animals ride along, the map always tells the truth,
## there is always a way to go, and a new round is exactly like the first.
## godot --headless --fixed-fps 60 --path godot -s tests/earth_rumble.gd

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(good: bool, what: String) -> void:
	print("  ok    " if good else "  FAIL  ", what)
	failures += 0 if good else 1


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var level: Node3D = (load("res://levels/earth/earth.tscn") as PackedScene).instantiate()
	world.add_child(level)
	var map: RumbleMap = level.map
	var riders: Array[Node] = []
	for index in 8:
		var fighter: Node = (load("res://fighter/fighter.gd") as GDScript).new()
		fighter.animal = index
		world.add_child(fighter)
		var spot: Vector3 = level.spawn_points()[index].origin
		fighter.spawn(spot, 0.0)
		riders.append(fighter)
	level.begin_round()
	var first := _shape(level)
	# Everybody in the middle seven or their own spawn: none of them are on the rim, so all should ride it out.
	for pattern: int in [1, 2, 3, 0]:
		level.rumble(pattern)
		var worst := 0.0
		var airborne := 0
		for i in 400:
			await physics_frame
			for rider in riders:
				if not rider.is_grounded():
					airborne += 1
				else:
					worst = maxf(worst, absf(rider.driver.global_position.y - map.floor_height(rider.driver.global_position + Vector3.UP * 0.3)))
		_check(worst < 0.12 and airborne < 40, "pattern %d: feet stay on the columns, %.3f m off at worst, %d of 3200 in the air" % [pattern, worst, airborne])
		_check(level.columns.all(func(column: Node3D) -> bool: return absf(column.global_position.y - map.data.chunks[column.index].heights[pattern]) < 0.001), "  and every column got to its place")
		_check(_climbs(map), "  and bots can get from every column to every other")
	var space := world.get_world_3d().direct_space_state
	var honest := true
	for column in level.columns:
		var at := Vector3(map.centres[column.index].x + 0.4, 6.0, map.centres[column.index].y + 0.3)
		var ray := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 8.0, 1)
		var hit := space.intersect_ray(ray)
		honest = honest and hit and absf(hit.position.y - map.floor_height(at)) < 0.02
	_check(honest, "the map's heights are the real ones")
	for rider in riders:
		rider.spawn(Vector3(0, 30, 0), 0.0)
		rider.fall_out()
	var joined := true
	for moment: float in [28.0, 33.0, 38.0, 43.0, 48.0, 54.0, 60.0, 66.0, 72.0, 78.0, 85.0, 95.0]:
		map.clock = moment
		map.forget_ways()
		joined = joined and _climbs(map)
	_check(joined, "the mountain never breaks in two")
	await _ticks(400)
	var left: int = level.columns.filter(func(column: Node3D) -> bool: return column.state < 2).size()
	_check(left == 4, "only the last columns are left at the end: %d" % left)
	level.begin_round()
	await _ticks(1)
	_check(_shape(level) == first, "a new round starts exactly like the first")
	print("earth_rumble: ", "passed" if failures == 0 else "%d failed" % failures)
	world.queue_free()
	await _ticks(3)
	quit(1 if failures else 0)


func _shape(level: Node3D) -> Array:
	var out := []
	for column in level.columns:
		out.append([column.global_position.snappedf(0.001), column.global_rotation.snappedf(0.001), column.visible, column.collision_layer, column.state])
	return out


func _climbs(map: RumbleMap) -> bool:
	for goal in map.surfaces.size():
		if map.clock + RuinsMap.CAUTION >= map.surfaces[goal].fall:
			continue
		var next := map._way_to(goal)
		for from in map.surfaces.size():
			if from != goal and map.clock < map.surfaces[from].fall:
				if next[from] < 0 or map.rest[next[from]] - map.rest[from] > RuinsMap.LEDGE:
					return false
	return true
