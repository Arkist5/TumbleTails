extends SceneTree
## Compare what each person actually sees. Captures include live HUD, entrances,
## falls and the cloud game. The optional metric row is computed on the final
## camera per seat, never a camera hidden underneath a SubViewport.
## godot --path godot --resolution 1920x1080 --fixed-fps 60 -s tests/film/seats.gd -- out=res://shots/seats only=ruins,crown,tick,stadium,boss,castle [solo] [shared] [seconds=7] [spin] [cloud] [detail=0]
## Omit out= for a headless pass.

var _kit: RefCounted
var _main: Node
var _args := {seconds = "7", only = "ruins,earth,wind,fire,water,gravity,stadium,boss,castle", detail = "2"}
var _out := ""
var _name := ""
var _people := 2
var _stats := {}
var _body := PhysicsShapeQueryParameters3D.new()
var _last := {}
var _seen := {}
var _take := -1
var _pane: GDScript
var _screens: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		_args[word.get_slice("=", 0)] = word.get_slice("=", 1)
	_out = _args.get("out", "")
	if _out and DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out)) != OK:
		push_error("Cannot write " + _out)
		quit(1)
		return
	if _args.has("solo"):
		_people = 1
	_kit = load((get_script() as Script).resource_path.get_base_dir().path_join("../front_kit.gd")).new(self, "seats")
	await _kit.open_game()
	_main = _kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var settings: GDScript = load("res://front/app/settings.gd")
	settings.lineup.camera = 1 if _args.has("shared") else 0
	settings.values.auto = false
	settings.values.quality = int(_args.detail)
	var shape := SphereShape3D.new()
	shape.radius = 0.15
	_body.shape = shape
	_body.collision_mask = 1
	_pane = load("res://front/camera/pane.gd")
	for place: String in _args.only.split(","):
		await _try_place(place)
	await _kit.finish()


func _try_place(place: String) -> void:
	seed(20261226)
	var options := {mode = &"stand", wins = 3, arena = 0, level = 1, teams = false}
	match place:
		"castle", "boss", "tick", "crown":
			options.mode = StringName(place)
		"stadium":
			options.mode = &"ball"
		_:
			options.arena = load("res://front/match/match_setup.gd").level_named(StringName(place))
	_name = place
	_last.clear()
	_seen.clear()
	_stats = {looks = 0, out = 0, blocked = 0, inside = 0, close = 0, near = 0, present = 0, seat = 0, max_yaw = 0.0, max_move = 0.0, tall = [], turns = [], speeds = [], sample = {}}
	var seats := [7, 3].slice(0, _people)
	var bots := [0, 1, 4, 6, 9, 11].slice(0, 4 if place == "boss" else 6)
	_take = 0
	if _out:
		process_frame.connect(_intro)
	var started: bool = await _kit.fight(seats, bots, options, not _args.has("spin"))
	if _out:
		process_frame.disconnect(_intro)
	if not started:
		_kit.check(false, "%s failed to reach play" % place)
		return
	var game: Node = _main.game
	var solver: RefCounted
	if _args.has("limbs"):
		solver = load("res://tests/film/limb_check.gd").new()
		solver.open(game)
	if _args.has("spin"):
		_kit.axis(JOY_AXIS_RIGHT_X, 0.8)
		if _people == 2:
			_kit.axis(JOY_AXIS_RIGHT_X, -0.8, 1)
	for tick in roundi(float(_args.seconds) * 60.0):
		await process_frame
		if solver:
			solver.frame = tick
		if not is_instance_valid(game) or game.phase == 5:
			break
		if game.phase != 3:
			_last.clear()
			continue
		if tick == 74 and _args.has("cloud"):
			game.fighters[0].fall_out()
		if tick == 228 and _args.has("cloud") and _people == 2:
			game.fighters[1].fall_out()
		for seat in _people:
			_measure(seat, tick)
		if _out and (tick in [2, 42, 91, 147, 209, 262, 311, 394, 472, 560] or _args.has("spin") and tick % 18 == 0):
			await _frame("play_%04d" % tick)
	if solver:
		solver.close()
	_report()
	for seat in _people:
		_kit.axis(JOY_AXIS_RIGHT_X, 0.0, seat)
	_main.go(&"home")
	_kit.check(await _kit.until(func() -> bool: return _main.game == null and not _main.wipe.busy, 6.0), "%s closed" % place)


