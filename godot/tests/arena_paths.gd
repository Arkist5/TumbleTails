extends "res://tests/arena_kit.gd"
## A simple walker that only follows path_step gets anywhere, at every stage of the round,
## using only steps, jumps, ledges and drops a fighter can really make.


func run() -> void:
	seed(7)
	var walks := 0
	var kinds := {}
	var clocks: Array[float] = [0.0, 19.0, 27.0, 32.0, 44.0, 47.0, 59.0, 71.0]
	for i in clocks.size():
		var clock := clocks[i]
		if part >= 0 and part != int(i > 0):
			continue
		arena.map.reset()
		arena.map.clock = clock
		var spots: Array[int] = []
		for k in arena.map.surfaces.size():
			if arena.map.stands(arena.map.surfaces[k], 2.1):
				spots.append(k)
		for from in spots:
			for to in spots:
				var a := _spot(from)
				var b := _spot(to)
				walks += 1
				_walk(a, b, from, to, kinds)
	print("walked ", walks, " routes: ", kinds)
	check(kinds.get("ledge", 0) > 0 and kinds.get("jump", 0) > 0 and kinds.get("drop", 0) > 0, "routes should use ledges, jumps and drops")
	arena.map.reset()
	var goal: Vector3 = arena.map.path_step(Vector3(-4.0, 1.8, -7.2), Vector3(5.5, 3.4, -6.9))
	check(goal.y > 1.6, "the bridge is the way across, got %s" % goal)


func _spot(index: int) -> Vector3:
	var s: RefCounted = arena.map.surfaces[index]
	if s.id == &"steps":
		return Vector3(-8.5, 0, 4.7)
	var middle := Vector2.ZERO
	for p in s.poly:
		middle += p
	middle /= s.poly.size()
	return Vector3(middle.x, s.height(middle), middle.y)


func _walk(at: Vector3, to: Vector3, from_id: int, to_id: int, kinds: Dictionary) -> void:
	var start := at
	var label := "%s to %s at %.0f" % [arena.map.surfaces[from_id].id, arena.map.surfaces[to_id].id, arena.map.clock]
	for i in 900:
		if at.distance_to(to) < 0.5:
			return
		var step: Vector3 = arena.map.path_step(at, to)
		var flat := Vector2(step.x - at.x, step.z - at.z)
		if flat.length() < 0.02 and absf(step.y - at.y) < 0.02:
			break
		var next := Vector2(at.x, at.z) + flat.limit_length(0.12)
		var floor_y: float = arena.map.floor_height(Vector3(next.x, maxf(at.y, step.y), next.y))
		if is_inf(floor_y):
			# Over a gap: carry on to the far side in one leap.
			if flat.length() > 4.2:
				check(false, "%s: leap of %.1f from %s" % [label, flat.length(), at])
				return
			kinds.gap = kinds.get("gap", 0) + 1
			at = step
			continue
		var rise := floor_y - at.y
		if rise > 2.25:
			check(false, "%s: climb of %.2f at %s" % [label, rise, at])
			return
		if rise > 1.3:
			kinds.ledge = kinds.get("ledge", 0) + 1
		elif rise > 0.45:
			kinds.jump = kinds.get("jump", 0) + 1
		elif rise < -0.6:
			kinds.drop = kinds.get("drop", 0) + 1
		at = Vector3(next.x, floor_y, next.y)
	check(not _reachable(start, to_id), "%s: stuck at %s" % [label, at])


## The shrine cannot be reached from below once its way up is gone.
func _reachable(_from: Vector3, to_id: int) -> bool:
	return arena.map.surfaces[to_id].chunk not in [&"shrine_back", &"shrine"] or arena.map.clock < 43.0
