extends SceneTree
## Compare the closed slice, impacts, open route and the six smaller walls on each castle.
## godot --path godot --resolution 1920x1080 --fixed-fps 60 -s art/castle/film_breach.gd -- out=res://shots/breach [detail=0] [side=1] [only=sealed,open]

const FRONT := [Vector3(5.4, 3.35, -4.925), Vector3(13.2, 1.8, -4.925), 42.0]
const APPROACH := [Vector3(1.8, 6.5, 0.3), Vector3(15.4, 2.5, -1.5), 45.0]
const TOWER := [Vector3(22.8, 5.6, -2.0), Vector3(17.3, 4.9, -8.1), 33.0]
const CORNER := [Vector3(8.8, 5.7, 1.15), Vector3(14.55, 2.05, -4.37), 43.0]
const NORTH := [Vector3(10.1, 6.35, -12.65), Vector3(14.45, 2.15, -5.05), 42.0]
const INSIDE := [Vector3(20.3, 8.5, -4.9), Vector3(14.5, 2.18, -4.9), 45.0]
const RIM := [Vector3(22.5, 7.1, 1.8), Vector3(24.6, 3.56, 8.45), 37.0]
const WIDE := [Vector3(10.0, 20.0, 20.0), Vector3(21.0, 3.0, -0.45), 43.0]

var _camera := Camera3D.new()
var _out: String
var _only: PackedStringArray
var _saved := 0
var _ok := true


func _initialize() -> void:
	_film.call_deferred()


func _film() -> void:
	var args := {out = "res://shots/breach", detail = "2", side = "-1", only = ""}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_out = ProjectSettings.globalize_path(args.out)
	_only = String(args.only).split(",", false)
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("Cannot create " + _out)
		quit(1)
		return
	seed(12626)
	_camera.near = 0.2
	_camera.far = 400.0
	root.add_child(_camera)
	# Load after autoloads. This can also exercise the art on its own before the arena uses it.
	var arena: Node = load("res://modes/castle/castle.tscn").instantiate()
	var script := load("res://modes/castle/battlement_look.gd") as GDScript
	if not arena or not arena.has_method(&"begin_round") or not script or not script.can_instantiate():
		push_error("Cannot load castle and battlements")
		quit(1)
		return
	root.add_child(arena)
	arena.begin_round()
	var looks: Array[Node] = [null, null]
	for node: Node in arena.find_children("*", "Node3D", true, false):
		if node.get_script() == script:
			_check(looks[node.side] == null, "Duplicate castle walls")
			looks[node.side] = node
	var art: Dictionary
	for side in 2:
		if not looks[side]:
			if art.is_empty():
				var arena_script: GDScript = arena.get_script()
				art = arena_script.load_art()
			if not art.has("battlement%d_0" % side):
				push_error("Missing breakable walls. Reimport castles.glb first.")
				quit(1)
				return
			looks[side] = script.new()
			arena.add_child(looks[side])
			looks[side].setup(art, side)
	call_group(&"quality", &"set_quality", clampi(int(args.detail), 0, 2))
	for tick in 12:
		await process_frame
	for side in 2:
		if int(args.side) < 0 or int(args.side) == side:
			await _exercise(looks[side], side, arena.look)
	arena.end_round()
	arena.queue_free()
	await process_frame
	await process_frame
	print("Saved %d breach views in %s. Reset and collapse checks passed: %s" % [_saved, _out, _ok])
	quit(0 if _ok and _saved > 0 else 1)


func _exercise(look: Node, side: int, scenery: Node) -> void:
	var hit := Vector3(-12.5 if side == 0 else 12.5, 1.56, -4.92)
	var parts: Array[MeshInstance3D] = []
	for index in 7:
		var key := "battlement%d_%d" % [side, index]
		var body := look.get_node_or_null(NodePath(key)) as MeshInstance3D
		if not body or not body.mesh:
			_check(false, "Missing " + key)
			return
		parts.append(body)
	look.reset()
	await _shot(side, "approach", APPROACH)
	await _shot(side, "tower", TOWER)
	await _shot(side, "sealed", FRONT)
	await _shot(side, "corner", CORNER)
	await _shot(side, "north", NORTH)
	await _shot(side, "home", INSIDE)
	look.hurt(0, 0.67, hit)
	await _shot(side, "hit", FRONT, 3)
	look.hurt(0, 0.23, hit)
	await _shot(side, "damaged", FRONT, 20)
	_check(parts[0].material_overlay != null, "Damage missing after the jolt")
	look.warn(0, 0.88)
	await _shot(side, "warn", CORNER, 6)
	look.break_off(0, hit)
	look.break_off(0, hit)
	look.hurt(0, 0.1, hit)
	_check(not parts[0].visible, "A repeated hit restored the wall")
	await _shot(side, "burst", CORNER, 4)
	_check(_flying(look) > 0, "Missing flying pieces")
	await _shot(side, "flight", CORNER, 10)
	await _shot(side, "settle", NORTH, 12)
	await _shot(side, "open", FRONT, 35)
	await _shot(side, "path", CORNER)
	await _shot(side, "down", INSIDE)
	await _shot(side, "walls", WIDE)
	for index in range(1, 7):
		_check(parts[index].visible, "The breach removed another wall")
		look.warn(index, 0.37)
		look.warn(index, 0.0)
		_check(parts[index].material_overlay == null, "Cancelled warning stayed visible")
		look.warn(index, 0.88)
	scenery.set_finale(1.0)
	await _shot(side, "rim", RIM, 6)
	await _shot(side, "rumble", WIDE)
	for index in range(1, 7):
		look.break_off(index, parts[index].get_aabb().get_center())
	await _shot(side, "collapse", WIDE, 8)
	_check(_flying(look) > 0, "Missing wall collapse")
	await _shot(side, "clear", WIDE, 44)
	for part in parts:
		_check(not part.visible, "A broken piece stayed visible")
	_check_clean(look)
	# Reset during a burst too. No leftover crumbs or cracks should enter the next round.
	look.reset()
	look.break_off(0, hit)
	await process_frame
	await process_frame
	look.reset()
	scenery.set_finale(0.0)
	await _shot(side, "reset", WIDE)
	for part in parts:
		_check(part.visible and part.position == Vector3.ZERO and part.material_overlay == null, "Incomplete reset")
	_check_clean(look)


func _flying(look: Node) -> int:
	var count := 0
	for view: MultiMeshInstance3D in look.find_children("*", "MultiMeshInstance3D", true, false):
		_check(view.multimesh.visible_instance_count <= view.multimesh.instance_count, "Exceeded crumb budget")
		count += view.multimesh.visible_instance_count
	return count


func _check_clean(look: Node) -> void:
	_check(_flying(look) == 0, "Crumbs remained in the air")
	_check(not look.is_processing(), "Wall effects still active")


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_ok = false


func _shot(side: int, label: String, view: Array, ticks := 2) -> void:
	var mirror := Vector3(-1 if side == 0 else 1, 1, 1)
	_camera.look_at_from_position(view[0] * mirror, view[1] * mirror)
	_camera.fov = view[2]
	_camera.reset_physics_interpolation()
	for tick in ticks:
		await RenderingServer.frame_post_draw
	if not _only.is_empty() and not _only.has(label):
		return
	var path := _out.path_join("castle_%d_%s.jpg" % [side, label])
	var result := root.get_texture().get_image().save_jpg(path, 0.96)
	if result == OK:
		_saved += 1
	else:
		_check(false, "Cannot save " + path)
