extends SceneTree
## Rear warnings, swing limits, independent vetoes and closing the live camera panel.
## Run at 60 frames/s. Optionally add -- out=res://shots/duel on a GPU.

var kit: RefCounted
var main: Node
var game: Node
var one: Node3D
var two: Node3D
var eye: Camera3D
var other: Camera3D
var settings: GDScript
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	if out:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	kit = load("res://tests/front_kit.gd").new(self, "combat_camera")
	await kit.open_game()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	main = kit.main
	settings = load("res://front/app/settings.gd")
	kit.check(await kit.fight([7, 0], [], {wins = 1, toys = false}), "start a real two-pad match")
	game = main.game
	eye = game.eyes[0]
	other = game.eyes[1]
	one = game.fighters[0]
	two = game.fighters[1]
	await kit.seconds(2.6)
	await _signal()
	await _turn()
	await _knockout()
	await _breakout()
	await _menus()
	await kit.finish()


func _face_away() -> void:
	kit.pad_state(JOY_BUTTON_X, false, 1)
	kit.axis(JOY_AXIS_RIGHT_X, 0.0)
	await kit.frames(5)
	one.spawn(Vector3(-1.4, 0.04, 1.15), PI)
	two.spawn(Vector3(0.05, 0.04, 4.03), PI + 0.464)
	eye.cut()
	other.cut()
	await kit.frames(16)


func _signal() -> void:
	settings.follow.swing = 0.0
	await _face_away()
	var start: float = eye.yaw
	kit.check(eye.duel.warning == 0.0 and not eye.duel.rival, "passing behind is harmless")
	await _shot("quiet")
	kit.pad_state(JOY_BUTTON_X, true, 1)
	kit.check(await kit.until(func() -> bool: return two.strikes.windup > 0.21, 2.0), "P2 winds up the haymaker")
	print("   danger ", eye.duel.warning, " at ", eye.duel.direction)
	kit.check(eye.duel.warning > 0.9 and eye.duel.hard, "P1 sees a heavy strike coming")
	kit.check(eye.duel.direction.y > 0.65 and eye.duel.direction.x > 0.2, "it points toward the rear right")
	kit.check(other.duel.warning == 0.0, "P2 gets no copy of P1's warning")
	kit.check(absf(angle_difference(eye.yaw, start)) < 0.0001, "automatic turns at zero are off")
	await _shot("behind")
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.2, 4, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(-0.68, 1.0, 2.63)
	game.add_child(wall)
	await kit.seconds(0.38)
	kit.check(eye.duel.warning == 0.0 and not eye.duel.rival, "the same punch behind a solid wall cannot hurt us")
	wall.free()
	one.team = 0
	two.team = 0
	await kit.seconds(0.23)
	kit.check(two.strikes.windup > 0.7 and eye.duel.warning == 0.0, "a teammate charging is safe too")
	one.team = -1
	two.team = -1
	kit.pad_state(JOY_BUTTON_X, false, 1)
	await kit.seconds(1.0)


func _turn() -> void:
	settings.follow.swing = 4.0
	await _face_away()
	var initial: float = eye.yaw
	var was := initial
	var peak := 0.0
	var movement := 0.0
	kit.pad_state(JOY_BUTTON_X, true, 1)
	for tick in 60:
		await process_frame
		peak = maxf(peak, 60.0 * absf(angle_difference(was, eye.yaw)))
		was = eye.yaw
		if tick == 38:
			await _shot("turning")
	movement = angle_difference(initial, eye.yaw)
	print("   automatic turn %.1f degrees, peak %.1f deg/s" % [rad_to_deg(movement), rad_to_deg(peak)])
	kit.check(movement < -0.27 and peak <= 1.10, "automatic turn follows the danger without snapping")
	kit.check(absf(angle_difference(one.facing, PI)) < 0.02 and one.intent.move.is_zero_approx(), "looking around never turns or moves the fighter")
	kit.check(eye.tilt > deg_to_rad(25.0), "rises a little to show the exchange")
	var before: float = eye.yaw
	kit.axis(JOY_AXIS_RIGHT_X, -1.0, 0)
	await kit.frames(9)
	kit.axis(JOY_AXIS_RIGHT_X, 0.0, 0)
	await kit.frames(2)
	kit.check(angle_difference(before, eye.yaw) > 0.31, "the thumb reverses the turn immediately")
	before = eye.yaw
	kit.pad_state(JOY_BUTTON_X, false, 1)
	await kit.seconds(0.8)
	kit.check(absf(angle_difference(before, eye.yaw)) < 0.001, "stays put while the thumb is off")
	await _shot("after")


