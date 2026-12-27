class_name TideSea
extends Node
## What the water does to whoever is in it: floats them, slows them, carries them to the brink,
## and at the turn of the tide opens a whirlpool that ends in a spout.

const DRAUGHT := 0.85
const DRAG := 3.0
const HOP := 7.2
const HOP_REST := 0.85
const WHIRL_REACH := 4.4
const WHIRL_TELL := 1.5
const WHIRL_SPIN := 2.6
const SPOUT_REACH := 2.3
const SPOUT := 14.0
const DRY_TIME := 20.0
## A shake throws off the worst of it and leaves the fur damp.
const SHAKE_TIME := 2.6
const DAMP := 0.62
## From here to the brink the paddling turns into a panic.
const DREAD := 6.5

var map: TideMap
var look: Node
var props: Array[RuinsProp] = []
var rafts: Array[TideRaft] = []
## 0 closed, up to 1 spinning at full strength.
var whirl := 0.0
var _rest := {}
var _wet := {}
var drips: TideDrips
var _shown := {}
var _under := {}
var _sunk_by := {}
## Paw strokes seen so far, so each new one makes a ripple.
var _strokes := {}
var _sorted := {}
var _last_tide := -1
var _spouted := -1


func reset() -> void:
	whirl = 0.0
	_last_tide = -1
	_spouted = -1
	_rest.clear()
	_under.clear()
	_sunk_by.clear()
	for fighter: Fighter in _shown.keys():
		if is_instance_valid(fighter) and fighter.skin:
			fighter.skin.set_wet(0.0)
	_wet.clear()
	_shown.clear()
	_strokes.clear()
	_dry_off()
	if drips:
		drips.reset()


func _exit_tree() -> void:
	_dry_off()


func _dry_off() -> void:
	for fighter in Fighter.all:
		_tell(fighter, 0.0, Vector3.ZERO)
		if fighter.skin:
			_sort(fighter, false)
	_sorted.clear()


## Seconds until the spout of this tide, negative after it.
func spout_in() -> float:
	return float(map.data.tides[map.tide_index()].turn) + 0.7 - map.clock


func whirl_at() -> Vector3:
	return Vector3(map.data.whirl[0], map.level(), map.data.whirl[1])


## Bots keep off the whirlpool from its first swirl on.
func threatens(at: Vector3, ahead: float) -> bool:
	var left := spout_in()
	if left < -0.4 or left > WHIRL_SPIN + WHIRL_TELL + ahead:
		return false
	return Vector2(at.x - map.data.whirl[0], at.z - map.data.whirl[1]).length() < WHIRL_REACH and at.y < map.level() + 0.4


func advance(delta: float, running: bool) -> void:
	var level := map.level()
	if running:
		_run_whirl()
	for fighter in Fighter.all:
		if fighter.state != Fighter.State.OUT and fighter.is_node_ready():
			_float_fighter(fighter, level, delta)
	for prop in props:
		if not prop.is_gone() and not prop.freeze:
			_float_prop(prop, level, delta)
	for thing: RigidBody3D in get_tree().get_nodes_in_group(&"floats"):
		if not thing.freeze and thing.global_position.z < map.brink + 0.2:
			bob(thing, level, _flow(thing.global_position), delta)
	for raft in rafts:
		if level > -0.3:
			raft.ride(level, map.current(raft.global_position), delta)


func _run_whirl() -> void:
	var left := spout_in()
	var index := map.tide_index()
	if left <= WHIRL_SPIN + WHIRL_TELL and left > 0.0:
		if _last_tide != index:
			_last_tide = index
			Bus.arena_warning.emit(&"whirlpool", "Whirlpool! Swim clear, or ride it!")
			Bus.arena_moment.emit(&"whirlpool_open", whirl_at(), 0.5)
		whirl = smoothstep(WHIRL_SPIN + WHIRL_TELL, WHIRL_SPIN - 0.4, left)
	elif left <= 0.0 and _last_tide == index and _spouted != index:
		_spouted = index
		_spout()
	else:
		whirl = maxf(0.0, whirl - 0.03)


func _spout() -> void:
	var at := whirl_at()
	whirl = 0.4
	Bus.arena_moment.emit(&"water_spout_splash", at, 1.0)
	look.spout(at)
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT:
			continue
		var away := fighter.center() - at
		if absf(away.y) > 2.0 or Vector2(away.x, away.z).length() > SPOUT_REACH:
			continue
		var way := Vector3(away.x, 0, away.z).limit_length(1.0) * 1.3
		if fighter.held_by():
			fighter.held_by().grip.let_go()
		fighter.push((Vector3.UP * SPOUT + way) * Engine.physics_ticks_per_second)
	for prop: RigidBody3D in props + rafts:
		var away := prop.global_position - at
		if Vector2(away.x, away.z).length() < SPOUT_REACH and absf(away.y) < 1.6:
			prop.linear_velocity += Vector3.UP * (SPOUT * 0.85 if prop is RuinsProp else 4.0)


