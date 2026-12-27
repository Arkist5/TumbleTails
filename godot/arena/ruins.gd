class_name Ruins
extends Arena
## Mossbell Ruins. Runs the round clock and tells the stones, the bell, the mist and the look what time it is.

const WARN_TEXT := {
	stones = "The outer stones are shaking!",
	bridge = "The column bridge is cracking!",
	last = "Last stones! Get to the bell!",
}

var map: RuinsMap
var bell: RuinsBell
var stones := {}
var props: Array[RuinsProp] = []
var railings: RuinsRailings
var look: RuinsLook
var running := false
var _warned := {}
var _view := AABB()
## The standing stones' box, and the moment it next changes.
var _box := AABB()
var _box_until := -1.0
var _falls := {}


func _ready() -> void:
	title = "Mossbell Ruins"
	music = &"music_ruins"
	ambience = &"amb_forest"
	map = RuinsMap.new()
	look = RuinsLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	look.setup(map)
	RuinsBuilder.build(self)
	railings = RuinsRailings.build(self, &"ruins", "res://arena/ruins_railings.json", stones)
	for id: StringName in stones:
		_falls[id] = fall_time(id)
	reset()
	look.warm_up()


func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p: Array in map.data.spawns:
		var at := Vector3(p[0], p[1], p[2])
		out.append(Transform3D(Basis(Vector3.UP, atan2(-at.x, -0.5 - at.z)), at))
	return out


func focus() -> AABB:
	return _view


func begin_round() -> void:
	reset()
	running = true


func end_round() -> void:
	running = false


func reset() -> void:
	running = false
	map.reset()
	_box_until = -1.0
	_warned.clear()
	for stone: RuinsStone in stones.values():
		stone.stand()
	bell.reset()
	for prop in props:
		prop.reset()
	railings.reset()
	look.reset()
	_view = _standing_box()
	_follow_mist()


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	return map.is_floor(at, ahead) and not bell.threatens(at, ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return map.path_step(from, to)


func mist_height() -> float:
	var list: Array = map.data.mist
	for i in range(1, list.size()):
		if map.clock < list[i][0]:
			var share := inverse_lerp(list[i - 1][0], list[i][0], map.clock)
			return lerpf(list[i - 1][1], list[i][1], smoothstep(0.0, 1.0, share))
	return list[-1][1]


func _physics_process(delta: float) -> void:
	if running:
		map.clock += delta
		_run_stones()
	_follow_mist()
	railings.advance(delta, map.clock if running else 0.0)
	var box := _standing_box()
	var ease_by := 1.0 - exp(-1.5 * delta)
	_view = AABB(_view.position.lerp(box.position, ease_by), _view.size.lerp(box.size, ease_by))
	for prop in props:
		if not prop.is_gone() and prop.global_position.y < kill_height - 1.0:
			prop.lose()


func _run_stones() -> void:
	var warning: float = map.data.warning
	for id: StringName in stones:
		var stone: RuinsStone = stones[id]
		var fall: float = _falls[id]
		if fall <= 0.0 or stone.state >= RuinsStone.State.FALLING:
			continue
		if map.clock >= fall:
			stone.fall()
			look.crumble(stone.global_position, id)
			Bus.arena_moment.emit(&"crumble", stone.global_position, 1.0)
		elif map.clock >= fall - warning:
			var amount := (map.clock - fall + warning) / warning
			stone.shake(amount)
			look.shake(id, amount)
			_warn(id, fall)


func fall_time(id: StringName) -> float:
	var key := &"bridge" if String(id).begins_with("drum") else id
	for s in map.surfaces:
		if s.chunk == key:
			return 0.0 if is_inf(s.fall) else s.fall
	return 0.0


## Stones that go together share one warning.
func _warn(id: StringName, fall: float) -> void:
	var key := roundi(fall / 7.0)
	if _warned.has(key):
		return
	_warned[key] = true
	var kind: StringName = &"stones"
	if String(id).begins_with("drum"):
		kind = &"bridge"
	elif fall > 65.0:
		kind = &"last"
	Bus.arena_warning.emit(kind, WARN_TEXT[kind])
	Bus.arena_moment.emit(&"stone_rumble", stones[id].global_position, 0.6)


func _follow_mist() -> void:
	var height := mist_height()
	kill_height = height - 1.7
	look.set_mist(height)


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
	box.size.y = maxf(box.size.y, 1.0) + 1.6
	_box = box
	return box


func chances() -> Array[Chance]:
	var out := Chance.loose(props, self)
	out.append_array(bell.chances(map))
	return out
