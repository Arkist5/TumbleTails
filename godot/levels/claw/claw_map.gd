class_name ClawMap
extends RuinsMap
## Where you can stand among the prizes, and which holes in the floor the claw can let go over.

const LAYOUT := "res://levels/claw/claw_layout.json"

var falls: Dictionary[StringName, float] = {}
## [middle of the hole, when it opens]. The chute has always been open.
var _holes: Array[Array] = []


func _init() -> void:
	super(LAYOUT)
	_holes.append([Vector2(data.chute.x, data.chute.z), 0.0])
	for chunk: Dictionary in data.chunks:
		falls[StringName(chunk.id)] = float(chunk.fall)
		if chunk.fall > 0.0:
			_holes.append([_middle(points(chunk.poly)), chunk.fall + 1.0])


## The nearest open hole with some way to go to it, so there is time to get loose.
func hole_for(at: Vector3, least := 4.2) -> Vector3:
	var flat := Vector2(at.x, at.z)
	var best: Vector2 = _holes[0][0]
	var gap := INF
	for hole: Array in _holes:
		var far := flat.distance_to(hole[0])
		if clock >= hole[1] and far >= least and far < gap:
			gap = far
			best = hole[0]
	return Vector3(best.x, 0.0, best.y)


## From over a hole, the shortest way to something to stand on. Nothing when there already is.
func way_home(at: Vector3) -> Vector3:
	if is_floor(at):
		return Vector3.ZERO
	for ring in 9:
		var far := 0.6 + ring * 0.5
		for i in 16:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			if is_floor(at + way * far) and is_floor(at + way * (far + 0.7)):
				return way * (far + 0.7)
	return Vector3.ZERO


## A place the claw can put its fingers down: on a tray, clear of the glass.
func claw_spot(at: Vector3) -> Vector3:
	var glass: Dictionary = data.glass
	at.x = clampf(at.x, -glass.x + 1.9, glass.x - 1.9)
	at.z = clampf(at.z, glass.back + 1.7, glass.front - 1.7)
	var i := surface_under(Vector3(at.x, 6.0, at.z))
	at.y = surfaces[i].height(Vector2(at.x, at.z)) if i >= 0 else 0.0
	return at