## Pull of the whirlpool on something at a spot, as a change of the water's speed.
func _swirl(at: Vector3) -> Vector3:
	if whirl <= 0.0:
		return Vector3.ZERO
	var middle := whirl_at()
	var out := Vector3(at.x - middle.x, 0, at.z - middle.z)
	var far := out.length()
	if far > WHIRL_REACH or far < 0.05:
		return Vector3.ZERO
	var grip := whirl * smoothstep(WHIRL_REACH, WHIRL_REACH * 0.45, far)
	var way := out / far
	return (Vector3(-way.z, 0, way.x) * 5.6 * minf(1.0, far / 0.9) - way * 2.6 * minf(1.0, far / 0.7)) * grip


func _flow(at: Vector3) -> Vector3:
	var swirl := _swirl(at)
	return map.current(at) * (1.0 - 0.9 * minf(1.0, swirl.length() / 3.0)) + swirl


func _float_fighter(fighter: Fighter, level: float, delta: float) -> void:
	var limp := fighter.is_limp()
	var feet := fighter.driver.global_position if not limp else fighter.center() + Vector3.DOWN * 0.45
	var deep := level - feet.y
	if feet.z > map.brink + 0.25 or feet.y < map.low - 2.6:
		deep = -1.0
	var was: bool = _under.get(fighter, false)
	var now := deep > (0.12 if was else 0.3)
	if now and not was:
		_enter(fighter, feet, level)
	_under[fighter] = now
	if now != was or not _sorted.has(fighter):
		_sorted[fighter] = true
		_sort(fighter, now)
	if not now:
		_tell(fighter, 0.0, Vector3.ZERO)
	_soak(fighter, now, delta)
	if fighter.is_grounded() and not now:
		_sunk_by.erase(fighter)
	if not now:
		return
	# Whoever put them in the water gets the credit when the falls take them.
	var by: Fighter = _sunk_by.get(fighter)
	if by and is_instance_valid(by) and fighter.last_hit_by == by and fighter._hit_age > 1.0:
		fighter.note_hit(by)
	elif fighter.last_hit_by and is_instance_valid(fighter.last_hit_by) and fighter._hit_age < 4.0:
		_sunk_by[fighter] = fighter.last_hit_by
	var flow := _flow(feet)
	_tell(fighter, deep, flow)
	if limp:
		_float_limp(fighter, level, flow, delta)
		return
	if not fighter.in_control() or fighter.state == Fighter.State.HANGING:
		return
	var speed := fighter.driver.flow
	var share := clampf(deep / DRAUGHT, 0.0, 1.0)
	var push := (flow - speed) * DRAG * share
	push.y = 0.0
	if deep > DRAUGHT - 0.12:
		var bob := sin(Time.get_ticks_msec() * 0.0042 + fighter.seat * 1.9) * 0.05
		push.y = clampf(Tuning.GRAVITY + (deep - DRAUGHT + bob) * 34.0 - speed.y * 7.0, 0.0, 60.0)
		_rest[fighter] = maxf(0.0, _rest.get(fighter, 0.0) - delta)
		if fighter.intent.jump and _rest[fighter] <= 0.0:
			_rest[fighter] = HOP_REST
			push.y = (HOP - speed.y) / delta
			look.splash(Vector3(feet.x, level, feet.z), 0.5)
	elif not fighter.is_grounded():
		push.y = clampf(-speed.y * 2.0, 0.0, 12.0) * share
	fighter.push(push)
	_ripple(fighter, Vector3(feet.x, level, feet.z))


## What the animal's own movements need to know of the water. `deep` 0 means it is out.
func _tell(fighter: Fighter, deep: float, flow: Vector3) -> void:
	var inputs := fighter.motion.inputs
	inputs.water = maxf(deep, 0.0)
	inputs.current = flow
	inputs.peril = 0.0
	if deep > 0.0:
		var at := fighter.global_position
		var carried := smoothstep(-0.4, 0.9, fighter.velocity().z)
		var falls := smoothstep(DREAD, 2.0, map.brink - at.z) * carried
		var pool := smoothstep(1.2, 3.6, _swirl(at).length())
		inputs.peril = maxf(falls, pool)


