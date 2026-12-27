class_name BallPark
extends Arena
## Paw Ball Park: a felt table in a toy stadium. It knows its floor, its goals, its bumpers and springs,
## and leaves the rules to the mode.

const ART := "res://modes/ball/meshes/park.glb"
const BUMPER := 0.86
const PAD := 0.95
## In the stuffing, or in the crowd's lap.
const STANDS := Vector3(15.4, 0, 9.7)

var ball: PawBall
var look: ParkLook
var goals: Array[ParkGoal] = []

var _bumpers: Array[Node3D] = []
var _pads: Array[Node3D] = []
var _bumped: Array[float] = []
var _sprung: Array[float] = []
var _rest: Dictionary[Object, float] = {}
var _cage: ShaderMaterial
var _hits: Array[Vector4] = [Vector4(0, 0, 0, 9), Vector4(0, 0, 0, 9), Vector4(0, 0, 0, 9), Vector4(0, 0, 0, 9)]
var _hit_at := 0


func _ready() -> void:
	title = "Paw Ball Park"
	music = &"music_ball"
	ambience = &"amb_stadium"
	kill_height = -3.4
	var art := _load_art()
	look = ParkLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	look.setup(art)
	_floor()
	_fence()
	for side in 2:
		var goal := ParkGoal.new()
		goal.name = "Goal%d" % side
		add_child(goal)
		goal.setup(side, art)
		goals.append(goal)
	for at in ParkMap.spots("bumpers"):
		_add_bumper(at, art)
	for at in ParkMap.spots("springs"):
		_add_spring(at, art)
	ball = PawBall.new()
	ball.name = "Ball"
	ball.park = self
	add_child(ball)
	for goal in goals:
		for wall in goal.soft_walls():
			ball.add_collision_exception_with(wall)
	ball.place(Vector3(0, PawBall.RADIUS, 0))


