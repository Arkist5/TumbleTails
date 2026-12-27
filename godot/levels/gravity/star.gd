class_name Star
extends Arena
## Starfall Observatory. Runs the round clock and tells the floors, gravity, the star and the look.

const WARN_TEXT := {ring = "The outer ring is coming loose!", inner = "The inlaid floor is letting go!"}

var map: StarMap
var gravity: StarGravity
var dial: StarDial
var pull: StarPull
var orrery: StarOrrery
var look: StarLook
var stones: Dictionary[StringName, StarPiece] = {}
var props: Array[RuinsProp] = []
var railings: RuinsRailings
var running := false
var _falls := {}
var _warned := {}
var _view := AABB()
var _box := AABB()
var _box_until := -1.0


func _ready() -> void:
	title = "Starfall Observatory"
	music = &"music_gravity"
	ambience = &"amb_space"
	kill_height = -5.0
	map = StarMap.new()
	gravity = StarGravity.new()
	gravity.name = "Gravity"
	gravity.map = map
	add_child(gravity)
	pull = StarPull.new()
	pull.name = "PullStar"
	pull.map = map
	add_child(pull)
	look = StarLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	look.setup(self)
	StarBuilder.build(self)
	railings = RuinsRailings.build(self, &"gravity", "res://levels/gravity/railings.json", stones)
	gravity.props = props
	pull.props = props
	for chunk: Dictionary in map.data.chunks:
		_falls[StringName(chunk.id)] = float(chunk.fall)
	reset()
	look.warm_up()


func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p: Array in map.data.spawns:
		var at := Vector3(p[0], p[2], p[1])
		out.append(Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z)), at))
	return out


func focus() -> AABB:
	return _view


func begin_round() -> void:
	reset()
	running = true
	gravity.running = true
	pull.running = true


func end_round() -> void:
	running = false
	gravity.running = false
	pull.running = false


func reset() -> void:
	end_round()
	map.reset()
	_box_until = -1.0
	_warned.clear()
	for stone: StarPiece in stones.values():
		stone.stand()
	for prop in props:
		prop.reset()
	gravity.reset()
	dial.reset()
	pull.reset()
	orrery.reset()
	railings.reset()
	look.reset()
	_view = _standing_box()


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	if pull.threatens(at, ahead):
		return false
	if not map.is_floor(at, ahead):
		return orrery.carries(at)
	# A shove carries much further on the moon, and out of a bursting star: keep a step from the rim.
	var room := 0.0
	if gravity.pull == StarGravity.Pull.MOON or (gravity.warned and gravity.next() == StarGravity.Pull.MOON):
		room = 1.1
	if pull.phase != StarPull.Phase.WAITING:
		room = maxf(room, 0.9)
	if room <= 0.0:
		return true
	var out := Vector3(at.x, 0, at.z).normalized() * room
	return map.is_floor(at + out + Vector3.UP * 1.4, ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return map.path_step(from, to)


func _physics_process(delta: float) -> void:
	if running:
		map.clock += delta
		_run_floors()
	railings.advance(delta, map.clock if running else 0.0)
	var box := _standing_box()
	var ease_by := 1.0 - exp(-1.5 * delta)
	_view = AABB(_view.position.lerp(box.position, ease_by), _view.size.lerp(box.size, ease_by))
	for prop in props:
		if not prop.is_gone() and prop.global_position.y < kill_height - 1.0:
			prop.lose()


func _run_floors() -> void:
	var warning: float = map.data.warning
	for id: StringName in stones:
		var stone := stones[id]
		var fall: float = _falls[id]
		if fall <= 0.0 or stone.state >= RuinsStone.State.FALLING:
			continue
		if map.clock >= fall:
			stone.fall()
			look.let_go(stone.global_position)
			Bus.arena_moment.emit(&"floor_crack", stone.global_position, 0.9)
		elif map.clock >= fall - warning:
			stone.shake((map.clock - fall + warning) / warning)
			_warn(id)


func _warn(id: StringName) -> void:
	if _warned.has(id):
		return
	_warned[id] = true
	var kind := &"inner" if String(id).begins_with("mid") else &"ring"
	Bus.arena_moment.emit(&"floor_rumble", stones[id].global_position, 0.5)
	if not _warned.has(kind):
		_warned[kind] = true
		Bus.arena_warning.emit(kind, WARN_TEXT[kind])


func _standing_box() -> AABB:
	if map.clock < _box_until:
		return _box
	_box_until = INF
	var box := AABB()
	for s in map.surfaces:
		if s.fall - 0.5 > map.clock and not is_inf(s.fall):
			_box_until = minf(_box_until, s.fall - 0.5)
		if s.is_block or not map.stands(s, 0.5):
			continue
		for p in s.poly:
			var at := Vector3(p.x, s.height(p), p.y)
			box = AABB(at, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(at)
	# The camera may cut the very rim: closer animals matter more than a whole circle.
	box = AABB(Vector3(box.position.x * 0.9, box.position.y, box.position.z * 0.88), Vector3(box.size.x * 0.9, maxf(box.size.y, 1.0) + 1.0, box.size.z * 0.88))
	_box = box
	return box


func chances() -> Array[Chance]:
	var out := Chance.loose(props, self)
	out.append_array(dial.chances(map))
	if gravity.pull == StarGravity.Pull.HEAVY and gravity.left > 0.8:
		# Every landing shakes the floor: come down beside somebody.
		var chance := Chance.make(&"stomp", &"stomp", Vector3.INF)
		chance.worth = 0.15
		out.append(chance)
	if pull.phase != StarPull.Phase.WAITING:
		out.append(Chance.trap(&"star", pull.spot, 1.0))
	return out
