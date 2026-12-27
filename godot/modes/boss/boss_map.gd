class_name BossMap
extends RuinsMap
## The table: one floor with things on it. Also knows what stands in the way of something big.

const LAYOUT := "res://modes/boss/boss_layout.json"
## How close his middle may come to an open edge.
const BRINK := 1.25


func _init() -> void:
	super(LAYOUT)


## How far something this wide can go from here before it meets a thing or an edge: {far, what}.
## what is a block's id, "box" for the toybox, or "edge".
func way_ahead(from: Vector3, way: Vector3, radius: float) -> Dictionary:
	var flat := Vector2(from.x, from.z)
	var step := Vector2(way.x, way.z).normalized() * 0.12
	var gone := 0.0
	while gone < 30.0:
		flat += step
		gone += 0.12
		for s in surfaces:
			if s.is_block and s.middle.distance_to(flat) < s.reach + radius and _gap(flat, s.poly) < radius:
				return {far = gone, what = s.id}
		if flat.y - radius < float(data.box.z0) and step.y < 0.0:
			if absf(flat.x) < float(data.box.x) + 0.6:
				return {far = gone, what = &"box"}
		if _gap_inside(flat) < BRINK and _leaving(flat, step):
			return {far = gone, what = &"edge"}
	return {far = gone, what = &"edge"}


func _gap(at: Vector2, poly: PackedVector2Array) -> float:
	return 0.0 if Geometry2D.is_point_in_polygon(at, poly) else at.distance_to(_closest(at, poly))


func _gap_inside(at: Vector2) -> float:
	var poly := surfaces[0].poly
	return at.distance_to(_closest(at, poly)) if Geometry2D.is_point_in_polygon(at, poly) else -1.0


func _leaving(at: Vector2, step: Vector2) -> bool:
	return _gap_inside(at + step) < _gap_inside(at)


## The nearest place at least this far from every open edge.
func keep_in(at: Vector3, margin: float) -> Vector3:
	var flat := Vector2(at.x, at.z)
	var middle := Vector2(0, -0.3)
	for i in 40:
		if _gap_inside(flat) >= margin:
			break
		flat = flat.move_toward(middle, 0.25)
	return Vector3(flat.x, at.y, flat.y)


## Is there a block here, or within this far of it?
func block_near(at: Vector3, margin := 0.0) -> StringName:
	for s in surfaces:
		if s.is_block and _gap(Vector2(at.x, at.z), s.poly) <= margin:
			return s.id
	return &""


## The nearest clear floor for something that needs this much room.
func clear_spot(at: Vector3, room: float) -> Vector3:
	var out := keep_in(Vector3(at.x, 0, at.z), room)
	for i in 30:
		if block_near(out, room) == &"" and out.z > float(data.box.z0) + 1.0 + room:
			break
		out = out.move_toward(Vector3(0, 0, 0.6), 0.3)
	return out