static func _load_art() -> Dictionary:
	var out := {}
	if not ResourceLoader.exists(ART):
		return out
	var scene: Node = (load(ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		out[String(node.name)] = node.mesh
	scene.free()
	return out


# ---- Solid things -----------------------------------------------------------------------

func _body(layer: int, shapes: Array) -> StaticBody3D:
	var out := StaticBody3D.new()
	out.collision_layer = layer
	out.collision_mask = 0
	for entry: Array in shapes:
		var holder := CollisionShape3D.new()
		holder.shape = entry[0]
		holder.transform = entry[1]
		out.add_child(holder)
	add_child(out)
	return out


static func _box(at: Vector3, size: Vector3, yaw := 0.0) -> Array:
	var box := BoxShape3D.new()
	box.size = size
	return [box, Transform3D(Basis(Vector3.UP, yaw), at)]


func _floor() -> void:
	var top := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for p in ParkMap.outline(6):
		var out := p + p.normalized() * 0.42
		points.append(Vector3(out.x, 0, out.y))
		points.append(Vector3(out.x, -1.0, out.y))
	top.points = points
	var shapes := [[top, Transform3D.IDENTITY]]
	for end: float in [-1.0, 1.0]:
		shapes.append(_box(Vector3(end * (ParkMap.line + ParkMap.deep * 0.5 + 0.3), -0.5, 0), Vector3(ParkMap.deep + 1.0, 1.0, ParkMap.wide * 2.0 + 0.8)))
	_body(Layers.WORLD, shapes)


## Low stuffed boards for animals, and above them the net that only the ball can feel.
func _fence() -> void:
	var ring := ParkMap.outline(10)
	var low := []
	var tall := []
	for index in ring.size():
		var a := ring[index]
		var b := ring[(index + 1) % ring.size()]
		var along := b - a
		var length := along.length()
		if length < 0.01:
			continue
		var out := Vector2(along.y, -along.x) / length
		if out.dot(a + b) < 0.0:
			out = -out
		var yaw := atan2(-along.y, along.x)
		if absf(a.x) > ParkMap.line - 0.01 and absf(b.x) > ParkMap.line - 0.01:
			# The goal is here: the ball's net starts over the bar.
			var over := (a + b) * 0.5 + out * 0.5
			tall.append(_box(Vector3(over.x, ParkMap.bar + 4.0, over.y), Vector3(length, 7.4, 1.0), yaw))
			continue
		var middle := (a + b) * 0.5
		tall.append(_box(Vector3(middle.x + out.x * 0.5, 4.5, middle.y + out.y * 0.5), Vector3(length + 0.3, 10.0, 1.0), yaw))
		if length < 3.0:
			low.append(_box(Vector3(middle.x + out.x * 0.2, ParkMap.board * 0.5 - 0.1, middle.y + out.y * 0.2), Vector3(length + 0.1, ParkMap.board + 0.2, 0.4), yaw))
		else:
			# The long side has a hole at the halfway line.
			var half := (length * 0.5 - ParkMap.gap) * 0.5
			for turn: float in [-1.0, 1.0]:
				low.append(_box(Vector3(turn * (ParkMap.gap + half), ParkMap.board * 0.5 - 0.1, middle.y + out.y * 0.2), Vector3(half * 2.0, ParkMap.board + 0.2, 0.4)))
	tall.append(_box(Vector3(0, 9.6, 0), Vector3(30, 1.0, 16)))
	_body(Layers.WORLD, low)
	_body(PawBall.CAGE, tall)
	_add_cage_look()


func _add_cage_look() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := ParkMap.outline(12)
	var rows := 9
	var far := 0.0
	var points: Array[Vector3] = []
	for index in ring.size() + 1:
		var a := ring[index % ring.size()]
		var b := ring[(index + 1) % ring.size()]
		var parts := maxi(1, int(a.distance_to(b) / 0.55))
		for part in parts:
			var p := a.lerp(b, float(part) / parts)
			points.append(Vector3(p.x, far, p.y))
			far += a.distance_to(b) / parts
		if index == ring.size():
			break
	for p in points:
		var q := Vector2(absf(p.x), absf(p.z)) - Vector2(ParkMap.line - ParkMap.corner, ParkMap.side - ParkMap.corner)
		var out := Vector2(maxf(q.x, 0.0) * signf(p.x), maxf(q.y, 0.0) * signf(p.z)).normalized()
		for row in rows:
			tool.set_normal(Vector3(out.x, 0, out.y))
			tool.set_uv(Vector2(p.y, row * 0.5))
			tool.add_vertex(Vector3(p.x, ParkMap.board + row * 0.5, p.z) + Vector3(out.x, 0, out.y) * 0.05)
	for index in points.size() - 1:
		if absf(points[index].x) > ParkMap.line - 0.05 and absf(points[index + 1].x) > ParkMap.line - 0.05:
			continue
		for row in rows - 1:
			var i := index * rows + row
			for v: int in [i, i + 1, i + rows, i + 1, i + rows + 1, i + rows]:
				tool.add_index(v)
	_cage = ParkLook.shared("cage")
	var sheet := ParkLook.show_mesh(tool.commit(), _cage)
	sheet.name = "Cage"
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.extra_cull_margin = 2.0
	add_child(sheet)


func _add_bumper(at: Vector3, art: Dictionary) -> void:
	var trunk := CylinderShape3D.new()
	trunk.radius = BUMPER
	trunk.height = 1.05
	var body := _body(Layers.WORLD, [[trunk, Transform3D(Basis.IDENTITY, Vector3(0, 0.52, 0))]])
	body.position = at
	body.add_to_group(&"bumper")
	if art.has("bumper"):
		body.add_child(ParkLook.show_mesh(art.bumper, ParkLook.shared("felt")))
	_bumpers.append(body)
	_bumped.append(9.0)


func _add_spring(at: Vector3, art: Dictionary) -> void:
	var ring := Node3D.new()
	ring.position = at
	add_child(ring)
	var pad := Node3D.new()
	ring.add_child(pad)
	if art.has("spring"):
		ring.add_child(ParkLook.show_mesh(art.spring, ParkLook.shared("felt")))
		pad.add_child(ParkLook.show_mesh(art.spring_pad, ParkLook.shared("felt")))
	_pads.append(pad)
	_sprung.append(9.0)


# ---- Arena ------------------------------------------------------------------------------

func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for index in 8:
		out.append(kickoff(index % 2, index / 2, 4))
	return out


## Where somebody stands when the ball is about to drop: one keeper back, the rest fanned out.
func kickoff(team: int, place: int, count: int) -> Transform3D:
	var back: float = [3.3, 5.6, 5.6, 9.4][place] if count > 3 else [3.3, 6.0, 9.4][place] if count == 3 else [3.4, 8.8][place] if count == 2 else 3.6
	var aside: float = [0.0, -2.9, 2.9, 0.0][place] if count > 3 else [1.4, -2.4, 0.0][place] if count == 3 else 0.0
	var way := ParkMap.goal_way(team)
	return Transform3D(Basis(Vector3.UP, way * PI * 0.5), Vector3(-way * back, 0.02, aside * way))


func focus() -> AABB:
	return AABB(Vector3(-ParkMap.line - 1.6, 0, -ParkMap.side), Vector3(ParkMap.line * 2.0 + 3.2, 3.0, ParkMap.side * 2.0))


func begin_round() -> void:
	_rest.clear()
	for goal in goals:
		goal.reset()
	ball.place(Vector3(0, PawBall.RADIUS, 0))


func is_safe(at: Vector3, _ahead := 1.0) -> bool:
	if at.y < -0.6:
		return false
	return ParkMap.room(at) > 0.38 or ParkMap.in_goal(at)


## Straight there, but round the bumpers and not over a spring by accident.
func path_step(from: Vector3, to: Vector3) -> Vector3:
	var line := Vector2(to.x - from.x, to.z - from.z)
	var length := line.length()
	if length < 0.4:
		return to
	var way := line / length
	for list: Array in [_bumpers, _pads]:
		for thing: Node3D in list:
			var at := thing.global_position
			var gap := Vector2(at.x - from.x, at.z - from.z)
			var along := gap.dot(way)
			var room := (BUMPER if list == _bumpers else PAD) + 0.5
			var off := gap - way * along
			if along < 0.0 or along > length or along > 3.4 or off.length() > room or gap.length() < room * 0.8:
				continue
			var aside := -off.normalized() if off.length() > 0.05 else way.orthogonal()
			# Pass on the side with more pitch.
			if ParkMap.room(at + Vector3(aside.x, 0, aside.y) * (room + 0.4)) < 0.7:
				aside = -aside
			return at + Vector3(aside.x, 0, aside.y) * (room + 0.35)
	return to


# ---- Things that push back --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for key: Object in _rest.keys():
		_rest[key] -= delta
		if _rest[key] <= 0.0:
			_rest.erase(key)
	for index in 2:
		_bumped[index] += delta
		_sprung[index] += delta
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT:
			continue
		_push_back(fighter)
		var at := fighter.center()
		# Right into the crowd's lap counts as out too.
		if (absf(at.x) > STANDS.x or at.z < -STANDS.z or at.z > STANDS.z) and at.y < 2.6:
			Bus.mode_moment.emit(&"crowd_catch", at, 0.5)
			look.cheer(0 if at.x < 0.0 else 1, 0.8, 0.5)
			fighter.fall_out()


func _push_back(fighter: Fighter) -> void:
	if _rest.has(fighter):
		return
	var limp := fighter.is_limp()
	var at := fighter.center() if limp else fighter.global_position
	for index in _bumpers.size():
		var gap := at - _bumpers[index].global_position
		var high := gap.y
		gap.y = 0.0
		var reach := BUMPER + (0.45 if limp else FighterDriver.RADIUS + 0.12)
		if gap.length() > reach or high > 1.7:
			continue
		var into := -fighter.velocity().dot(gap.normalized())
		if into < 1.2 and high < 0.8:
			continue
		var hard := clampf(into * 0.8 + 4.5, 6.0, 10.5)
		_rest[fighter] = 0.35
		fighter.glide = 0.28
		fighter.push((gap.normalized() * (hard + maxf(into, 0.0)) + Vector3.UP * 5.2) * 120.0)
		_boing(index, gap.normalized(), 0.6)
		return
	for index in _pads.size():
		var gap := at - _pads[index].global_position
		if Vector2(gap.x, gap.z).length() > PAD - 0.12 or gap.y > (0.6 if limp else 0.25):
			continue
		if not limp and not fighter.is_grounded():
			continue
		_rest[fighter] = 0.6
		var rise := 11.6
		if limp:
			fighter.push(Vector3.UP * (9.0 - minf(fighter.velocity().y, 0.0)) * 120.0)
		else:
			fighter.driver.leave_ground()
			fighter.driver.flow.y = rise
			fighter.driver.flow.x *= 1.15
			fighter.driver.flow.z *= 1.15
		_sprung[index] = 0.0
		Bus.mode_moment.emit(&"spring", _pads[index].global_position, 0.6)
		return


## The ball ran into a bumper: it always leaves faster than it came.
func bump_ball(bumper: Node3D) -> void:
	if _rest.has(ball) or ball.held:
		return
	_rest[ball] = 0.12
	var out := ball.global_position - bumper.global_position
	out.y = 0.0
	out = out.normalized()
	var speed := ball.linear_velocity
	var flat := Vector3(speed.x, 0, speed.z)
	flat = flat.slide(out) * 0.8 + out * clampf(flat.length() * 0.95 + 3.5, 8.5, 17.0)
	ball.linear_velocity = flat + Vector3.UP * 3.4
	ball.look.squash(-out, 0.34)
	_boing(_bumpers.find(bumper), out, 1.0)


func _boing(index: int, out: Vector3, power: float) -> void:
	_bumped[index] = 0.0
	Bus.mode_moment.emit(&"bumper", _bumpers[index].global_position + out * BUMPER + Vector3.UP * 0.6, power)


## The ball met the boards or the net above them.
func touch_net(point: Vector3, _normal: Vector3, hard: float) -> void:
	if hard < 4.0 or absf(point.x) > ParkMap.line + 0.2:
		return
	_hits[_hit_at] = Vector4(point.x, point.y, point.z, 0.0)
	_hit_at = (_hit_at + 1) % _hits.size()


func _process(delta: float) -> void:
	for index in _hits.size():
		_hits[index].w = minf(_hits[index].w + delta, 9.0)
	_cage.set_shader_parameter(&"hits", _hits)
	for index in _bumpers.size():
		var t := _bumped[index]
		var give := exp(-t * 6.0) * sin(t * 30.0 + 0.6)
		_bumpers[index].get_child(-1).scale = Vector3(1.0 + give * 0.16, 1.0 - give * 0.2, 1.0 + give * 0.16)
	for index in _pads.size():
		var t := _sprung[index]
		_pads[index].position.y = exp(-t * 7.0) * sin(t * 26.0 + 1.2) * 0.34
	var at := ball.get_global_transform_interpolated().origin if not ball.held else Vector3(0, 2.0, 0)
	for goal in goals:
		goal.watch(at, delta)


## The springs work on the ball too. Asked by the mode every tick, after the ball has moved.
func spring_ball() -> void:
	if _rest.has(ball) or ball.held or ball.netted or ball.global_position.y > PawBall.RADIUS + 0.1:
		return
	for index in _pads.size():
		var gap := ball.global_position - _pads[index].global_position
		if Vector2(gap.x, gap.z).length() < PAD - 0.2:
			_rest[ball] = 0.5
			ball.linear_velocity = ball.linear_velocity * Vector3(0.9, 0, 0.9) + Vector3.UP * 11.0
			ball.look.squash(Vector3.DOWN, 0.36)
			_sprung[index] = 0.0
			Bus.mode_moment.emit(&"spring", _pads[index].global_position, 0.8)
