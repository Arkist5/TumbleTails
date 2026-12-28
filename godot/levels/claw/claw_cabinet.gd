class_name ClawCabinet
extends Arena
## Inside an arcade claw machine. The glass bounces everybody back, so the ways out are the prize
## chute, the trays that open one after another, and the claw.

const WARN_TEXT := {
	trays = "A prize tray is opening!",
	last = "Last tray! Hold on to your prizes!",
}
## Between the first tray to go and the last, the claw gets into its stride.
const EAGER := Vector2(20.0, 75.0)

var map: ClawMap
var look: ClawLook
var claw: ClawMachine
var stones := {}
var props: Array[ClawProp] = []
var railings: RuinsRailings
var running := false
var club: CloudClub
var _warned := {}
var _view := AABB()


func _ready() -> void:
	title = "Claw Machine"
	music = &"music_claw"
	ambience = &"amb_claw"
	kill_height = -4.2
	map = ClawMap.new()
	look = ClawLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	look.setup(self)
	ClawBuilder.build(self)
	railings = RuinsRailings.build(self, &"claw", "res://levels/claw/railings.json", stones)
	claw = ClawMachine.new()
	claw.name = "Machine"
	add_child(claw)
	claw.setup(self)
	reset()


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
	claw.retire()


func reset() -> void:
	running = false
	club = null
	map.reset()
	_warned.clear()
	for stone: RuinsStone in stones.values():
		stone.stand()
	for prop in props:
		prop.reset()
	railings.reset()
	claw.reset()
	look.reset()
	_view = _standing_box()


## The riders of this round, so the claw has somebody to take turns.
func welcome(riders: CloudClub) -> void:
	club = riders


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	return map.is_floor(at, ahead) and not claw.threatens(at, ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return map.path_step(from, to)


func chances() -> Array[Chance]:
	var out := Chance.loose(props, self)
	var chute: Dictionary = map.data.chute
	out.append(Chance.trap(&"chute", Vector3(chute.x, 0.0, chute.z), 0.9))
	var rescue := claw.rescue()
	if rescue:
		out.append(rescue)
	return out


func wriggle(who: Fighter) -> float:
	return clampf(claw.progress, 0.0, 1.0) if claw.prize == who else -1.0


func tag_prompt(who: Fighter) -> StringName:
	return claw.help_from(who)


func eagerness() -> float:
	return smoothstep(EAGER.x, EAGER.y, map.clock)


func _physics_process(delta: float) -> void:
	if running:
		map.clock += delta
		_run_trays()
	claw.advance(delta)
	railings.advance(delta, map.clock if running else 0.0)
	var box := _standing_box()
	var ease_by := 1.0 - exp(-1.5 * delta)
	_view = AABB(_view.position.lerp(box.position, ease_by), _view.size.lerp(box.size, ease_by))
	for prop in props:
		if not prop.is_gone() and prop.global_position.y < kill_height:
			prop.lose()


func _run_trays() -> void:
	var warning: float = map.data.warning
	for id: StringName in stones:
		var fall := map.falls[id]
		if fall <= 0.0 or map.clock < fall - warning:
			continue
		var stone: RuinsStone = stones[id]
		if map.clock >= fall:
			if stone.state < RuinsStone.State.FALLING:
				stone.fall()
				look.open_tray(stone.global_position)
				Bus.arena_moment.emit(&"crumble_tray", stone.global_position, 1.0)
		else:
			stone.shake((map.clock - fall + warning) / warning)
			if not _warned.has(id):
				_warned[id] = true
				var kind := &"last" if fall > 70.0 else &"trays"
				Bus.arena_warning.emit(kind, WARN_TEXT[kind])
				Bus.arena_moment.emit(&"stone_rumble", stone.global_position, 0.5)


func _standing_box() -> AABB:
	var box := AABB()
	var empty := true
	for s in map.surfaces:
		if s.is_block or not map.stands(s, 0.5):
			continue
		for p in s.poly:
			var at := Vector3(p.x, s.height(p), p.y)
			box = AABB(at, Vector3.ZERO) if empty else box.expand(at)
			empty = false
	box.size.y = maxf(box.size.y, 1.0) + 1.6
	return box
