extends SceneTree
## Freeze two real views and count pixels contributed by the animal itself
## through the front of each castle and through each goal in the park.
## --path godot --fixed-fps 60 -s tests/film/cutaways.gd -- out=...

const Foreground = preload("res://front/camera/foreground.gd")
const ViewPane = preload("res://front/camera/pane.gd")

var kit: RefCounted
var main: Node
var game: Node
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	if out:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	kit = load("res://tests/front_kit.gd").new(self, "wall_film")
	await kit.open_game()
	main = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.follow.tilt = 14.0
	for mode: StringName in [&"castle", &"ball"]:
		settings.follow.swing = 0.0
		if not await kit.fight([7, 0], [], {mode = mode, wins = 2, toys = false}):
			kit.check(false, "%s starts" % mode)
			continue
		game = main.game
		await kit.seconds(2.0)
		for seat in 2:
			var side := 1.0 if seat == 0 else -1.0
			# Just outside the destructible wall. The old x=12.85 was
			# clear before cake slices existed and is now INSIDE one.
			var spot := Vector3(11.94 * side, 0.04, -4.64) if mode == &"castle" else Vector3(8.4 * side, 0.04, 3.57 * side)
			game.fighters[seat].spawn(spot, -side * PI * 0.5)
			game.eyes[seat].cut()
		await kit.frames(20)
		await _freeze(mode, true)
		settings.follow.swing = 4.0
		await kit.seconds(3.8 if mode == &"castle" else 1.6)
		await _freeze(mode + "_lift", false)
		main._end_match()
		await kit.frames(4)
	await kit.finish()


func _freeze(label: String, blocked: bool) -> void:
	var eyes: Array[Camera3D] = []
	for seat in 2:
		var eye: Camera3D = ViewPane.of_seat(seat).camera
		eyes.append(eye)
		var point: Vector3 = game.fighters[seat].center()
		var ray := PhysicsRayQueryParameters3D.create(eye.global_position, point, 1)
		var hit := not eye.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		print("  ", label, " P", seat + 1, " pitch %.1f deg" % rad_to_deg(game.eyes[seat].tilt), " from ", eye.global_position, " to ", point, " blocked ", hit)
		if blocked:
			kit.check(hit, "a solid object is in the way")
		elif label == "castle_lift":
			kit.check(not hit, "an idle camera can see round the cake without a cutaway")
	paused = true
	var markers: Node = main._markers
	var before := markers.process_mode
	var slide: Node = main.split
	var was := slide.process_mode
	markers.process_mode = Node.PROCESS_MODE_DISABLED
	slide.process_mode = Node.PROCESS_MODE_DISABLED
	# Suppress the bright team silhouette so it can never count as the animal.
	for seat in 2:
		markers._shade(game.fighters[seat], false, 1.0)
	var shown := await _grab(eyes, label + "_open")
	var still := await _grab(eyes)
	for seat in 2:
		game.fighters[seat].skin.visible = false
	var empty := await _grab(eyes)
	for seat in 2:
		Foreground.hide(seat)
	var wall := await _grab(eyes)
	for seat in 2:
		game.fighters[seat].skin.visible = true
	var shut := await _grab(eyes, label + "_shut")
	for seat in 2:
		var eye := eyes[seat]
		var pos := Vector2i(eye.unproject_position(game.fighters[seat].center()))
		var region := Rect2i(pos - Vector2i(132, 174), Vector2i(264, 320))
		var noise := _count(shown[seat], still[seat], region)
		var actor := _count(still[seat], empty[seat], region)
		var original := _count(shut[seat], wall[seat], region)
		print("  ", label, " P", seat + 1, " pixels ", actor, " vs ", original, " animated background ", noise)
		kit.check(actor - noise > 4000, "the actual plush is visible in P%d's view" % (seat + 1))
		if blocked:
			kit.check(actor - noise > original + 1500, "cutaway reveals the player")
	markers.process_mode = before
	slide.process_mode = was
	paused = false
	await kit.frames(3)


func _grab(eyes: Array[Camera3D], label := "") -> Array[Image]:
	for frame in 3:
		await RenderingServer.frame_post_draw
	var pictures: Array[Image] = []
	for seat in 2:
		var picture := eyes[seat].get_viewport().get_texture().get_image()
		pictures.append(picture)
		if out and label:
			picture.save_png(out.path_join(label + "_p%d.png" % (seat + 1)))
	return pictures


func _count(one: Image, two: Image, region: Rect2i) -> int:
	var area := region.intersection(Rect2i(Vector2i.ZERO, one.get_size()))
	var pixels := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var d := one.get_pixel(x, y) - two.get_pixel(x, y)
			if absf(d.r) + absf(d.g) + absf(d.b) > 0.20:
				pixels += 1
	return pixels
