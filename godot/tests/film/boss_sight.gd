extends "res://tests/boss_sight.gd"
## Two perpendicular views of the same frozen fight. The left hero is behind the body
## in the first view, the right one in the second. Compare to the intact weave.
## godot --path godot --fixed-fps 60 -s tests/film/boss_sight.gd -- out=res://shots/boss_sight

const SIZE := Vector2i(640, 720)
const EYES := [Vector3(0, 5.7, 9.5), Vector3(9.5, 5.7, 0)]
var ports: Array[SubViewport] = []
var cameras: Array[Camera3D] = []
var out := "res://shots/boss_sight"


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	root.disable_3d = true
	_build(2)
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	arena.look.set_quality(2)
	arena.look._process(1.0 / 60.0) # Put the toy train on its track before freezing time.
	rig._process(1.0 / 60.0)
	for i in 2:
		var actor := cast[i]
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		var floor_at := Vector3(0, 0, -3.2) if i == 0 else Vector3(-3.2, 0, 0)
		actor.spawn(floor_at, i * PI * 0.5)
		actor._process(1.0 / 60.0)
		var mark: Node3D = arena.look.mark()
		mark.disc(floor_at, 1.35)
		mark.fill = 0.7
		mark._process(0.2)
		var port := SubViewport.new()
		port.size = SIZE
		port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		port.msaa_3d = Viewport.MSAA_2X
		root.add_child(port)
		ports.append(port)
		var eye := Camera3D.new()
		eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		port.add_child(eye)
		eye.set_perspective(48.0, 0.2, 400.0)
		eye.look_at_from_position(EYES[i], Vector3(0, 2.45, 0))
		cameras.append(eye)
	if DisplayServer.get_name() == "headless":
		print("boss_sight film needs a display for pixel checks")
		quit(1)
		return
	_check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) == OK, "create output folder")
	var shut := await _shot("01-solid", 0)
	var one := await _shot("02-first", 1)
	var both := await _shot("03-both", 2)
	_change(shut, one, 0, 0, true, "first hero")
	_change(shut, one, 1, 1, false, "no hole copied to second pane")
	_change(shut, both, 1, 1, true, "second hero")
	# A hole alone isn't enough. It must actually be the hero visible through it.
	var empty := await _shot("03-empty", 2, false)
	for i in 2:
		_change(empty, both, i, i, true, "animal visible %d" % i)
	# A camera swap and the off-centre projections used while the split slides.
	for i in 2:
		cameras[i].look_at_from_position(EYES[1 - i], Vector3(0, 2.45, 0))
		cameras[i].set_frustum(0.18, Vector2(-0.02 if i == 0 else 0.02, 0), 0.2, 400.0)
	# Leave both actors active through the cut. The rig must not need a new upload.
	both = await _shot("05-slide", 2)
	shut = await _shot("04-slide-solid", 0)
	for i in 2:
		_change(shut, both, i, 1 - i, true, "slide %d" % i)
	# Cross to the other side of the very same hero. At this low angle the animal
	# overlaps Grumblegear's body while standing in front of it. Include the ring
	# outside its silhouette, where a depth-blind cutout would pierce the plush.
	cameras[1].set_perspective(60.0, 0.2, 400.0)
	cameras[1].look_at_from_position(Vector3(0, 0.35, -6.7), Vector3(0, 1.65, 0))
	shut = await _shot("06-front-solid", 0)
	one = await _shot("07-front", 1)
	_change(shut, one, 1, 0, false, "in front", 150)
	empty = await _shot("08-front-empty", 1, false)
	_change(empty, one, 1, 0, true, "animal visible in front")
	print("boss_sight film ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


## Control the active list separately from whether the heroes are drawn.
func _shot(label: String, active: int, draw_heroes := true) -> Array[Image]:
	for i in 2:
		cast[i].skin.visible = i < active
	arena._process(1.0 / 60.0)
	for actor in cast:
		actor.skin.visible = draw_heroes
	for tick in 3:
		await RenderingServer.frame_post_draw
	var pair := Image.create(SIZE.x * 2, SIZE.y, false, Image.FORMAT_RGB8)
	var images: Array[Image] = []
	for i in 2:
		var frame := ports[i].get_texture().get_image()
		frame.convert(Image.FORMAT_RGB8)
		images.append(frame)
		pair.blit_rect(frame, Rect2i(Vector2i.ZERO, SIZE), Vector2i(i * SIZE.x, 0))
	_check(pair.save_png(out.path_join(label + ".png")) == OK, "save " + label)
	return images


func _change(before: Array[Image], after: Array[Image], pane: int, seat: int, wanted: bool, label: String, radius := 22) -> void:
	var at := Vector2i(cameras[pane].unproject_position(cast[seat].center()))
	var pixels := 0
	var changed := 0
	for y in range(at.y - radius, at.y + radius):
		for x in range(at.x - radius, at.x + radius):
			if not Rect2i(Vector2i.ZERO, SIZE).has_point(Vector2i(x, y)):
				continue
			var d := before[pane].get_pixel(x, y) - after[pane].get_pixel(x, y)
			if absf(d.r) + absf(d.g) + absf(d.b) > 0.12:
				changed += 1
			pixels += 1
	var fraction := float(changed) / maxi(pixels, 1)
	print(label, " at ", at, " changed %.1f%%" % (fraction * 100.0))
	_check(pixels > 0 and (fraction > 0.3 if wanted else fraction < 0.08), label)
