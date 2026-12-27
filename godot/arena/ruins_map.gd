class_name RuinsMap
extends RefCounted
## The truth about where you can stand and how to get around. Pure data and geometry, no nodes,
## so bots and tests can ask at any moment without touching physics.

const FILE := "res://arena/ruins_layout.json"
const STEP := 0.45
const HOP := 1.25
const LEDGE := 2.2
const LEAP := 3.2
## Floors that touch along less than this only meet at a corner, with a drop on either side of it.
const DOORWAY := 0.5
## Bots stop planning routes over stone this long before it goes.
const CAUTION := 2.0
## Size of the lookup squares that say which surfaces are near a spot.
const CELL := 0.5


class Surface:
	var id: StringName
	var chunk: StringName
	var poly: PackedVector2Array
	## Height is a + b * x + c * z, so stairs and the leaning column are surfaces too.
	var a := 0.0
	var b := 0.0
	var c := 0.0
	var fall := INF
	var is_block := false
	var middle := Vector2.ZERO
	## How far a block pushes a walker aside.
	var reach := 0.0
	## Blocks standing on this one, as indices.
	var blocks := PackedInt32Array()

	func height(at: Vector2) -> float:
		return a + b * at.x + c * at.y


class Link:
	var from := 0
	var to := 0
	## The stretch of the edge you can cross, and the matching stretch on the far side.
	var near_a := Vector2.ZERO
	var near_b := Vector2.ZERO
	var far_a := Vector2.ZERO
	var far_b := Vector2.ZERO
	var cost := 0.0
	## Getting on or off a block: any side will do, so the crossing is picked on the way.
	var block := -1


var data: Dictionary
var surfaces: Array[Surface] = []
var clock := 0.0
var _links: Array[Link] = []
## _next[from * count + to] is the link to take, or -1.
var _next := PackedInt32Array()
var _routes_until := -1.0
var _cells: Dictionary[Vector2i, PackedInt32Array] = {}


## Other levels give their own layout file. Stairs, bridge and blocks may be left out of it.
func _init(file := FILE) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(file))
	for chunk: Dictionary in data.chunks:
		_add(chunk.id, chunk.id, points(chunk.poly), chunk.y, chunk.fall)
	if data.has("stairs"):
		var stairs: Dictionary = data.stairs
		var slope: float = (stairs.y1 - stairs.y0) / (stairs.z1 - stairs.z0)
		_add(&"stairs", stairs.chunk, points(stairs.poly), stairs.y0 - slope * stairs.z0, _fall_of(stairs.chunk), 0.0, slope)
	if data.has("bridge"):
		_add_bridge()
	for block: Dictionary in data.get("blocks", []):
		var top := _add(block.id, block.chunk, block_poly(block), block.y + block.size[1], _fall_of(block.chunk))
		top.is_block = true
	_prepare()
	_find_links()


