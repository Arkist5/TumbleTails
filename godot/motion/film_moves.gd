extends SceneTree
## Films scripted moves as contact sheets: rows are front, side and game camera, columns are moments in time.
## godot --path godot --resolution 320x180 --fixed-fps 60 -s motion/film_moves.gd -- run punch out=shots/motion cols=16
## `all` films every turn. `side` films the side view only, larger. `game` the game camera only, `animal=8` who plays,
## `each` one sheet per turn with a row for every animal, `real` leaves the coloured paws and nose off.

const VIEWS := [
	{at = Vector3(0.0, 0.95, 5.2), look = Vector3(0, 0.8, 0), fov = 26.0},
	{at = Vector3(-5.2, 0.95, 0.0), look = Vector3(0, 0.8, 0), fov = 26.0},
	{at = Vector3(3.4, 6.6, 5.6), look = Vector3(0, 0.7, 0), fov = 17.0},
]

## Loaded late: autoloads do not exist yet when this script compiles.
var _stage: Node3D
var _eyes: Array[Camera3D] = []
var _rooms: Array[SubViewport] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var turns: Array[String] = []
	var out := "shots/motion"
	var cols := 16
	var size := 200
	var views := VIEWS.duplicate()
	var animals: Array[int] = [0]
	var real := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.substr(4)
		elif arg.begins_with("cols="):
			cols = arg.substr(5).to_int()
		elif arg == "side":
			views = [VIEWS[1]]
			size = 380
		elif arg == "game":
			views = [{at = VIEWS[2].at, look = VIEWS[2].look, fov = 19.0}]
			size = 380
		elif arg == "front":
			views = [VIEWS[0]]
			size = 380
		elif arg.begins_with("size="):
			size = arg.substr(5).to_int()
		elif arg.begins_with("animal="):
			animals = [arg.substr(7).to_int()]
		elif arg == "each":
			animals.assign(range(12))
			views = [{at = Vector3(1.9, 1.7, 5.4), look = Vector3(0, 0.8, 0), fov = 26.0}]
		elif arg == "real":
			real = true
		elif arg == "all":
			turns = load("res://motion/scenes.gd").names()
		else:
			turns.append(arg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	var stage: GDScript = load("res://motion/stage.gd")
	if not stage.can_instantiate():
		quit(1)
		return
	_stage = stage.new()
	for i in views.size():
		var room := SubViewport.new()
		room.size = Vector2i(size, size)
		room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		room.msaa_3d = Viewport.MSAA_4X
		root.add_child(room)
		if i == 0:
			room.add_child(_stage)
		else:
			room.world_3d = _rooms[0].find_world_3d()
		var eye := Camera3D.new()
		eye.fov = views[i].fov
		room.add_child(eye)
		_eyes.append(eye)
		_rooms.append(room)
	for turn_name in turns:
		var rows := views.size() * ceili(cols / 8.0)
		var across := 8
		if animals.size() > 1:
			across = cols
			rows = 1
		var sheet := Image.create(size * mini(cols, across), size * rows * animals.size(), false, Image.FORMAT_RGB8)
		for line in animals.size():
			_stage.real = real
			_stage.begin(turn_name, animals[line])
			var turn: Array = _stage.turn
			for col in cols:
				# Every frame between is drawn too, so ears, tail and face move as they do in the game.
				var until := roundi((turn[2] + turn[0] * col) * 120.0)
				while _stage.ticks <= until:
					_stage.step()
					if _stage.ticks % 2 == 0 and until - _stage.ticks < 90:
						_stage.actor.show_pose()
						await process_frame
				_stage.actor.show_pose()
				for i in views.size():
					var middle: Vector3 = _stage.actor.global_position
					if turn_name in ["jump", "land", "land_heavy", "ledge", "jump_run"]:
						middle.y = maxf(middle.y * 0.8, middle.y - 0.3) if middle.y > 0 else middle.y
					_eyes[i].position = middle + views[i].at
					_eyes[i].look_at(middle + views[i].look)
				await process_frame
				await RenderingServer.frame_post_draw
				for i in views.size():
					var shot := _rooms[i].get_texture().get_image()
					shot.convert(Image.FORMAT_RGB8)
					var row: int = i + views.size() * (col / across) + rows * line
					sheet.blit_rect(shot, Rect2i(0, 0, size, size), Vector2i(size * (col % across), size * row))
		FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
		sheet.save_png("res://%s/%s%s.png" % [out, turn_name, "" if animals == [0] or animals.size() > 1 else "_%d" % animals[0]])
		print("filmed ", turn_name)
	quit()