func _knockout() -> void:
	await _face_away()
	kit.pad_state(JOY_BUTTON_X, true, 1)
	await kit.seconds(0.75)
	var pitch: float = eye.tilt
	kit.check(rad_to_deg(pitch) > 27.0, "the camera has come up to cover the fight")
	one.hurt.knock_out(0.65, two)
	var worst := 0.0
	var rush := 0.0
	var was: Vector3 = eye._at
	for frame in 22:
		await process_frame
		worst = maxf(worst, absf(pitch - eye.tilt))
		rush = maxf(rush, was.distance_to(eye._at))
		pitch = eye.tilt
		was = eye._at
	print("   on knockout, most tilt %.2f deg, most travel %.3f m in a frame" % [rad_to_deg(worst), rush])
	kit.check(worst < deg_to_rad(1.0) and rush < 0.25, "losing control of the fighter eases out of the fight view")
	kit.check(eye.duel.warning == 0.0 and not eye.duel.rival, "the warning goes away immediately")
	kit.pad_state(JOY_BUTTON_X, false, 1)
	await kit.seconds(1.4)


func _breakout() -> void:
	one.spawn(Vector3(-.54,.04,2.11), PI*.5)
	two.spawn(Vector3(.54,.04,2.11),-PI*.5)
	eye.cut()
	other.cut()
	await kit.frames(38)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.,0)
	kit.check(await kit.until(func() -> bool: return two.grip.holder==one,1.5),"P1 takes hold with RT")
	kit.check(two.grip.can_break(true) and not one.grip.can_break(true),"only the lifted player gets a cue")
	await _shot("lift")
	kit.check(await kit.until(func() -> bool: return two.grip.can_break(),.4), "counter opens")
	await kit.frames(4)
	await _shot("guard")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,1)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0,0)
	kit.check(not two.grip.holder and not two.grip.can_break(true) and one.flinch>.0,"P2 slips out with RB")
	await kit.frames(8)
	await _shot("safe")
	await kit.seconds(.61)


func _menus() -> void:
	# A fresh stance clears the intentional recentre after returning to play.
	await _face_away()
	await kit.pad(JOY_BUTTON_BACK, 1)
	kit.check(main.dials.visible, "P2 opens camera controls")
	await kit.pad(JOY_BUTTON_START)
	kit.check(paused and not main.dials.visible, "pause closes the dials")
	await kit.pad(JOY_BUTTON_RIGHT_STICK)
	await kit.pad(JOY_BUTTON_BACK)
	kit.check(not main.dials.visible, "no camera input reaches through pause")
	main.resume()
	await kit.frames(3)
	kit.check(not eye._behind, "no stale stick press on resume")
	await kit.pad(JOY_BUTTON_BACK)
	kit.check(main.dials.visible, "opens again during play")
	game.finish_round(one)
	await kit.frames(2)
	kit.check(not main.dials.visible, "closes at the result")
	await kit.pad(JOY_BUTTON_BACK)
	kit.check(not main.dials.visible, "cannot cover the replay or result")
	await kit.until(func() -> bool: return kit.page() == "results", 12.0)
	kit.check(kit.page() == "results" and not main.dials.visible, "podium has no leftover camera panel")
	await _shot("podium")


func _shot(name: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(name + ".png"))