func _prepare() -> void:
	for i in surfaces.size():
		var s := surfaces[i]
		s.middle = _middle(s.poly)
		s.reach = s.middle.distance_to(s.poly[0]) + 0.45
		if s.is_block:
			for floor_below in surfaces:
				if floor_below.id == s.chunk:
					floor_below.blocks.append(i)
		var box := Rect2(s.poly[0], Vector2.ZERO)
		for p in s.poly:
			box = box.expand(p)
		var low := Vector2i((box.position / CELL).floor())
		var high := Vector2i((box.end / CELL).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				var cell := Vector2i(x, y)
				var here: PackedInt32Array = _cells.get(cell, PackedInt32Array())
				here.append(i)
				_cells[cell] = here


static func points(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in list:
		out.append(Vector2(p[0], p[1]))
	return out


static func block_poly(block: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var half := Vector2(block.size[0], block.size[2]) / 2.0
	if block.get("round", false):
		for i in 12:
			out.append(Vector2(block.x, block.z) + Vector2.from_angle(TAU * i / 12.0) * half.x)
		return out
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(Vector2(block.x, block.z) + (corner * half).rotated(-block.yaw))
	return out


func _add(id: StringName, chunk: StringName, poly: PackedVector2Array, a: float, fall: float, b := 0.0, c := 0.0) -> Surface:
	var s := Surface.new()
	s.id = id
	s.chunk = chunk
	s.poly = poly
	s.a = a
	s.b = b
	s.c = c
	s.fall = fall if fall > 0.0 else INF
	surfaces.append(s)
	return s


func _add_bridge() -> void:
	var bridge: Dictionary = data.bridge
	var from := Vector3(bridge.from[0], bridge.from[1], bridge.from[2])
	var to := Vector3(bridge.to[0], bridge.to[1], bridge.to[2])
	var slope := (to.y - from.y) / (to.x - from.x)
	var half: float = bridge.half
	var poly := PackedVector2Array([Vector2(from.x, from.z - half), Vector2(to.x, to.z - half), Vector2(to.x, to.z + half), Vector2(from.x, from.z + half)])
	_add(&"bridge", &"bridge", poly, from.y - slope * from.x, bridge.fall, slope)


func _fall_of(chunk: StringName) -> float:
	for c: Dictionary in data.chunks:
		if c.id == chunk:
			return c.fall
	return 0.0


func reset() -> void:
	clock = 0.0
	_routes_until = -1.0


func stands(s: Surface, ahead := 0.0) -> bool:
	return clock + ahead < s.fall


## Highest standing surface at or just above foot height. Anything lower is where you would land.
func surface_under(at: Vector3, ahead := 0.0) -> int:
	var flat := Vector2(at.x, at.z)
	var best := -1
	var best_height := -INF
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	if not _cells.has(cell):
		return -1
	for i in _cells[cell]:
		var s := surfaces[i]
		var height := s.a + s.b * at.x + s.c * at.z
		if height > at.y + STEP or height <= best_height or clock + ahead >= s.fall:
			continue
		if Geometry2D.is_point_in_polygon(flat, s.poly):
			best = i
			best_height = height
	return best


func floor_height(at: Vector3) -> float:
	var i := surface_under(at)
	return surfaces[i].height(Vector2(at.x, at.z)) if i >= 0 else -INF


func is_floor(at: Vector3, ahead := 0.0) -> bool:
	var now := surface_under(at)
	return now >= 0 and stands(surfaces[now], ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	var start := _nearest(from)
	var goal := _nearest(to)
	if start < 0 or goal < 0:
		return to
	var here := Vector2(from.x, from.z)
	var there := Vector2(to.x, to.z)
	if start == goal:
		return _lift(_around(here, _inside(there, surfaces[goal]), start), goal)
	_refresh_routes()
	var link_index := _next[start * surfaces.size() + goal]
	if link_index < 0:
		var closest := Geometry2D.get_closest_point_to_segment(there, here, there)
		return _lift(_around(here, _inside(closest, surfaces[start]), start), start)
	var link := _links[link_index]
	if link.block >= 0:
		return _cross_block(link, here, there, start)
	var share := _best_share(link, here, there, start)
	var gate := link.near_a.lerp(link.near_b, share)
	var far := link.far_a.lerp(link.far_b, share)
	if here.distance_to(gate) > 0.7:
		return _lift(_around(here, gate, start), start)
	var target := surfaces[link.to]
	var inward := (target.middle - far).limit_length(0.7)
	return _lift(_inside(far + inward, target), link.to)


## Where along an edge to cross: the shortest way through that no block stands in front of.
func _best_share(link: Link, here: Vector2, there: Vector2, start: int) -> float:
	var best := 0.5
	var least := INF
	for i in 9:
		var gate := link.near_a.lerp(link.near_b, i / 8.0)
		var walk := here.distance_to(gate) + gate.distance_to(there)
		if not _around(here, gate, start).is_equal_approx(gate):
			walk += 3.0
		if walk < least:
			least = walk
			best = i / 8.0
	return best


func _cross_block(link: Link, here: Vector2, there: Vector2, start: int) -> Vector3:
	var block := surfaces[link.block]
	var middle := block.middle
	if link.to == link.block:
		var side := _closest(here, block.poly)
		if here.distance_to(side) > 0.7:
			return _lift(_around(here, side, start), start)
		return _lift(side.move_toward(middle, 0.4), link.to)
	var edge := _closest(there, block.poly)
	return _lift(edge + (edge - middle).normalized() * 0.7, link.to)


func _lift(flat: Vector2, index: int) -> Vector3:
	return Vector3(flat.x, surfaces[index].height(flat), flat.y)


func _nearest(at: Vector3) -> int:
	var found := surface_under(at)
	if found >= 0:
		return found
	var flat := Vector2(at.x, at.z)
	var best := INF
	for i in surfaces.size():
		var s := surfaces[i]
		if not stands(s):
			continue
		var on := _inside(flat, s)
		var gap := Vector3(on.x, s.height(on), on.y).distance_squared_to(at)
		if gap < best:
			best = gap
			found = i
	return found


static func _middle(poly: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in poly:
		sum += p
	return sum / poly.size()


static func _inside(at: Vector2, s: Surface) -> Vector2:
	if Geometry2D.is_point_in_polygon(at, s.poly):
		return at
	var best := s.poly[0]
	for i in s.poly.size():
		var p := Geometry2D.get_closest_point_to_segment(at, s.poly[i], s.poly[(i + 1) % s.poly.size()])
		if p.distance_squared_to(at) < best.distance_squared_to(at):
			best = p
	return best.move_toward(s.middle, 0.35)


## Sidestep a block standing in the way on the same floor.
func _around(here: Vector2, there: Vector2, index: int) -> Vector2:
	for i in surfaces[index].blocks:
		var s := surfaces[i]
		var middle := s.middle
		var reach := s.reach
		var near := Geometry2D.get_closest_point_to_segment(middle, here, there)
		if near.distance_to(middle) >= reach or there.distance_to(middle) < reach or here.distance_to(middle) < 0.2:
			continue
		var side := 1.0 if (there - here).cross(middle - here) < 0.0 else -1.0
		var around := _tangent(here, middle, reach, side)
		if not _level_floor(around, surfaces[index].height(here)):
			around = _tangent(here, middle, reach, -side)
		if not _level_floor(around, surfaces[index].height(here)):
			return there
		return around
	return there


func _level_floor(at: Vector2, height: float) -> bool:
	var i := surface_under(Vector3(at.x, height, at.y))
	return i >= 0 and absf(surfaces[i].height(at) - height) < STEP


static func _tangent(here: Vector2, middle: Vector2, reach: float, side: float) -> Vector2:
	var across := middle - here
	var gap := across.length()
	if gap <= reach + 0.05:
		return here + (across / gap).rotated(side * PI / 2.0) * 0.6 - across / gap * 0.25
	return here + across.rotated(side * asin(reach / gap)).normalized() * (sqrt(gap * gap - reach * reach) + 0.3)


func _find_links() -> void:
	for i in surfaces.size():
		for j in surfaces.size():
			if i != j:
				_link(i, j)


func _link(i: int, j: int) -> void:
	var one := surfaces[i]
	var two := surfaces[j]
	if one.chunk == two.chunk:
		_link_nested(i, j)
		return
	var best_gap := INF
	var near: Array[Vector2] = []
	var far: Array[Vector2] = []
	# Walk one's outline and keep the longest run of points that sit close to two's outline.
	for k in one.poly.size():
		var a := one.poly[k]
		var b := one.poly[(k + 1) % one.poly.size()]
		var steps := maxi(2, ceili(a.distance_to(b) / 0.2))
		for n in steps + 1:
			var p := a.lerp(b, float(n) / steps)
			var q := _closest(p, two.poly)
			if _by_the_stairs(p, one) or _by_the_stairs(q, two):
				continue
			var gap := p.distance_to(q)
			if gap < best_gap - 0.15:
				best_gap = gap
				near = [p]
				far = [q]
			elif gap < best_gap + 0.15:
				near.append(p)
				far.append(q)
	if near.is_empty():
		return
	var middle := near[near.size() / 2]
	var rise := two.height(far[near.size() / 2]) - one.height(middle)
	if best_gap > LEAP or rise > LEDGE or (best_gap > 0.6 and (rise > 0.4 or _crosses_air_over_floor(middle, far[near.size() / 2], i, j))):
		return
	var ends := _spread(near)
	if best_gap < 0.65 and not one.is_block and not two.is_block and near[ends.x].distance_to(near[ends.y]) < DOORWAY:
		return
	var link := Link.new()
	link.from = i
	link.to = j
	link.near_a = near[ends.x].lerp(near[ends.y], 0.12)
	link.near_b = near[ends.y].lerp(near[ends.x], 0.12)
	link.far_a = far[ends.x].lerp(far[ends.y], 0.12)
	link.far_b = far[ends.y].lerp(far[ends.x], 0.12)
	link.cost = 0.3 + best_gap * 1.5 + (0.0 if rise < STEP else 1.2 if rise < HOP else 3.0) + (0.6 if rise < -1.0 else 0.0)
	if two.is_block or one.is_block:
		link.cost += 0.4
	_links.append(link)


## Blocks and the stairs stand on their own floor: inside its outline, not beside it.
func _link_nested(i: int, j: int) -> void:
	var small := surfaces[i] if surfaces[i].id != surfaces[i].chunk else surfaces[j]
	var big := surfaces[j] if small == surfaces[i] else surfaces[i]
	if big.id != big.chunk:
		return
	var link := Link.new()
	link.from = i
	link.to = j
	link.cost = 1.6
	if small.is_block:
		link.block = surfaces.find(small)
	else:
		# The foot of the stairs is their front edge.
		link.near_a = small.poly[2].lerp(small.poly[3], 0.15)
		link.near_b = small.poly[3].lerp(small.poly[2], 0.15)
		link.far_a = link.near_a
		link.far_b = link.near_b
		if i == surfaces.find(small):
			link.far_a += Vector2(0, 0.8)
			link.far_b += Vector2(0, 0.8)
		link.cost = 0.3
	_links.append(link)


## The strip beside the stairs is too narrow to walk down.
func _by_the_stairs(at: Vector2, on: Surface) -> bool:
	if not data.has("stairs") or on.id != data.stairs.chunk:
		return false
	var steps := points(data.stairs.poly)
	return Geometry2D.is_point_in_polygon(at, steps) or at.distance_to(_closest(at, steps)) < 0.6


static func _closest(p: Vector2, poly: PackedVector2Array) -> Vector2:
	var best := poly[0]
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


static func _spread(list: Array[Vector2]) -> Vector2i:
	var best := Vector2i.ZERO
	var widest := -1.0
	for i in list.size():
		for j in range(i, list.size()):
			var gap := list[i].distance_squared_to(list[j])
			if gap > widest:
				widest = gap
				best = Vector2i(i, j)
	return best


func _crosses_air_over_floor(a: Vector2, b: Vector2, i: int, j: int) -> bool:
	var middle := a.lerp(b, 0.5)
	for k in surfaces.size():
		if k != i and k != j and is_inf(surfaces[k].fall) and Geometry2D.is_point_in_polygon(middle, surfaces[k].poly):
			return true
	return false


func _refresh_routes() -> void:
	if clock < _routes_until:
		return
	var count := surfaces.size()
	var cost := PackedFloat32Array()
	cost.resize(count * count)
	cost.fill(INF)
	_next.resize(count * count)
	_next.fill(-1)
	_routes_until = INF
	for s in surfaces:
		if s.fall - CAUTION > clock and not is_inf(s.fall):
			_routes_until = minf(_routes_until, s.fall - CAUTION)
		elif s.fall > clock and not is_inf(s.fall):
			_routes_until = minf(_routes_until, s.fall)
	for index in _links.size():
		var link := _links[index]
		# You may leave a stone that is about to go, never step onto one.
		if not stands(surfaces[link.from]) or not stands(surfaces[link.to], CAUTION):
			continue
		var at := link.from * count + link.to
		var span := surfaces[link.from].middle.distance_to(surfaces[link.to].middle)
		if link.cost + span * 0.25 < cost[at]:
			cost[at] = link.cost + span * 0.25
			_next[at] = index
	for k in count:
		for i in count:
			var first := cost[i * count + k]
			if is_inf(first):
				continue
			for j in count:
				var through := first + cost[k * count + j]
				if through < cost[i * count + j] and i != j:
					cost[i * count + j] = through
					_next[i * count + j] = _next[i * count + k]
