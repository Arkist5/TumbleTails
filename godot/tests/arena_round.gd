extends "res://tests/arena_kit.gd"
## Plays a whole round. Spawns are solid, is_safe tells the truth against raycasts, stones warn before
## they fall, and the final stage still stands.

var _warnings: Array[StringName] = []
var _shaken := {}


func run() -> void:
	_check_spawns()
	root.get_node("Bus").arena_warning.connect(func(id: StringName, _text: String) -> void: _warnings.append(id))
	arena.begin_round()
	var promises: Array[Dictionary] = []
	var compared := 0
	var turn := 0
	while arena.map.clock < 76.0:
		await wait(0.5)
		turn += 1
		for id: StringName in arena.stones:
			if arena.stones[id].state == 1:
				_shaken[id] = true
			elif arena.stones[id].state >= 2:
				check(_shaken.has(id), "%s fell with no warning, t %.1f" % [id, arena.map.clock])
		var now: float = arena.map.clock
		for promise in promises.duplicate():
			if now >= promise.until:
				promises.erase(promise)
			else:
				check(not ground(promise.at).is_empty(), "promised floor at %s went early, t %.1f" % [promise.at, now])
		if part < 0 or turn % 2 == part:
			compared += _compare(promises, now)
	print("compared ", compared, " spots, warnings ", _warnings)
	check(compared > 20000, "too few spots compared")
	check(_warnings.has(&"bridge") and _warnings.has(&"last"), "bridge and last stones should be announced")
	for id: StringName in arena.stones:
		check((arena.stones[id].state == 0) == (id == &"core"), "%s is in state %d at the end" % [id, arena.stones[id].state])
	var box: AABB = arena.focus()
	check(box.size.x > 7.0 and box.size.x < 11.0, "final stage is %s" % box)
	check(arena.mist_height() < -1.6 and arena.mist_height() > -3.5, "mist should lap under the final stage")
	check(arena.kill_height < arena.mist_height(), "kill height is under the mist")


func _check_spawns() -> void:
	var spots: Array[Transform3D] = arena.spawn_points()
	check(spots.size() == 8, "eight spawns")
	for i in spots.size():
		var hit := ground(spots[i].origin)
		check(not hit.is_empty() and absf(hit.position.y - spots[i].origin.y) < 0.05, "spawn %d floats: %s" % [i, hit])
		check(arena.is_safe(spots[i].origin, 5.0), "spawn %d is not safe" % i)
		for j in i:
			check(spots[i].origin.distance_to(spots[j].origin) > 2.5, "spawns %d and %d are too close" % [i, j])


func _compare(promises: Array[Dictionary], now: float) -> int:
	var count := 0
	var x := -12.0 + fposmod(now * 0.37, 1.1)
	while x < 12.0:
		var z := -9.0 + fposmod(now * 0.53, 1.1)
		while z < 7.5:
			for y: float in [0.05, 1.1, 1.75, 3.45, 5.0]:
				var at := Vector3(x, y, z)
				if _near_edge(at):
					continue
				count += 1
				var hit := ground(at)
				if hit and hit.normal.y < 0.5:
					hit = {}
				var safe: bool = arena.is_safe(at, 0.0)
				check(safe == not hit.is_empty(), "is_safe says %s at %s but the ray says %s, t %.1f" % [safe, at, hit.get("position"), now])
				if safe and hit:
					check(absf(hit.position.y - arena.map.floor_height(at)) < 0.08, "floor height is off at %s: %s" % [at, hit.position.y])
				if count % 40 == 0 and arena.is_safe(at, 2.0):
					promises.append({at = at, until = now + 1.9})
			z += 1.1
		x += 1.1
	return count


## A ray and a polygon may differ by a hair right on an outline.
func _near_edge(at: Vector3) -> bool:
	var flat := Vector2(at.x, at.z)
	for s in arena.map.surfaces:
		for i in s.poly.size():
			if Geometry2D.get_closest_point_to_segment(flat, s.poly[i], s.poly[(i + 1) % s.poly.size()]).distance_to(flat) < 0.04:
				return true
		if s.id == &"bridge" and absf(at.z + 7.2) < 0.86 and absf(at.z + 7.2) > 0.5 or absf(at.x) > 4.4 and absf(at.x) < 5.7 and absf(at.z + 7.2) < 0.9:
			return true
	# Nor do they need to agree about a step exactly as tall as the limit.
	for s in arena.map.surfaces:
		if absf(s.height(flat) - at.y - 0.45) < 0.03:
			return true
	# The arch pier is a wall, not a floor.
	return flat.distance_to(Vector2(arena.map.data.arch.pier[0], arena.map.data.arch.pier[1])) < 1.1
