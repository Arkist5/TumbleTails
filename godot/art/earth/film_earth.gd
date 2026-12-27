extends SceneTree
## Stills of Rumblestone Rise without a match: each pattern, a wave, a rumble and the rim going.
## godot --path godot --resolution 1920x1080 -s art/earth/film_earth.gd -- [patterns] [wave] [rumble] [fall] [sheep]
## Pictures land in shots/earth_look/.

const OUT := "res://shots/earth_look"
var _level: Node3D
var _camera := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var world := Node3D.new()
	root.add_child(world)
	_level = (load("res://levels/earth/earth.tscn") as PackedScene).instantiate()
	world.add_child(_level)
	_level.look.set_quality(2)
	_camera.fov = 36.0
	_camera.far = 400.0
	root.add_child(_camera)
	_view(27.0)
	_camera.make_current()
	var args := OS.get_cmdline_user_args()
	if args.has("sheep"):
		_camera.look_at_from_position(Vector3(-8, 2.6, 11), Vector3(-16.6, 0.82, 26.2))
		_level.begin_round()
		_level.map.clock = _level.map.data.rumbles[0] - 3.55
		for index in 8:
			await _wait(0.26)
			await _snap("sheep%d" % index)
		quit()
		return
	_level.running = true
	_level.map.clock = 0.0
	await _wait(5.2)
	if args.is_empty() or args.has("patterns"):
		for index in 4:
			if index:
				_level.rumble(index)
				await _wait(3.4)
			await _snap("pattern%d" % index)
		_level.reset()
	if args.is_empty() or args.has("wave"):
		_view(17.0)
		_level.begin_round()
		await _wait(0.2)
		_level.waves.runes[_level.map.by_cell[Vector2i.ZERO]] = 0.0
		_level.waves.stomp(_level.columns[_level.map.by_cell[Vector2i.ZERO]].position, null)
		for index in 9:
			await _wait(0.24)
			await _snap("wave%d" % index)
	if args.is_empty() or args.has("rumble"):
		_view(27.0)
		_level.begin_round()
		_level.map.clock = 19.5
		for index in 5:
			await _wait(1.1)
			await _snap("rumble%d" % index)
	if args.is_empty() or args.has("fall"):
		_level.begin_round()
		_level._next_rumble = 9
		_level.map.clock = 32.0
		for index in 6:
			await _wait(0.5)
			await _snap("fall%d" % index)
		for column in _level.columns:
			if _level.map.surfaces[column.index].fall < 72.0:
				column.fall()
		await _wait(2.4)
		await _snap("late")
	quit()


func _view(far: float) -> void:
	var way := Basis(Vector3.RIGHT, deg_to_rad(-31.0))
	_camera.transform = Transform3D(way, Vector3(0, 1.3, -0.8) + way.z * far)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [OUT, label], 0.9)