func _intro() -> void:
	if _main.game == null or _main.game.phase != 2:
		return
	_take += 1
	if _take in [8, 44, 93]:
		_frame("count_%03d" % _take)


func _frame(label: String) -> void:
	var name := _name + "_" + label
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var error := img.save_jpg(_out.path_join(name + ".jpg"), 0.94)
	if error != OK:
		push_error("capture " + name + " failed " + str(error))
	_screens.append(name)


func _measure(seat: int, tick: int) -> void:
	var game: Node = _main.game
	var me: Node3D = game.fighters[seat]
	var pane: RefCounted = _pane.of_seat(seat)
	var eye: Camera3D = pane.camera if pane else _main.view
	if game.fallen.has(me) or me.center().y < game.arena.focus().position.y - 1.1:
		_last.erase(seat)
		return
	var rig: Camera3D = game.eyes.get(seat, eye)
	if float(rig.get("_aiming") if "_aiming" in rig else 0.0) > 0.0 or ("_glide" in rig and rig._glide < 1.0):
		_last.erase(seat)
		return
	_stats.looks += 1
	if pane:
		_stats.seat += 1
	var point: Vector3 = me.center() + Vector3.UP * 0.3
	var screen := eye.get_viewport().get_visible_rect().size
	var pos := eye.unproject_position(point)
	if eye.is_position_behind(point) or not Rect2(screen * 0.025, screen * 0.95).has_point(pos):
		_issue("out", tick, seat)
	var tall := absf(eye.unproject_position(point + Vector3.UP * 0.5).y - eye.unproject_position(point - Vector3.UP * 1.1).y)
	_stats.tall.append(tall)
	if eye.global_position.distance_to(point) < 5.0:
		_issue("close", tick, seat)
	var space := me.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, point, 1))
	if hit:
		_issue("blocked", tick, seat, str(hit.collider.name))
	_body.transform.origin = eye.global_position
	if not space.intersect_shape(_body, 1).is_empty():
		_issue("inside", tick, seat)
	for other: Node3D in game.fighters:
		if other == me or game.fallen.has(other) or game.allies(me, other):
			continue
		if point.distance_squared_to(other.center()) > 26.0:
			continue
		_stats.near += 1
		if eye.is_position_in_frustum(other.center()):
			_stats.present += 1
	if _last.has(seat):
		var at: Vector3 = rig._at
		var speed: float = at.distance_to(_last[seat][0]) * 60.0
		var turn: float = rad_to_deg(absf(angle_difference(_last[seat][1], rig.rotation.y))) * 60.0
		_stats.speeds.append(speed)
		_stats.turns.append(turn)
		if speed > _stats.max_move:
			_stats.max_move = speed
			_stats.sample["rush"] = "%d/P%d" % [tick, seat + 1]
		if turn > _stats.max_yaw:
			_stats.max_yaw = turn
			_stats.sample["spin"] = "%d/P%d" % [tick, seat + 1]
	_last[seat] = [rig._at, rig.rotation.y]


func _issue(what: String, tick: int, seat: int, note := "") -> void:
	_stats[what] += 1
	if _stats[what] <= 2 or _stats[what] % 30 == 0:
		var tag := "%d/P%d " % [tick, seat + 1] + note
		_stats.sample[what] = tag
		if _out and not _seen.has(what):
			_seen[what] = true
			_frame(what + "_%04d" % tick)


func _report() -> void:
	for key in ["speeds", "turns", "tall"]:
		var data: Array = _stats[key]
		if not data.is_empty():
			data.sort()
			for fraction in [10, 50, 95, 99]:
				_stats[key + str(fraction)] = snappedf(data[mini(data.size() * fraction / 100, data.size() - 1)], 0.1)
		_stats.erase(key)
	print("SEATS ", _name, " ", JSON.stringify(_stats))
