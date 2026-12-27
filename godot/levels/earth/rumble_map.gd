class_name RumbleMap
extends RuinsMap
## Where the columns are, how high they stand right now, and how to get from one to the next.
## Every surface is one hexagon. Heights change, so routes are worked out for the columns as they
## will stand, one goal at a time, and forgotten whenever the mountain moves.

const LAYOUT := "res://levels/earth/rumble_layout.json"
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]
## A wave this close is something to get away from. Longer, and bots would never be caught.
const NERVES := 0.5

var radius := 1.85
var centres := PackedVector2Array()
var cells: Array[Vector2i] = []
var by_cell: Dictionary[Vector2i, int] = {}
## Height each column has, or is on its way to.
var rest := PackedFloat32Array()
## When the wave next throws whoever stands here, on `clock`.
var pops := PackedFloat32Array()
## Runes that are lit. Bots like to come down on one.
var lit := {}
var _beside: Array[PackedInt32Array] = []
## goal -> which column to go to next from each column, or -1.
var _ways := {}
var _ways_until := -1.0


func _init(file := LAYOUT) -> void:
	super(file)


func _prepare() -> void:
	radius = data.radius
	for i in surfaces.size():
		var chunk: Dictionary = data.chunks[i]
		surfaces[i].middle = Vector2(chunk.x, chunk.z)
		centres.append(surfaces[i].middle)
		cells.append(Vector2i(chunk.q, chunk.r))
		by_cell[cells[i]] = i
		rest.append(chunk.y)
		pops.append(INF)


func _find_links() -> void:
	for i in cells.size():
		var beside := PackedInt32Array()
		for side in SIDES:
			if by_cell.has(cells[i] + side):
				beside.append(by_cell[cells[i] + side])
		_beside.append(beside)


func reset() -> void:
	clock = 0.0
	lit.clear()
	for i in surfaces.size():
		rest[i] = data.chunks[i].y
		surfaces[i].a = rest[i]
		pops[i] = INF
	forget_ways()


func forget_ways() -> void:
	_ways.clear()


static func away(a: Vector2i, b: Vector2i) -> int:
	var gap := a - b
	return maxi(maxi(absi(gap.x), absi(gap.y)), absi(gap.x + gap.y))


## The column whose hexagon holds this spot, fallen or not, or -1.
func column_at(x: float, z: float) -> int:
	var flat := Vector2(x, z) - centres[by_cell[Vector2i.ZERO]]
	var r := flat.y / (1.5 * radius)
	var q := flat.x / (sqrt(3.0) * radius) - r / 2.0
	var s := -q - r
	var cq := roundf(q)
	var cr := roundf(r)
	var off := Vector3(absf(cq - q), absf(cr - r), absf(roundf(s) - s))
	if off.x > off.y and off.x > off.z:
		cq = -cr - roundf(s)
	elif off.y > off.z:
		cr = -cq - roundf(s)
	return by_cell.get(Vector2i(int(cq), int(cr)), -1)


## Here a higher column is a wall to climb, not a hole, so only empty air is no floor.
func surface_under(at: Vector3, ahead := 0.0) -> int:
	var i := column_at(at.x, at.z)
	return i if i >= 0 and clock + ahead < surfaces[i].fall else -1


func threatens(at: Vector3, ahead: float) -> bool:
	var i := column_at(at.x, at.z)
	if i < 0 or is_inf(pops[i]) or at.y > surfaces[i].a + 1.3:
		return false
	return pops[i] - clock < minf(ahead, NERVES)


func _nearest(at: Vector3) -> int:
	var i := surface_under(at)
	if i >= 0:
		return i
	var best := INF
	for k in centres.size():
		if clock >= surfaces[k].fall:
			continue
		var gap := centres[k].distance_squared_to(Vector2(at.x, at.z))
		if gap < best:
			best = gap
			i = k
	return i


func path_step(from: Vector3, to: Vector3) -> Vector3:
	var start := _nearest(from)
	var goal := _nearest(to)
	if start < 0 or goal < 0:
		return to
	var there := Vector2(to.x, to.z)
	if start != goal:
		var next := _way_to(goal)[start]
		if next >= 0:
			return _step_over(Vector2(from.x, from.z), there, start, next)
		goal = start
	return _lift(_inside(there, surfaces[goal]), goal)


func _step_over(here: Vector2, there: Vector2, start: int, next: int) -> Vector3:
	var across := (centres[next] - centres[start]).normalized()
	var along := Vector2(-across.y, across.x)
	var edge := (centres[start] + centres[next]) / 2.0
	# Cross where a straight walk would, but never right at a corner.
	var ahead := maxf((edge - here).dot(across), 0.0)
	var toward := there - here
	var drift := toward.dot(along) / maxf(toward.dot(across), 0.5) * ahead
	var share := clampf((here - edge).dot(along) + drift, -radius * 0.3, radius * 0.3)
	var gate := edge + along * share
	if ahead > 0.8:
		return _lift(gate, start)
	return _lift(gate + across * 0.8, next)


## Spreads out from the goal, cheapest first, until every column knows its next step.
func _way_to(goal: int) -> PackedInt32Array:
	if clock >= _ways_until:
		_ways.clear()
		_ways_until = INF
		for s in surfaces:
			for moment: float in [s.fall - CAUTION, s.fall]:
				if moment > clock:
					_ways_until = minf(_ways_until, moment)
	if _ways.has(goal):
		return _ways[goal]
	var next := PackedInt32Array()
	next.resize(cells.size())
	next.fill(-1)
	var cost := PackedFloat32Array()
	cost.resize(cells.size())
	cost.fill(INF)
	cost[goal] = 0.0
	var open: Array[int] = [goal]
	while open:
		var here: int = open.pop_front()
		# You may leave a column that is about to go, never step onto one.
		if clock + CAUTION >= surfaces[here].fall:
			continue
		for from in _beside[here]:
			if clock >= surfaces[from].fall:
				continue
			var rise := rest[here] - rest[from]
			var price := cost[here] + 1.0 + (0.0 if rise < STEP else 0.7 if rise < HOP else 2.2 if rise < LEDGE else 40.0)
			if lit.has(here) and absf(rise) > 0.5:
				price -= 0.9
			if price < cost[from] - 0.001:
				cost[from] = price
				next[from] = here
				open.append(from)
	_ways[goal] = next
	return next
