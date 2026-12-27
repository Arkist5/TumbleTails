extends SceneTree
## Capture a real guard, incoming punch, throw and recovery with the arena's own lighting.
## Add 'edge' to see a sprint over the lip and a jump just in time.
## godot --path godot --resolution 1280x720 --fixed-fps 60 -s tests/film/reactions.gd -- out=res://shots/reactions animals=0,1,3,7

var _out := "res://shots/reactions"
var _eye := Camera3D.new()
var _hero: Node3D
var _rival: Node3D
var _prefix := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var animals := PackedStringArray(["0", "1", "3", "7"])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		if arg.begins_with("animals="):
			animals = arg.trim_prefix("animals=").split(",")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out)) != OK:
		quit(1)
		return
	root.add_child(_eye)
	_eye.near = 0.1
	_eye.far = 400.0
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for animal in animals:
		seed(933)
		_prefix = "%02d" % int(animal)
		var arena: Node3D = load("res://arena/ruins.tscn").instantiate()
		root.add_child(arena)
		arena.begin_round()
		_hero = _fighter(int(animal), 0, Vector3(-1.4, 0.01, 2.3), 0.55)
		_rival = _fighter(11 if animal != "11" else 0, 1, Vector3(1.4, 0.01, 3.5), -1.98)
		if OS.get_cmdline_user_args().has("edge"):
			await _brink(false)
			await _brink(true)
		else:
			await _duel()
			await _throw()
			await _rise()
		_hero.free()
		_rival.free()
		arena.end_round()
		arena.free()
		await process_frame
	quit()


func _fighter(which: int, seat: int, at: Vector3, yaw: float) -> Node3D:
	var f: Node3D = load("res://fighter/fighter.gd").new()
	f.animal = which
	f.position = at
	f.seat = seat
	f.facing = yaw
	root.add_child(f)
	return f


func _duel() -> void:
	_aim(Vector3(0.1, 1.7, 7.5), Vector3(0.14, 1.05, 3.0), 36.0)
	await _wait(32)
	await _shot("pair")
	_aim(Vector3(-0.42, 1.48, 5.55), Vector3(-1.4, 1.04, 2.34), 39.0)
	await _wait(3)
	await _shot("read")
	_rival.intent.punch = true
	var alarm := false
	var full := false
	for frame in 102:
		await process_frame
		if not alarm and _hero.skin.feeling == &"awe":
			alarm = true
			await _wait(8)
			await _shot("notice")
		if not full and _hero.skin.feeling == &"scared":
			full = true
			await _wait(13)
			await _shot("brace")
			break
	_hero.intent.guard = true
	await _wait(8)
	await _shot("guard")
	_hero.intent.guard = false
	_rival.intent.punch = false
	await _wait(60)


func _throw() -> void:
	_hero.spawn(Vector3(-1, 0.01, 2.3), 1.05)
	_rival.spawn(Vector3(-0.04, 0.01, 2.84), 1.05 - PI)
	_aim(Vector3(0, 1.82, 7.4), Vector3(-0.05, 1.5, 2.4), 40.0)
	await _wait(18)
	for i in 78:
		var gap: Vector3 = _rival.center() - _hero.center()
		_hero.intent.move = Vector2(gap.x, gap.z).normalized() * 0.7 if not _hero.holding() else Vector2.ZERO
		_hero.intent.grab = true
		await process_frame
	await _shot("hoist")
	_hero.intent.punch = true
	await _wait(3)
	_hero.intent.punch = false
	_hero.intent.grab = false
	_hero.intent.move = Vector2.ZERO
	await _wait(9)
	await _shot("send")
	var spot: Vector3 = _hero.global_position
	_aim(spot + Vector3(2.3, 1.38, 2.45), spot + Vector3(0, 1.07, 0), 40.0)
	await _wait(30)
	await _shot("laugh")
	await _wait(17)
	await _shot("gloat")
	await _wait(35)


func _rise() -> void:
	_rival.spawn(Vector3(5.3, 0.01, 2.4), 0.0)
	_hero.spawn(Vector3(-1.1, 0.01, 4.3), 0.4)
	await _wait(16)
	_hero.hurt.knock_out(0.85, null)
	for i in 180:
		await process_frame
		if _hero.motion.playing() == &"dust_off":
			var at: Vector3 = _hero.global_position
			var angle: float = _hero.facing - 0.18
			_aim(at + Vector3(sin(angle) * 3.3, 1.78, cos(angle) * 3.3), at + Vector3(0, 1.03, 0), 40.0)
			await _wait(13)
			await _shot("check")
			await _wait(14)
			await _shot("swipe")
			await _wait(16)
			await _shot("flick")
			await _wait(12)
			await _shot("ready")
			return
	push_error("missed recovery for " + _prefix)


func _brink(jump: bool) -> void:
	_rival.spawn(Vector3(6, 3.4, -1.6), 0.0)
	_hero.intent.move = Vector2.ZERO
	_hero.intent.run = false
	_hero.intent.jump = false
	_hero.spawn(Vector3(0, 0.01, 2.2), 0.0)
	await _wait(18)
	_hero.intent.move = Vector2.DOWN
	_hero.intent.run = true
	for tick in 67:
		if jump and tick == 39:
			_hero.intent.jump = true
		await process_frame
		var at: Vector3 = _hero.global_position + Vector3.UP * 0.91
		_aim(at + Vector3(-3.15, 0.62, 2.62), at, 36.0)
		if tick in [25, 34, 38, 41, 45, 51, 56, 65]:
			await _shot(("jump" if jump else "edge") + str(tick))


func _wait(frames: int) -> void:
	for frame in frames:
		await process_frame


func _aim(at: Vector3, target: Vector3, degrees: float) -> void:
	_eye.fov = degrees
	_eye.look_at_from_position(at, target)


func _shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	var name := _prefix + "_" + id
	print(name, "  ", _hero.motion.playing(), "  ", _hero.skin.mood, "/", _hero.skin.feeling)
	var rgb := root.get_texture().get_image()
	if rgb.save_png(_out.path_join(name + ".png")) != OK:
		push_error("Cannot write " + name)
