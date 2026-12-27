class_name Ember
extends Arena
## Emberforge. Keeps the round clock and tells the lava, floors, grates, hammer and look what time it is.

const WARN_TEXT := {
	lava = "The lava is rising!",
	chains = "The chains are snapping!",
	last = "Last floors! Stay on the anvil deck!",
}
## Hips this far above the lava are still out of it.
const LAVA_DEEP := 0.13
## Feet this close to it jump.
const LAVA_HOT := 0.04

var map: EmberMap
var look: EmberLook
var heat: EmberHeat
var grates: EmberGrates
var hammer: EmberHammer
var levers: Array[EmberLever] = []
var stones := {}
var props: Array[EmberProp] = []
var railings: RuinsRailings
var crusts: Array[EmberCrust] = []
var running := false
var lava := -1.5
var _warned := {}
var _view := AABB()
var _box := AABB()
var _box_until := -1.0


func _ready() -> void:
	title = "Emberforge"
	music = &"music_fire"
	# The forge has its own hum once the lead's sounds are in.
	ambience = &"amb_forge"
	map = EmberMap.new()
	look = EmberLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	look.setup(self)
	heat = EmberHeat.new()
	heat.name = "Heat"
	add_child(heat)
	heat.look = look
	EmberBuilder.build(self)
	railings = RuinsRailings.build(self, &"fire", "res://levels/fire/railings.json", stones)
	Bus.fell_out.connect(_on_fell_out)
	reset()
	look.warm_up()


func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p: Array in map.data.spawns:
		var at := Vector3(p[0], p[1], p[2])
		out.append(Transform3D(Basis(Vector3.UP, atan2(-at.x, 1.0 - at.z)), at))
	return out


func focus() -> AABB:
	return _view


func begin_round() -> void:
	reset()
	running = true


func end_round() -> void:
	running = false
	grates.calm()


func reset() -> void:
	running = false
	map.reset()
	_box_until = -1.0
	_warned.clear()
	for stone: RuinsStone in stones.values():
		stone.stand()
	for prop in props:
		prop.reset()
	for crust in crusts:
		crust.reset()
	for lever in levers:
		lever.reset()
	heat.reset()
	grates.reset()
	hammer.reset()
	railings.reset()
	look.reset()
	_follow_lava()
	_view = _standing_box()


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	return map.is_floor(at, ahead) and not grates.threatens(at, ahead) and not hammer.threatens(at, ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return map.path_step(from, to)


func _physics_process(delta: float) -> void:
	if running:
		map.clock += delta
		_run_floors()
		grates.advance(delta)
		hammer.advance(delta)
	_follow_lava()
	_scald()
	railings.advance(delta, map.clock if running else 0.0)
	var box := _standing_box()
	var ease_by := 1.0 - exp(-1.5 * delta)
	_view = AABB(_view.position.lerp(box.position, ease_by), _view.size.lerp(box.size, ease_by))
	for prop in props:
		if not prop.is_gone() and prop.global_position.y < lava - 0.25:
			look.plop(prop.global_position, 0.45)
			Bus.arena_moment.emit(&"lava_drop", prop.global_position, 0.15)
			prop.lose()


func _run_floors() -> void:
	var warning: float = map.data.warning
	for id: StringName in stones:
		var stone: RuinsStone = stones[id]
		var fall: float = map.falls[id]
		if fall <= 0.0 or map.clock < fall - warning:
			continue
		if map.drowns[id]:
			_warn(&"lava", fall)
			stone.shake(minf(0.35, (map.clock - fall + warning) / warning * 0.35))
			# Once well under it goes to the bottom, crates and all, so nothing is left to perch on.
			if lava > float(map.tops[id]) + 0.3 and stone.state < RuinsStone.State.FALLING:
				stone.fall()
		elif map.clock >= fall:
			if stone.state < RuinsStone.State.FALLING:
				stone.fall()
				look.crumble(stone.global_position)
				Bus.arena_moment.emit(&"crumble_chain", stone.global_position, 1.0)
		else:
			stone.shake((map.clock - fall + warning) / warning)
			_warn(&"last" if fall > 70.0 else &"chains", fall)


func _warn(kind: StringName, fall: float) -> void:
	var key := roundi(fall)
	if _warned.has(key) or kind == &"lava" and _warned.has(kind):
		return
	_warned[key] = true
	_warned[kind] = true
	Bus.arena_warning.emit(kind, WARN_TEXT[kind])
	Bus.arena_moment.emit(&"stone_rumble", Vector3(0, lava, 0), 0.5)


func _follow_lava() -> void:
	lava = map.lava_at(map.clock)
	kill_height = lava + LAVA_DEEP
	look.set_lava(lava)
	for fighter in Fighter.all:
		fighter.kill_height = kill_height


## Lava lapping over a floor or a sinking crust is a last chance: a yelp, a hop and a hot tail.
func _scald() -> void:
	if not running:
		return
	for fighter in Fighter.all:
		if fighter.is_grounded() and fighter.driver.global_position.y < lava + LAVA_HOT:
			heat.catch_fire(fighter, null, EmberHeat.POP)


func _on_fell_out(fighter: Fighter, _by: Fighter) -> void:
	if not running and map.clock <= 0.0:
		return
	heat.cool(fighter)
	var at := fighter.center()
	if at.y > lava + 1.6:
		return
	at.y = lava
	look.plop(at, 1.0)
	Bus.arena_moment.emit(&"lava_plop", at, 0.7)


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
	for lever in levers:
		if lever.is_ready():
			out.append(lever.chance())
	out.append_array(hammer.chances())
	out.append_array(grates.traps())
	return out
