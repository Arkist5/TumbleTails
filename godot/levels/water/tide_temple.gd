class_name TideTemple
extends Arena
## Tidewhirl Temple. Runs the round clock and tells the tide, the stones, the frogs and the look what time it is.

const WARN_TEXT: Array[String] = ["The tide is coming in! Get up high!", "Big tide! The terraces will flood!", "The last tide! Up to the temple!"]

var map: TideMap
var sea: TideSea
var look: TideLook
var stones := {}
var props: Array[RuinsProp] = []
var railings: RuinsRailings
var rafts: Array[TideRaft] = []
var frogs: Array[TideFrog] = []
var running := false
var _view := AABB()
var _warned := {}
var _told := -1
var _risen := -1
var _bubble := 0.0
var _falls := {}
var _box := AABB()
## When the standing box next changes.
var _box_until := -1.0


func _ready() -> void:
	title = "Tidewhirl Temple"
	music = &"music_water"
	ambience = &"amb_tide"
	map = TideMap.new()
	look = TideLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	sea = TideSea.new()
	sea.name = "Sea"
	sea.map = map
	sea.look = look
	sea.drips = TideDrips.new(sea)
	sea.add_child(sea.drips)
	add_child(sea)
	look.setup(map, sea)
	TideBuilder.build(self)
	railings = RuinsRailings.build(self, &"water", "res://levels/water/railings.json", stones)
	map.rafts.assign(rafts)
	for id: StringName in stones:
		_falls[id] = map._fall_of(id)
	sea.props = props
	sea.rafts = rafts
	reset()
	look.warm_up()


func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p: Array in map.data.spawns:
		var at := Vector3(p[0], p[1], p[2])
		out.append(Transform3D(Basis(Vector3.UP, atan2(-at.x, 0.5 - at.z)), at))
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
	kill_height = -5.0
	map.reset()
	_box_until = -1.0
	_warned.clear()
	_told = -1
	_risen = -1
	for stone: RuinsStone in stones.values():
		stone.stand()
	for frog in frogs:
		frog.reset()
	for prop in props:
		prop.reset()
	for raft in rafts:
		raft.reset()
	sea.reset()
	railings.reset()
	look.reset()
	_view = _standing_box()


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	if not map.is_floor(at, ahead) or sea.threatens(at, ahead):
		return false
	for frog in frogs:
		if frog.threatens(at):
			return false
	return true


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return map.path_step(from, to)


func _physics_process(delta: float) -> void:
	if running:
		map.clock += delta
		_run_stones()
		_run_tide(delta)
	sea.advance(delta, running)
	railings.advance(delta, map.clock if running else 0.0)
	var box := _standing_box()
	var ease_by := 1.0 - exp(-1.5 * delta)
	_view = AABB(_view.position.lerp(box.position, ease_by), _view.size.lerp(box.size, ease_by))
	for prop in props:
		if not prop.is_gone() and prop.global_position.y < kill_height - 1.0:
			prop.lose()


func _run_tide(delta: float) -> void:
	var index := map.tide_index()
	var phase := map.phase()
	if phase == TideMap.Phase.WARNING:
		if _told != index:
			_told = index
			Bus.arena_warning.emit(&"tide", WARN_TEXT[index])
			Bus.arena_moment.emit(&"gong_chime", Vector3(0, 3, -8), 1.0)
		_bubble -= delta
		if _bubble <= 0.0:
			_bubble = 0.5
			Bus.arena_moment.emit(&"bubbles", Vector3(randf_range(-4, 4), 0, randf_range(-3, 5)), 0.05)
	elif phase == TideMap.Phase.RISING and _risen != index:
		_risen = index
		Bus.arena_moment.emit(&"tide_rise", Vector3(0, 0, 0), 0.5)


func _run_stones() -> void:
	var warning: float = map.data.warning
	for id: StringName in stones:
		var stone: RuinsStone = stones[id]
		var fall: float = _falls[id]
		if fall <= 0.0 or stone.state >= RuinsStone.State.FALLING:
			continue
		if map.clock >= fall:
			stone.fall()
			look.crumble(stone.global_position)
			Bus.arena_moment.emit(&"crumble", stone.global_position, 1.0)
		elif map.clock >= fall - warning:
			stone.shake((map.clock - fall + warning) / warning)
			if not _warned.has(id):
				_warned[id] = true
				Bus.arena_warning.emit(&"stones", "A terrace is breaking off!")
				Bus.arena_moment.emit(&"stone_rumble", stone.global_position, 0.6)


func _standing_box() -> AABB:
	if map.clock < _box_until:
		return _box
	_box_until = INF
	for id: StringName in _falls:
		if _falls[id] - 0.5 > map.clock:
			_box_until = minf(_box_until, _falls[id] - 0.5)
	var box := AABB()
	var first := true
	for s in map.surfaces:
		if s.is_block or not map.stands(s, 0.5):
			continue
		for p in s.poly:
			var at := Vector3(p.x, s.height(p), p.y)
			box = AABB(at, Vector3.ZERO) if first else box.expand(at)
			first = false
	box.size.y = maxf(box.size.y, 1.0) + 1.6
	_box = box
	return box


func chances() -> Array[Chance]:
	var out := Chance.loose(props, self)
	for i in frogs.size():
		if frogs[i].age < 0.0 and frogs[i].stone.state < RuinsStone.State.SHAKING:
			out.append_array(frogs[i].chances(StringName("frog%d" % i)))
	var phase := map.phase()
	if phase == TideMap.Phase.WARNING or phase == TideMap.Phase.RISING:
		out.append_array(map.heights())
	if phase == TideMap.Phase.RISING or phase == TideMap.Phase.HIGH:
		for i in rafts.size():
			var chance := Chance.make(StringName("raft%d" % i), &"go", rafts[i].global_position + Vector3.UP * 0.15)
			chance.worth = 0.7
			chance.suits = func(from: Vector3) -> float: return 1.0 if from.y < map.level() + 0.3 and not map.on_raft(from) else 0.0
			out.append(chance)
	if sea.whirl > 0.3:
		out.append(Chance.trap(&"whirl", sea.whirl_at(), 0.7))
	return out
