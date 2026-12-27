class_name EmberMap
extends RuinsMap
## Where you can stand in the forge. Low floors "fall" at the moment the lava covers them.

const LAYOUT := "res://levels/fire/fire_layout.json"

var falls := {}
var drowns := {}
var tops := {}


func _init() -> void:
	super(LAYOUT)
	for chunk: Dictionary in data.chunks:
		falls[StringName(chunk.id)] = float(chunk.fall)
		tops[StringName(chunk.id)] = float(chunk.y)
		drowns[StringName(chunk.id)] = bool(chunk.drowns)


func lava_at(when: float) -> float:
	var list: Array = data.lava
	for i in range(1, list.size()):
		if when < list[i][0]:
			return lerpf(list[i - 1][1], list[i][1], inverse_lerp(list[i - 1][0], list[i][0], when))
	return list[-1][1]
