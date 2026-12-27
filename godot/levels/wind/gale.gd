class_name Galesail
extends Arena
## Galesail Peaks. Runs the round clock and tells the islands, the wind, the cannon and the look
## what time it is.

const WARN_TEXT := {
	kite = "Kite Island is coming loose!",
	front = "The front lawn is breaking off!",
	west = "An island is drifting away!",
	last = "Last island! Hold on tight!",
}

var map: GaleMap
var wind: GaleWind
var cannon: GaleCannon
var vents: Array[GaleVent] = []
var stones := {}
var props: Array[RuinsProp] = []
var railings: RuinsRailings
var look: GaleLook
var running := false
var _falls := {}
var _view := AABB()
var _box := AABB()
var _box_until := -1.0
var _rounds := 0


func _ready() -> void:
	title = "Galesail Peaks"
	music = &"music_wind"
	ambience = &"amb_wind"
	kill_height = -9.0
	map = GaleMap.new()
	look = GaleLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	look.setup(self)
	wind = GaleWind.new()
	wind.name = "Wind"
	add_child(wind)
	wind.setup(self, map)
	GaleBuilder.build(self)
	railings = RuinsRailings.build(self, &"wind", "res://levels/wind/railings.json", stones)
	for s in map.surfaces:
		if stones.has(s.id):
			_falls[s.id] = 0.0 if is_inf(s.fall) else s.fall
	reset()
	look.warm_up()


func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p: Array in map.data.spawns:
		var at := Vector3(p[0], p[1], p[2])
		out.append(Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z)), at))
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
	_rounds += 1
	wind.reset(_rounds * 7 + 3)
	cannon.reset()
	for vent in vents:
		vent.reset()
	for stone: RuinsStone in stones.values():
		stone.stand()
	for prop in props:
		prop.reset()
	railings.reset()
	look.reset()
	_view = _standing_box()


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	return map.is_floor(at, ahead) and not wind.threatens(at, ahead) and not cannon.threatens(at)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return map.path_step(from, to)


func _physics_process(delta: float) -> void:
	if running:
		map.clock += delta
		wind.advance(delta, props)
		_run_stones()
	elif wind.strength > 0.0:
		wind.strength = move_toward(wind.strength, 0.0, delta * 2.0)
	cannon.advance(delta, props)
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
			Bus.arena_moment.emit(&"isle_crumble", stone.global_position, 0.9)
			for vent in vents:
				if vent.chunk == id:
					vent.running = false
		elif map.clock >= fall - warning:
			if stone.state == RuinsStone.State.STANDING and not String(id).begins_with("span"):
				_warn(id, fall)
			stone.shake((map.clock - fall + warning) / warning)
			look.shake(id, (map.clock - fall + warning) / warning)


func _warn(id: StringName, fall: float) -> void:
	var kind := id if WARN_TEXT.has(id) else &"last" if fall > 73.0 else &"west"
	Bus.arena_warning.emit(&"isle", WARN_TEXT[kind])
	Bus.arena_moment.emit(&"isle_crack", stones[id].global_position, 0.6)


func _standing_box() -> AABB:
	if map.clock < _box_until:
		return _box
	_box_until = INF
	var box := AABB()
	var empty := true
	for s in map.surfaces:
		if s.fall - 0.5 > map.clock and not is_inf(s.fall):
			_box_until = minf(_box_until, s.fall - 0.5)
		if s.is_block or not map.stands(s, 0.5):
			continue
		for p in s.poly:
			var at := Vector3(p.x, s.height(p), p.y)
			box = AABB(at, Vector3.ZERO) if empty else box.expand(at)
			empty = false
	box.size.y = maxf(box.size.y, 1.0) + 1.6
	_box = box
	return box


func chances() -> Array[Chance]:
	var out := Chance.loose(props, self)
	out.append_array(cannon.chances(map))
	for vent in vents:
		if vent.running:
			# Up in the air, right above whoever is standing about.
			var chance := Chance.make(StringName("vent_" + vent.chunk), &"go", vent.global_position)
			chance.worth = 0.25
			chance.catches = func(at: Vector3, _after: float) -> float: return 0.3 if vent.global_position.distance_to(at) < 3.6 else 0.0
			out.append(chance)
	if wind.phase == GaleWind.Phase.TELL:
		out.append_array(wind.shelters())
	return out
