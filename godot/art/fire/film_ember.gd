extends SceneTree
## Stages the forge's own moments up close and films them, then times the arena alone.
## godot --path godot --resolution 1600x900 -s art/fire/film_ember.gd -- [tail|squash|lever|late|cost ...]
## Pictures land in shots/ember/.

var arena: Node
## Loaded late: the fighters need the autoloads, which a main script is compiled before.
var fighters: GDScript
var camera: Camera3D
var _shot := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/ember"))
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	fighters = load("res://fighter/fighter.gd")
	arena = (load("res://levels/fire/fire.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	camera = Camera3D.new()
	camera.fov = 38.0
	root.add_child(camera)
	camera.make_current()
	arena.look.set_quality(2)
	await _wait(0.5)
	var wanted := OS.get_cmdline_user_args()
	for scene: String in ["tail", "squash", "lever", "late", "cost"]:
		if wanted.is_empty() or wanted.has(scene):
			arena.begin_round()
			await call(&"_" + scene)
			for fighter: Node in fighters.all.duplicate():
				fighter.queue_free()
			await _wait(0.1)
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _aim(at: Vector3, far: float) -> void:
	camera.look_at_from_position(at + Vector3(0, 0.46, 0.89) * far, at)


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://shots/ember/%02d_%s.jpg" % [_shot, name], 0.9)
	_shot += 1


func _animal(kind: int, at: Vector3, yaw := 0.0) -> Node:
	var fighter: Node = fighters.new()
	fighter.animal = kind
	fighter.seat = fighters.all.size()
	root.add_child(fighter)
	fighter.spawn(at, yaw)
	return fighter


func _tail() -> void:
	_aim(Vector3(-2.2, 1.9, 0.9), 9.0)
	var grate: RefCounted = arena.grates.all[0]
	var one := _animal(0, grate.at, 0.5)
	_animal(3, grate.at + Vector3(2.6, 0, 0.6), -1.2)
	arena.grates.light(grate, 1.7)
	await _wait(1.0)
	await _snap("tell")
	await _wait(0.85)
	await _snap("roar")
	await _wait(0.3)
	await _snap("pop")
	one.intent.move = Vector2(1, 0.2)
	one.intent.run = true
	for i in 5:
		await _wait(0.16)
		await _snap("tail")


func _squash() -> void:
	_aim(Vector3(0, 2.0, -0.6), 11.0)
	_animal(4, Vector3(0.1, 2.06, -1.1))
	_animal(9, Vector3(-2.7, 1.12, -0.6), 1.0)
	_animal(5, Vector3(2.4, 1.12, 0.4), -1.0)
	arena.hammer.due = 1.3
	await _wait(1.0)
	await _snap("hammer_due")
	for i in 7:
		await _wait(0.1)
		await _snap("hammer")


func _lever() -> void:
	_aim(Vector3(0, 1.6, -1.2), 23.0)
	var puller := _animal(1, Vector3(-6.55, 2.52, -3.5), PI)
	_animal(3, Vector3(5.8, 2.52, -1.6))
	_animal(7, Vector3(2.75, 1.12, 0.9))
	arena.levers[0].struck(puller, &"kick", 8.0, arena.levers[0].global_position + Vector3.UP, Vector3.BACK)
	await _wait(0.25)
	await _snap("bellows")
	await _wait(1.25)
	await _snap("far_side")


func _late() -> void:
	_aim(Vector3(0, 1.6, -1.2), 23.0)
	_animal(0, Vector3(1.5, 1.12, 2.0))
	for when: float in [31.0, 44.0, 64.0, 82.0]:
		arena.map.clock = when
		await _wait(1.2)
		await _snap("late%d" % int(when))


func _cost() -> void:
	_aim(Vector3(0, 1.2, -1.2), 23.0)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for grate: RefCounted in arena.grates.all:
		arena.grates.light(grate, 0.6)
	await _wait(0.8)
	var look: Node = arena.look
	var env: Environment = look.environment
	print("arena alone, high, 1080p: gpu %.2f ms" % await _time(90))
	var parts := {
		ssao = func(on: bool) -> void: env.ssao_enabled = on,
		glow = func(on: bool) -> void: env.glow_enabled = on,
		shadow = func(on: bool) -> void: look.sun.shadow_enabled = on,
		lava = func(on: bool) -> void: look._lava.visible = on,
		lava_lights = func(on: bool) -> void: for l: Light3D in look._lava_lights: l.visible = on,
		floors = func(on: bool) -> void: for id: StringName in arena.stones: arena.stones[id].visible = on,
		cavern = func(on: bool) -> void: look.get_node("cavern").visible = on,
		msaa = func(on: bool) -> void: root.msaa_3d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED,
	}
	for key: String in parts:
		var saved := PackedFloat32Array()
		for lap in 3:
			parts[key].call(true)
			var with := await _time(16)
			parts[key].call(false)
			saved.append(with - await _time(16))
		parts[key].call(true)
		saved.sort()
		print("%-12s %5.2f ms" % [key, saved[1]])


func _time(frames: int) -> float:
	for i in 3:
		await process_frame
	var list := PackedFloat32Array()
	for i in frames:
		await process_frame
		list.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	list.sort()
	return list[frames / 3]
