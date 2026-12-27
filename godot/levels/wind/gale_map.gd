class_name GaleMap
extends RuinsMap
## Floors of Galesail Peaks: islands, sloping rope bridges, and vents that count as a way up.

const LAYOUT := "res://levels/wind/gale_layout.json"


func _init() -> void:
	super(LAYOUT)


func _prepare() -> void:
	for bridge: Dictionary in data.bridges:
		var from := Vector3(bridge.from[0], bridge.from[1], bridge.from[2])
		var to := Vector3(bridge.to[0], bridge.to[1], bridge.to[2])
		var way := Vector2(to.x - from.x, to.z - from.z)
		var rise := way * (to.y - from.y) / way.length_squared()
		_add(bridge.id, bridge.id, bridge_poly(bridge), from.y - rise.dot(Vector2(from.x, from.z)), bridge.fall, rise.x, rise.y)
	super()


static func bridge_poly(bridge: Dictionary) -> PackedVector2Array:
	var a := Vector2(bridge.from[0], bridge.from[2])
	var b := Vector2(bridge.to[0], bridge.to[2])
	var out := (b - a).normalized() * 0.12
	var side := out.normalized().orthogonal() * float(bridge.half)
	return PackedVector2Array([a - out - side, b + out - side, b + out + side, a - out + side])


func _find_links() -> void:
	super()
	for vent: Dictionary in data.vents:
		if not vent.get("to"):
			continue
		var link := Link.new()
		link.from = surface_under(Vector3(vent.at[0], vent.at[1] + 0.1, vent.at[2]))
		for i in surfaces.size():
			if surfaces[i].id == StringName(vent.to):
				link.to = i
		link.near_a = Vector2(vent.at[0], vent.at[2])
		link.near_b = link.near_a
		link.far_a = Vector2(vent.land[0], vent.land[1])
		link.far_b = link.far_a
		link.cost = 1.0
		_links.append(link)


## How far it is to the end of the floor this way, up to `most`.
func room(at: Vector3, way: Vector3, most: float, ahead := 0.0) -> float:
	var gone := 0.5
	while gone < most:
		var spot := at + way * gone
		spot.y += 0.4
		if surface_under(spot, ahead) < 0:
			return gone
		gone += 0.5
	return most
