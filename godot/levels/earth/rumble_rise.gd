class_name RumbleRise
extends Arena
## Rumblestone Rise. Runs the round clock: when the mountain rumbles into a new shape, when the
## rim breaks off, and what every column is doing this tick.

const SLIDE := 2.4
const WARNING := 3.0

var map: RumbleMap
var columns: Array[RumbleColumn] = []
var waves: RumbleWaves
var props: Array[RuinsProp] = []
var railings: RuinsRailings
var look: RumbleLook
var running := false
## Only one sound for a whole ring going up at once.
var said_this_tick := false
var _rounds := 0
var _pattern := 0
## Which patterns come up this round, in order.
var _order: Array[int] = []
var _next_rumble := 0
var _warned_rumble := false
var _warned_falls := {}
var _view := AABB()
var _box := AABB()
var _box_stale := true


func _ready() -> void:
	title = "Rumblestone Rise"
	music = &"music_earth"
	ambience = &"amb_meadow"
	kill_height = -5.0
	map = RumbleMap.new()
	look = RumbleLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	RumbleBuilder.build(self)
	var stones := {}
	for column in columns:
		stones[column.id] = column
	railings = RuinsRailings.build(self, &"earth", "res://levels/earth/railings.json", stones)
	waves = RumbleWaves.new(self)
	Bus.landed.connect(waves.on_landed)
	reset()
	look.warm_up()


func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p: Array in map.data.spawns:
		var at := Vector3(p[0], p[1], p[2])
		out.append(Transform3D(Basis(Vector3.UP, atan2(-at.x, -0.6 - at.z)), at))
	return out


func fighters() -> Array[Fighter]:
	var out: Array[Fighter] = []
	var known: Variant = get_parent().get(&"fighters")
	for node: Node in (known if known is Array else get_parent().get_children()):
		if node is Fighter:
			out.append(node)
	return out


func focus() -> AABB:
	return _view


func begin_round() -> void:
	_rounds += 1
	reset()
	running = true


func end_round() -> void:
	running = false


func reset() -> void:
	running = false
	map.reset()
	_pattern = 0
	_order.clear()
	# Every round starts in the bowl; what comes after it changes from round to round.
	for i in 6:
		_order.append(1 + (i + _rounds) % 3)
	_next_rumble = 0
	_warned_rumble = false
	_warned_falls.clear()
	for column in columns:
		column.stand(map.rest[column.index])
	waves.reset()
	for prop in props:
		prop.reset()
	railings.reset()
	look.reset()
	_box_stale = true
	_view = _standing_box()


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	return map.is_floor(at, ahead) and not map.threatens(at, ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return map.path_step(from, to)


func _physics_process(delta: float) -> void:
	said_this_tick = false
	if running:
		map.clock += delta
		_run_rumbles()
		_run_falls()
		waves.advance(delta)
	for column in columns:
		if column.advance(delta):
			waves.throw_from(column)
		map.surfaces[column.index].a = column.height
	railings.advance(delta, map.clock)
	var box := _standing_box()
	var ease_by := 1.0 - exp(-1.5 * delta)
	_view = AABB(_view.position.lerp(box.position, ease_by), _view.size.lerp(box.size, ease_by))
	for prop in props:
		if not prop.is_gone() and prop.global_position.y < kill_height - 1.0:
			prop.lose()


# ---- The Big Rumble ---------------------------------------------------------------------

func _run_rumbles() -> void:
	var times: Array = map.data.rumbles
	if _next_rumble >= times.size():
		return
	var due: float = times[_next_rumble]
	if map.clock >= due - WARNING and not _warned_rumble:
		_warned_rumble = true
		look.stir(WARNING + SLIDE + 1.0, map, _order[_next_rumble])
		Bus.arena_warning.emit(&"rumble", "Big Rumble! The mountain is moving!")
		Bus.arena_moment.emit(&"rumble_wakes", columns[map.by_cell[Vector2i.ZERO]].position, 0.7)
	if map.clock >= due:
		_warned_rumble = false
		rumble(_order[_next_rumble])
		_next_rumble += 1


## Send every column to its place in another pattern, rolling across from one side.
func rumble(pattern: int) -> void:
	_pattern = pattern
	for column in columns:
		var goal: float = map.data.chunks[column.index].heights[pattern]
		map.rest[column.index] = goal
		column.slide_to(goal, (column.position.x + 9.6) / 19.2 * 0.7, SLIDE)
	map.forget_ways()
	_box_stale = true
	for prop in props:
		prop.sleeping = false
	Bus.arena_moment.emit(&"rumble_moves", Vector3(0, 1, 0), 1.0)


# ---- The rim goes -----------------------------------------------------------------------

func _run_falls() -> void:
	var warning: float = map.data.warning
	for column in columns:
		var fall := map.surfaces[column.index].fall
		if is_inf(fall) or column.state >= RumbleColumn.State.FALLING or map.clock < fall - warning:
			continue
		if map.clock >= fall:
			column.fall()
			map.lit.erase(column.index)
			_box_stale = true
			look.crumble(column)
			Bus.arena_moment.emit(&"column_crumble", column.position, 0.9)
		else:
			column.shake((map.clock - fall + warning) / warning)
			look.trickle(column)
			_warn(column, fall)


## Columns that go together share one warning.
func _warn(column: RumbleColumn, fall: float) -> void:
	if _warned_falls.has(fall):
		return
	_warned_falls[fall] = true
	Bus.arena_moment.emit(&"column_crack", column.position, 0.6)
	if _warned_falls.size() == 1:
		Bus.arena_warning.emit(&"stones", "The rim is cracking!")
	elif fall > 78.0 and fall < 84.0:
		Bus.arena_warning.emit(&"last", "Last columns! Grab the middle!")


func _standing_box() -> AABB:
	if not _box_stale:
		return _box
	_box_stale = false
	var low := Vector3.INF
	var high := -Vector3.INF
	for column in columns:
		if column.state >= RumbleColumn.State.FALLING:
			continue
		var at := Vector3(map.centres[column.index].x, map.rest[column.index], map.centres[column.index].y)
		low = low.min(at - Vector3(1.5, 0, 1.6))
		high = high.max(at + Vector3(1.5, 0, 1.6))
	if low.x > high.x:
		return _box
	_box = AABB(low, high - low)
	_box.size.y = maxf(_box.size.y, 1.0) + 1.6
	return _box


func chances() -> Array[Chance]:
	var out := Chance.loose(props, self)
	out.append_array(waves.chances())
	return out
