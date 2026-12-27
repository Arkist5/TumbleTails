class_name FactoryFloor
extends RefCounted
## Two packing lines joined by three ramps. The two holes are real, as
## are the jumps to the prize boxes. Routes stay on the main floor until
## the final jump. Allow a paw's width at the corners.

const RISE := 1.1
const PRESSES := [Vector3(-12.8,0.,3.2),Vector3(12.8,0.,3.2),Vector3(0.,RISE,-9.6)]
const BONUSES := [Vector3(-20.65,.76,3.2),Vector3(20.65,.76,3.2),Vector3(0.,RISE+.76,-17.85)]
const RAMP_X := [-12.8,0.,12.8]
const GAPS := [AABB(Vector3(-10.25,-20.,-7.05),Vector3(7.7,40.,7.7)),
		AABB(Vector3(2.55,-20.,-7.05),Vector3(7.7,40.,7.7))]

var corners: Array[Vector3] = []
var lengths: Array[PackedFloat32Array] = []


func _init() -> void:
	for hole in GAPS:
		for dx in [hole.position.x-.22,hole.end.x+.22]:
			for dz in [hole.position.z-.22,hole.end.z+.22]:
				corners.append(Vector3(dx,RISE if dz < 0. else 0.,dz))
	for a in corners:
		var line := PackedFloat32Array()
		for b in corners:
			line.append(a.distance_to(b) if across(a,b) else INF)
		lengths.append(line)
	for k in corners.size():
		for i in corners.size():
			for j in corners.size():
				lengths[i][j] = minf(lengths[i][j],lengths[i][k]+lengths[k][j])


static func height(at: Vector3, margin := 0.) -> float:
	if absf(at.x) <= 16. - margin and absf(at.z) <= 12.8 - margin:
		if at.z <= -6.4 - margin:
			return RISE
		if at.z >= margin:
			return 0.
		for x: float in RAMP_X:
			if absf(at.x-x) <= 3.2 - margin:
				return clampf(-at.z/6.4,.0,1.)*RISE
	for bonus: Vector3 in BONUSES:
		if absf(at.x-bonus.x) <= 3.2-margin and absf(at.z-bonus.z) <= 3.2-margin:
			return bonus.y
	return -INF


static func across(a: Vector3, b: Vector3) -> bool:
	for hole: AABB in GAPS:
		if hole.intersects_segment(a,b) != null:
			return false
	return true


func step(a: Vector3, b: Vector3) -> Vector3:
	if across(a,b):
		return b
	var choice := -1
	var best := INF
	var to := PackedFloat32Array()
	for corner in corners:
		to.append(corner.distance_to(b) if across(corner,b) else INF)
	for i in corners.size():
		if not across(a,corners[i]):
			continue
		var distance := a.distance_to(corners[i])
		for j in corners.size():
			var route := distance + lengths[i][j] + to[j] + .01 * corners[i].distance_to(b)
			if route < best:
				best = route
				choice = i
	if choice >= 0:
		return corners[choice]
	# A tumble took us inside the clearance margin. Step back onto a
	# ramp or toward the open floor on the side we were headed for.
	for hole: AABB in GAPS:
		if not hole.has_point(a):
			continue
		if absf(a.z + 3.2) >= absf(a.x - hole.get_center().x):
			return Vector3(a.x, RISE if a.z < -3.2 else 0., -8. if a.z < -3.2 else 1.6)
		var lane := hole.position.x - 1.6 if a.x < hole.get_center().x else hole.end.x + 1.6
		return Vector3(lane,a.y,a.z)
	return b
