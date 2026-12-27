extends SceneTree
## No route squeezes through a corner where two floors only just touch. Bots used to be sent
## round one behind the column bridge in Mossbell Ruins, and walked into the gap beside it.

const MAPS := ["res://arena/ruins_map.gd", "res://levels/wind/gale_map.gd", "res://levels/fire/ember_map.gd", "res://levels/water/tide_map.gd", "res://levels/gravity/star_map.gd"]
var failures := 0


func _initialize() -> void:
	for file: String in MAPS:
		var map: RefCounted = load(file).new()
		var ways := 0
		for link: RefCounted in map._links:
			var one: RefCounted = map.surfaces[link.from]
			var two: RefCounted = map.surfaces[link.to]
			if link.block >= 0 or one.is_block or two.is_block or link.near_a.distance_to(link.far_a) > 0.65:
				continue
			ways += 1
			var wide: float = link.near_a.distance_to(link.near_b)
			_check(wide > 0.36, "%s: %s to %s is %.2f m wide" % [file.get_file(), one.id, two.id, wide])
		# Every floor can still be reached from every other at the start of a round.
		map.reset()
		map._refresh_routes()
		var count: int = map.surfaces.size()
		var lost := []
		for i in count:
			for j in count:
				if i != j and not map.surfaces[i].is_block and not map.surfaces[j].is_block and map._next[i * count + j] < 0:
					lost.append("%s to %s" % [map.surfaces[i].id, map.surfaces[j].id])
		_check(lost.is_empty(), "%s: no way from %s" % [file.get_file(), lost])
		print("  ", file.get_file(), ": ", ways, " doorways")
	# The very walk that went wrong: from the back of the west side down to the middle.
	var ruins: RefCounted = load(MAPS[0]).new()
	var at := Vector3(-4.6, 1.7, -4.6)
	for step in 400:
		var to: Vector3 = ruins.path_step(at, Vector3(0, 0, -1))
		var next := Vector2(at.x, at.z).move_toward(Vector2(to.x, to.z), 0.08)
		var way := (next - Vector2(at.x, at.z)).normalized() * 0.4
		for side: float in [-1.0, 1.0]:
			var paw := next + way.orthogonal() * side
			_check(ruins.is_floor(Vector3(paw.x, at.y, paw.y)), "room for both paws at %s" % at.snapped(Vector3.ONE * 0.1))
		if next.distance_to(Vector2(at.x, at.z)) < 0.01:
			break
		at = Vector3(next.x, maxf(ruins.floor_height(Vector3(next.x, at.y, next.y)), -9.0), next.y)
	_check(at.distance_to(Vector3(0, 0, -1)) < 1.0, "gets there: %s" % at)
	print("bots_doorways: ", "passed" if failures == 0 else "%d failed" % failures)
	quit(0 if failures == 0 else 1)


func _check(good: bool, what: String) -> void:
	if not good:
		print("  FAIL  ", what)
		failures += 1
