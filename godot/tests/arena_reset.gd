extends "res://tests/arena_kit.gd"
## However messy a round got, the next one starts clean.


func run() -> void:
	await wait(1.0)
	var before := _snapshot()
	var nodes := arena.find_children("*", "", true, false).size()
	for lap in 2:
		arena.begin_round()
		await wait(1.0)
		arena.bell.body.linear_velocity = Vector3(3, 0, 6)
		for prop: Node in arena.props:
			prop.linear_velocity = Vector3(1, 13, -2)
		await wait(2.5)
		var smashed: int = arena.props.filter(func(p: Node) -> bool: return p.is_gone()).size()
		check(smashed >= 5, "pots thrown high should smash, got %d" % smashed)
		arena.map.clock = 44.0 + 14.0 * lap
		await wait(16.0)
		arena.end_round()
		check(arena.stones[&"west_outer"].state == 3, "the round should have broken something")
		arena.begin_round()
		arena.end_round()
		await wait(1.0)
		check(is_zero_approx(arena.map.clock), "clock is reset")
		var after := _snapshot()
		for key: String in before:
			var gap: float = before[key].distance_to(after[key])
			check(gap < 0.06, "%s is %.2f m from home" % [key, gap])
		check(arena.find_children("*", "", true, false).size() == nodes, "nodes left behind")
		check(root.get_tree().get_nodes_in_group(&"props").all(func(p: Node) -> bool: return not p.is_gone()), "a prop is still gone")


func _snapshot() -> Dictionary:
	var out := {}
	for id: StringName in arena.stones:
		out[String(id)] = arena.stones[id].global_position
	for prop: Node3D in arena.props:
		out[String(prop.name)] = prop.global_position
	out["bell"] = arena.bell.body.global_position
	return out