## Fur is drawn among the see-through things. Whoever is in the water goes first, so the water covers the half
## of them that is under it.
func _sort(fighter: Fighter, wet: bool) -> void:
	for part: GeometryInstance3D in fighter.skin.find_children("*", "GeometryInstance3D", true, false):
		if wet:
			part.set_meta(&"dry_order", part.get_meta(&"dry_order", part.sorting_offset))
			part.sorting_offset = -60.0
		elif part.has_meta(&"dry_order"):
			part.sorting_offset = part.get_meta(&"dry_order")
			part.remove_meta(&"dry_order")


func _ripple(fighter: Fighter, at: Vector3) -> void:
	if fighter.motion.base != Motion.Base.SWIM:
		return
	var strokes: int = fighter.motion.swim.strokes()
	if strokes == _strokes.get(fighter, strokes):
		_strokes[fighter] = strokes
		return
	_strokes[fighter] = strokes
	var facing := fighter.facing
	var side := 0.3 if strokes % 2 == 0 else -0.3
	var paw := at + Vector3(sin(facing) * 0.45 + cos(facing) * side, 0, cos(facing) * 0.45 - sin(facing) * side)
	var panic := fighter.motion.swim.panic
	look.ripple(paw, 0.36 + 0.25 * panic if panic > 0.4 else 0.1 + 0.12 * fighter.motion.swim.lay)


func _float_limp(fighter: Fighter, level: float, flow: Vector3, delta: float) -> void:
	for part in fighter.body.bodies:
		var deep := level - part.global_position.y + 0.12
		if deep <= 0.0:
			continue
		var speed := part.linear_velocity
		part.sleeping = false
		part.linear_velocity = speed + Vector3((flow.x - speed.x) * 2.6, Tuning.GRAVITY * clampf(deep * 5.0, 0.0, 1.6) - speed.y * 4.0, (flow.z - speed.z) * 2.6) * delta


## Something light with its underside at its origin, riding half a metre deep.
static func bob(thing: RigidBody3D, level: float, flow: Vector3, delta: float) -> void:
	var deep := level - thing.global_position.y - 0.25
	if deep <= 0.0:
		return
	var speed := thing.linear_velocity
	thing.linear_velocity = speed + Vector3((flow.x - speed.x) * 1.3, Tuning.GRAVITY * clampf(deep * 4.0, 0.0, 2.2) - speed.y * 3.0, (flow.z - speed.z) * 1.3) * delta
	thing.angular_velocity.y += 0.5 * delta


func _float_prop(prop: RuinsProp, level: float, delta: float) -> void:
	var at := prop.global_position
	if at.y > level + 0.5 or at.z > map.brink + 0.2 or fighter_holds(prop):
		return
	var deep := level - at.y + (0.1 if prop.kind == "float" else -0.35)
	if deep <= 0.0:
		return
	var speed := prop.linear_velocity
	var flow := _flow(at)
	prop.sleeping = false
	prop.linear_velocity = speed + Vector3((flow.x - speed.x) * 1.8, Tuning.GRAVITY * clampf(deep * 4.0, 0.0, 2.0) - speed.y * 3.0, (flow.z - speed.z) * 1.8) * delta


static func fighter_holds(prop: Node3D) -> bool:
	for fighter in Fighter.all:
		if fighter.state != Fighter.State.OUT and fighter.grip.prop == prop:
			return true
	return false


func _enter(fighter: Fighter, feet: Vector3, level: float) -> void:
	var speed := absf(fighter.velocity().y)
	var at := Vector3(feet.x, level, feet.z)
	if speed > 2.0:
		look.splash(at, clampf(speed / 8.0, 0.4, 1.4))
		Bus.arena_moment.emit(&"water_splash", at, clampf(speed / 14.0, 0.15, 0.6))
	else:
		look.splash(at, 0.3)


func _soak(fighter: Fighter, wet_now: bool, delta: float) -> void:
	var wet: float = _wet.get(fighter, 0.0)
	if wet_now:
		wet = minf(1.0, wet + delta * 2.4)
	else:
		if fighter.motion.playing() == &"shake" and wet > DAMP:
			wet = maxf(DAMP, wet - delta / SHAKE_TIME)
		wet = maxf(0.0, wet - delta / DRY_TIME)
		if drips:
			drips.run_off(fighter, wet, delta)
	_wet[fighter] = wet
	if absf(wet - float(_shown.get(fighter, 0.0))) > 0.04 or (wet == 0.0 and _shown.get(fighter, 0.0) > 0.0):
		_shown[fighter] = wet
		# Looks soaked for a good while before it starts to look dry.
		fighter.skin.set_wet(smoothstep(0.0, 0.65, wet))


func drench(fighter: Fighter) -> void:
	_wet[fighter] = 1.0


func wetness(fighter: Fighter) -> float:
	return _wet.get(fighter, 0.0)


func in_water(fighter: Fighter) -> bool:
	return _under.get(fighter, false)
