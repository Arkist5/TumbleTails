extends FightRig
## What eight animals cost: a physics tick split into scripts and engine, and the work per drawn frame.
## Runs two ticks a frame like a 60 Hz screen. `-- ruins` does it in the real arena, `-- level=N` under
## that much Overload. In the yard it fails when a typical tick has grown by more than half.
##
## Other work on the machine slows everything alike, so a tick is counted in yardsticks: a fixed piece of
## script timed all through the same run. After making fighters cheaper, write the new figures down here.
const USUAL := {standing = 21.0, running = 30.0, brawling = 29.0, heap = 12.5}
const GROWTH := 1.5

var _guarding := false
var _fallen: Array[Fighter] = []
var _homes: Array[Vector3] = []
var _late: Late
var _yard: PackedFloat32Array = []
var _spot := Transform3D.IDENTITY


## Notes when the scripts of a tick are done, and when the ticks are over and a frame begins.
class Late extends Node:
	var at := 0
	var frame_at := 0

	func _physics_process(_dt: float) -> void:
		at = Time.get_ticks_usec()

	func _process(_dt: float) -> void:
		frame_at = Time.get_ticks_usec()


func _middle(times: PackedFloat32Array, share := 0.5) -> float:
	times.sort()
	return times[int((times.size() - 1) * share)] if times.size() else 0.0


## About as much script as one animal's tick, of the same sort.
func _yardstick() -> void:
	var from := Time.get_ticks_usec()
	var at := Transform3D(Basis.IDENTITY, Vector3.ONE)
	for i in 250:
		var turn := Quaternion(Vector3.UP, i * 0.01)
		at = Transform3D(Basis(turn), at.origin.lerp(Vector3(i, 1, 0), 0.1)) * at
		if at.origin.length_squared() > 9.0:
			at.origin = at.origin.limit_length(2.0)
		_spot = at
	_yard.append((Time.get_ticks_usec() - from) / 1000.0)


func _measure(label: String, seconds: float, each := Callable()) -> void:
	var ticks: PackedFloat32Array = []
	var scripts: PackedFloat32Array = []
	var frames: PackedFloat32Array = []
	_yard.clear()
	var last := Time.get_ticks_usec()
	for i in roundi(seconds / DT):
		if each.is_valid():
			each.call(i * DT)
		for who in _fallen:
			who.spawn(_homes[who.seat], 0.0)
		_fallen.clear()
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		var over := now
		if _late.frame_at > last:
			over = _late.frame_at
			frames.append((now - over) / 1000.0)
		ticks.append((over - last) / 1000.0)
		scripts.append((_late.at - last) / 1000.0)
		if i % 8 == 0:
			_yardstick()
		last = Time.get_ticks_usec()
	var typical := _middle(ticks)
	var yard := _middle(_yard)
	var yards := typical / yard
	print("  %-9s tick %.2f ms, 95th %.2f, worst %.2f  (scripts %.2f, engine %.2f)   drawing %.2f   = %.1f yardsticks, 95th %.1f" % [
		label, typical, _middle(ticks, 0.95), ticks[-1], _middle(scripts), typical - _middle(scripts), _middle(frames), yards, _middle(ticks, 0.95) / yard])
	if USUAL.has(label) and _guarding:
		check(yards < USUAL[label] * GROWTH, "%s: %.1f yardsticks of %.3f ms, usually %.1f" % [label, yards, yard, USUAL[label]])


func run() -> void:
	var words := OS.get_cmdline_user_args()
	for word in words:
		if word.begins_with("level="):
			Overload.level = int(word.trim_prefix("level="))
	_guarding = Overload.level == 0 and not words.has("ruins")
	Engine.physics_ticks_per_second = 120
	_late = Late.new()
	_late.process_physics_priority = 10000
	_late.process_priority = -10000
	add_child(_late)
	await fresh()
	for i in 8:
		_homes.append(Vector3((i % 4) * 1.6 - 2.4, 0, (i / 4) * 1.6))
	if words.has("ruins"):
		world.free()
		var arena: Arena = (load("res://arena/ruins.tscn") as PackedScene).instantiate()
		world = arena
		add_child(world)
		var spots := arena.spawn_points()
		for i in 8:
			_homes[i] = spots[i % spots.size()].origin + Vector3(0, 0.1, 0)
		await step(0.5)
		await _measure("no one", 1.5)
	var crew: Array[Fighter] = []
	for i in 8:
		crew.append(fighter(_homes[i], 0.0, true))
	# Nobody stays out, or the figures would be for fewer than eight.
	Bus.fell_out.connect(func(who: Fighter, _by: Fighter) -> void: _fallen.append(who))
	await step(0.6)
	await _measure("standing", 2.5)
	await _measure("running", 2.5, func(t: float) -> void:
		for f in crew:
			f.intent.move = Vector2.from_angle(t * 4.0)
			f.intent.run = true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var until: PackedFloat32Array = [0, 0, 0, 0, 0, 0, 0, 0]
	var act: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0]
	await _measure("brawling", 8.0, func(t: float) -> void:
		for k in 8:
			var f := crew[k]
			if t >= until[k]:
				until[k] = t + rng.randf_range(0.2, 0.7)
				act[k] = rng.randi_range(0, 8)
			var way := crew[(k + 1 + int(t)) % 8].center() - f.center()
			f.intent.move = Vector2(way.x, way.z).normalized()
			f.intent.run = act[k] == 1
			f.intent.jump = act[k] == 0
			f.intent.punch = act[k] in [1, 2] and fmod(t, 0.3) < 0.1
			f.intent.kick = act[k] == 3
			f.intent.headbutt = act[k] == 4
			f.intent.grab = act[k] in [5, 6]
			f.intent.guard = act[k] == 7)
	for i in 8:
		crew[i].intent = Intent.new()
		crew[i].spawn(_homes[i], i)
	await step(0.3)
	for i in 8:
		crew[i].spawn(_homes[0] + Vector3(0.1 * (i % 3), 0.2 + i * 1.4, 0.1 * (i % 2)), i)
		crew[i].hurt.knock_out(4.2, null)
	await _measure("heap", 3.8)
	done()
