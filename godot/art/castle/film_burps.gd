extends SceneTree
## Both real hamster rigs, slim and four cakes heavy, in the castle light. No match or save.
## godot --path godot --resolution 1920x1080 --fixed-fps 60 -s art/castle/film_burps.gd -- out=res://shots/burps
## Add every=2 to get a 30 fps sequence of the front view instead of the selected photographs.

const COURT := Vector3(21.9, 3.0, 0.0)
const STEP := 1.0 / 60.0
const PASS := 161
const CATCH := 204
const BEATS := {
	0: "smug", 17: "hiccup", 32: "puff", 43: "again", 58: "worried", 77: "brace",
	85: "burp", 95: "crown", 102: "look_up", 111: "bonk", 128: "dignity", 157: "settled",
	170: "liftoff", 190: "bank", 208: "caught", 215: "rebound", 228: "wink", 266: "held",
}

var _camera := Camera3D.new()
var _kings: Array[RigidBody3D] = []
var _out := ""
var _saved := 0
var _ok := true
var _biggest_turn := 0.0


func _initialize() -> void:
	_film.call_deferred()


func _film() -> void:
	var args := {out = "res://shots/burps", every = "0"}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_out = ProjectSettings.globalize_path(args.out)
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("Cannot create " + _out)
		quit(1)
		return
	var every := maxi(0, int(args.every))
	seed(12626)
	# Wait for the game's autoloads before resolving either script, including the Bus signals.
	var arena: Node = load("res://modes/castle/castle.tscn").instantiate()
	root.add_child(arena)
	arena.begin_round()
	_camera.near = 0.12
	_camera.far = 400.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(_camera)
	for side in 2:
		var king: RigidBody3D = load("res://modes/castle/castle_king.gd").new()
		king.setup(side)
		king.freeze = true
		king.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		king.bites = 4 * side
		king.home = COURT + Vector3(-1.44 if side == 0 else 1.09, 0, 0)
		king.transform = Transform3D(Basis.IDENTITY, king.home + Vector3.UP * (king.radius() + 0.05))
		arena.add_child(king)
		king.set_physics_process(false)
		king.look.set_process(false)
		_kings.append(king)
	for tick in 6:
		await process_frame
	# Drive the looks at fixed instants. Extra camera angles do not advance any springs.
	for frame in range(-120, 267):
		var u := clampf(float(frame - PASS) / (CATCH - PASS), 0.0, 1.0)
		var lift := 0.68 * 4.0 * u * (1.0 - u)
		for king in _kings:
			_act(king, frame, u, lift)
		if frame < 0:
			continue
		var centre := COURT + Vector3.UP * (1.50 + lift)
		if every > 0:
			if frame % every == 0:
				await _shot("front_%04d" % frame, centre, Vector3(0, 1.14, 5.8), 35.5)
		elif BEATS.has(frame):
			var key := "%03d_%s" % [frame, BEATS[frame]]
			await _shot(key, centre, Vector3(0, 1.14, 5.8), 35.5)
			if frame in [77, 85, 102, 190, 228]:
				# Match camera pitch and lens at a typical shared distance.
				await _shot(key + "_play", COURT + Vector3.UP, Vector3(0, 8.24, 13.71), 36.0)
			if frame in [77, 85, 128, 208]:
				await _shot(key + "_profile", centre + Vector3.RIGHT * 1.09, Vector3(4.7, 0.9, 1.55), 41.0)
	await _blocked(every == 0)
	_check(_biggest_turn < 90.0, "no wrist flips between poses")
	print("Largest change in arm angle per frame %.1f degrees" % _biggest_turn)
	arena.end_round()
	arena.queue_free()
	await process_frame
	await process_frame
	print("film_burps: %s, %d photographs in %s" % ["passed" if _ok else "failed", _saved, _out])
	quit(0 if _ok and _saved > 0 else 1)


func _act(king: RigidBody3D, frame: int, u: float, lift: float) -> void:
	var look: Node3D = king.look
	if frame == 1:
		look.gulp()
	if frame >= 1 and frame <= 78:
		look.prepare_burp(frame / 78.0)
	elif frame == 79:
		look.burp()
	elif frame == PASS:
		king.fly((CATCH - PASS) * STEP)
		look.relay()
	elif frame == CATCH:
		king.fly(0.0)
		look.posed = look.Mood.CONTENT if king.side == 0 else look.Mood.PANIC
		look.caught()
	if frame >= PASS:
		king.position.y = COURT.y + king.radius() + 0.20 + lift
		# Track the arc horizontally so that both faces stay in the same place in frame.
		king.linear_velocity = Vector3(7.5, 3.8 - 7.6 * u, 0.0) if frame < CATCH else Vector3.ZERO
	if frame < 0:
		look._process(STEP)
		return
	_step(look)
	match frame:
		77: _check(look._cheeks[0].scale.x > 1.7 and look._pout.visible, "puffed cheeks, lips sealed")
		85: _check(look._maw.visible and look._maw.scale.y > 1.2, "mouth open on impact")
		95: _check(look._crown.position.y > 1.4, "crown lifts clear of head")
		157: _check(look._crown.position.y < 1.05, "crown lands")
		190: _check(absf(look._arms[0].basis.y.x) > 0.65, "arms out in flight")
		228:
			var winked := absf(look._lids[king.side].rotation.x - look._lows[king.side].rotation.x) < 0.1
			_check(winked and look._lids[1 - king.side].rotation.x < -0.5, "one wink on catch")


func _step(look: Node3D) -> void:
	var left: Basis = look._arms[0].basis
	var right: Basis = look._arms[1].basis
	look._process(STEP)
	for side in 2:
		var before := left if side == 0 else right
		var after: Basis = look._arms[side].basis
		var turn := before.get_rotation_quaternion().angle_to(after.get_rotation_quaternion())
		_biggest_turn = maxf(_biggest_turn, rad_to_deg(turn))


## Interrupt a pass mid-warning. Check that the cheeks stay full, there is no wave, and
## sending him home in the middle of a burp puts his crown straight back on his head.
func _blocked(photograph: bool) -> void:
	for king in _kings:
		king.look.posed = -1
		king.look.prepare_burp(0.94)
		king.fly(0.8)
		king.look.relay()
		king.rotation.y = 1.55 if king.side == 0 else -1.55
		for tick in 22:
			_step(king.look)
		king.fly(0.0)
		for tick in 12:
			_step(king.look)
		_check(king.look._cheeks[0].scale.x > 1.7 and king.look._pout.visible, "blocked pass returns to the warning")
	if photograph:
		await _shot("blocked", COURT + Vector3.UP * 1.5, Vector3(0, 1.14, 5.8), 35.5)
	for king in _kings:
		king.look.burp()
		for tick in 16:
			king.look._process(STEP)
		king.look.reset_gags()
		king.look._process(STEP)
		_check(king.look._cheeks[0].scale.x < 1.35 and king.look._crown.position.y < 1.05, "reset clears the gag")


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error("film_burps failed: " + message)
		_ok = false


func _shot(key: String, target: Vector3, offset: Vector3, lens: float) -> void:
	_camera.fov = lens
	_camera.look_at_from_position(target + offset, target)
	for tick in 2:
		await RenderingServer.frame_post_draw
	var file := _out.path_join(key + ".jpg")
	if root.get_texture().get_image().save_jpg(file, 0.96) == OK:
		_saved += 1
	else:
		_check(false, "saving " + file)
