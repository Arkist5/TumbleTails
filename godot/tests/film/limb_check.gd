extends RefCounted
## Identify a violent correction inside the physics solver, including
## the part, seat and previous frame, without touching forces or controls.

var game: Node
var report := {samples=0, jumps=0, high=0.0, gap=0.0, lateral=0.0, freezes=0}
var _rate := 1.0
var frame := 0
var trace := -90
## A deterministic comparison can replay the exact old controls up to
## a chosen impact. The last few frames then test the current tempo.
class EarlierClock extends Tempo:
	var until := 0

	func _process(delta: float) -> void:
		var legacy := Engine.get_process_frames() < until and _freeze > 0.
		if legacy:
			_releasing = false
		super._process(delta)
		if legacy:
			Engine.time_scale = FREEZE
var seat := 1
var previous: Dictionary = {}
var _dump := -1


func open(match_node: Node) -> void:
	game = match_node
	for word in OS.get_cmdline_user_args():
		if word.begins_with("echo="):
			var clock: Node = game.tempo
			clock.set_script(EarlierClock)
			clock.until = Engine.get_process_frames() + word.trim_prefix("echo=").to_int()
		elif word.begins_with("inspect="):
			trace = word.trim_prefix("inspect=").to_int()
		elif word.begins_with("limb_seat="):
			seat = word.trim_prefix("limb_seat=").to_int()
	game.get_tree().physics_frame.connect(_check)


func close() -> void:
	game.get_tree().physics_frame.disconnect(_check)
	print("SOLVER ", JSON.stringify(report))


func _check() -> void:
	if not is_instance_valid(game) or game.phase != 3:
		previous.clear()
		return
	var time: float = game.mode.elapsed if game.mode is Expedition else game.clock
	if Engine.time_scale < .22 and _rate >= .22:
		report.freezes += 1
	var scale_before := _rate
	_rate = Engine.time_scale
	for hero in game.fighters:
		var key: int = hero.seat
		if hero.state == hero.State.OUT or game.fallen.has(hero):
			previous.erase(key)
			continue
		var chest: RigidBody3D = hero.body.bodies[1]
		var at := chest.global_position
		var shift: float = previous.get(key, at).distance_to(at)
		var gap: float = hero.body.joint_gap(1)
		var driver := hero.global_position as Vector3
		var lateral := Vector2(at.x - driver.x, at.z - driver.z).length() if hero.state==hero.State.ACTIVE else 0.
		report.samples += 1
		report.high = maxf(report.high, shift)
		report.gap = maxf(report.gap, gap)
		report.lateral = maxf(report.lateral, lateral)
		if shift > .48:
			report.jumps += 1
			if report.jumps <= 15:
				print("JUMP ", frame, " seat ", key," t ",time," rate ",scale_before,">",_rate," from ",previous[key]," to ",at,
						" v ",chest.linear_velocity," driver ",driver, " gap ", gap, " state ", hero.state)
				_dump = Engine.get_physics_frames() + 3
		if frame >= trace - 4 and frame <= trace + 6 and key == seat or Engine.get_physics_frames() <= _dump and key == seat:
			var body: Node3D = hero.body
			var next: Vector3 = body.goal(1)
			print("LIMB ",frame,"/",Engine.get_physics_frames()," t ",snappedf(time,.0001)," scale ",Engine.time_scale,
					" chest ",at.snapped(Vector3.ONE*.01)," v ",chest.linear_velocity.snapped(Vector3.ONE*.1),
					" aim ",next.snapped(Vector3.ONE*.01)," hips ",body.bodies[0].global_position.snapped(Vector3.ONE*.01),
					" gap ",snappedf(gap,.001)," joint ",body.worst_part()," ",snappedf(body.worst_joint(),.001),
					" move ",hero.strikes.move," holding ",hero.grip.prey!=null," who ",hero.held)
		previous[key] = at
