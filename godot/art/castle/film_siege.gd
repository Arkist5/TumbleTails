extends SceneTree
## Inspect the toys with the actual castle light and scenery, without starting a match.
## godot --path godot --resolution 1920x1080 --fixed-fps 60 -s art/castle/film_siege.gd -- out=res://shots/siege [detail=0] [only=pin,cannon,follow_pin,follow_cannon]

const ART := "res://modes/castle/siege_look.gd"
const LOADED := Vector4(1, 0, 0, 0)
const EMPTY := Vector4(0, 0, 0, 0)
const TENSE := Vector4(1, 1, 0, 0)
const IMPACT := Vector4(0, 0, 0, 1)
const PIN := Vector3(5.8, 0, -4.9)
const GUN := Vector3(8, 0, 3.35)
const FACE := Vector3(0, 0.60, 0)
const BAG := Vector3(0, 0.87, 0.10)
const PIVOT := Vector3(0, 1.35, 0)

## Toy, eye, target, vertical field of view and pose. The follow views use a 9 m
## boom x 1.12, 22 degree pitch, then crop to a half-width seat at the same scale.
const TAKES := {
	"pin": [0, Vector3(2.15, 1.68, 3.70), FACE, 24.0, LOADED],
	"pin_front": [0, Vector3(0.0, 1.03, 4.15), FACE, 23.0, LOADED],
	"pin_wheel": [0, Vector3(3.14, 1.29, 1.08), FACE, 36.0, LOADED],
	"pin_roll": [0, Vector3(2.15, 1.68, 3.70), FACE, 24.0, Vector4(0, 0, 0.52, 0)],
	"pin_impact": [0, Vector3(2.15, 1.68, 3.70), FACE, 24.0, IMPACT],
	"pin_red": [2, Vector3(-1.35, 2.24, -3.36), FACE, 27.0, TENSE],
	"cannon": [1, Vector3(-2.66, 2.24, 3.95), BAG, 31.0, LOADED],
	"nozzle": [1, Vector3(0.08, 1.37, 3.91), BAG, 34.0, LOADED],
	"nozzle_empty": [1, Vector3(0.08, 1.37, 3.91), BAG, 34.0, EMPTY],
	"breech": [1, Vector3(3.46, 1.85, -2.52), BAG, 35.0, LOADED],
	"draw": [1, Vector3(3.46, 1.85, -2.52), BAG, 35.0, TENSE],
	"kick": [1, Vector3(3.46, 1.85, -2.52), BAG, 35.0, IMPACT],
	"empty": [1, Vector3(3.46, 1.85, -2.52), BAG, 35.0, EMPTY],
	"cannon_blue": [3, Vector3(2.63, 2.04, 3.98), BAG, 31.0, LOADED],
	"cream": [4, Vector3(0.65, 1.88, 2.67), FACE, 42.0, LOADED],
	"swirl": [4, Vector3(-1.78, 1.34, 1.88), FACE, 41.0, LOADED],
	"follow_cream": [4, Vector3(0.56, 5.13, 9.31), PIVOT, 50.0, LOADED],
	"follow_pin": [0, Vector3(-4.95, 5.13, -7.93), PIVOT, 50.0, LOADED],
	"follow_pin_empty": [0, Vector3(-4.95, 5.13, -7.93), PIVOT, 50.0, EMPTY],
	"follow_cannon": [1, Vector3(5.93, 5.13, -7.22), PIVOT, 50.0, LOADED],
	"follow_cannon_empty": [1, Vector3(5.93, 5.13, -7.22), PIVOT, 50.0, EMPTY],
	"follow_nozzle": [1, Vector3(0.56, 5.13, 9.31), PIVOT, 50.0, LOADED],
	"follow_nozzle_empty": [1, Vector3(0.56, 5.13, 9.31), PIVOT, 50.0, EMPTY],
}

var _ok := true


func _initialize() -> void:
	_run.call_deferred()


func _toy(kind: StringName, side: int, at: Vector3, heading: float, parent: Node) -> Node3D:
	var toy: Node3D = load(ART).new()
	toy.position = at
	toy.rotation.y = heading
	parent.add_child(toy)
	toy.setup(kind, side)
	var pieces := toy.find_children("*", "MeshInstance3D", true, false)
	var expected := 1 if kind == &"puff" or kind == &"splat" else 5
	if pieces.size() != expected:
		push_error("%s has %d of %d meshes" % [kind, pieces.size(), expected])
		_ok = false
	for piece: MeshInstance3D in pieces:
		if not piece.mesh or not piece.material_override:
			push_error("Incomplete siege piece " + String(piece.name))
			_ok = false
	return toy


func _run() -> void:
	var args := {out = "res://shots/siege", detail = "2", only = ""}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var folder := ProjectSettings.globalize_path(args.out)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create " + folder)
		quit(1)
		return
	var only := String(args.only).split(",", false)
	seed(12626)
	var camera := Camera3D.new()
	camera.near = 0.15
	camera.far = 400.0
	root.add_child(camera)
	# Load after the autoloads. Only the visuals are needed, even when the mode has its own toys.
	var look: Node3D = load("res://modes/castle/castle_look.gd").new()
	root.add_child(look)
	look.setup(load("res://modes/castle/castle_arena.gd").load_art())
	call_group(&"quality", &"set_quality", clampi(int(args.detail), 0, 2))
	var toys: Array[Node3D] = []
	for side in 2:
		var turn := 1.0 if side == 0 else -1.0
		toys.append(_toy(&"pin", side, PIN * Vector3(turn, 1, 1), PI * 0.5 * turn, root))
		var spot := GUN * Vector3(turn, 1, 1)
		toys.append(_toy(&"cannon", 1 - side, spot, atan2(-spot.x, -spot.z), root))
	var icing := Node3D.new()
	icing.position = Vector3(9, 0, -2.91)
	root.add_child(icing)
	_toy(&"puff", 1, Vector3(-0.53, 0.82, 0), 2.22, icing)
	_toy(&"splat", 1, Vector3(0.37, 0, -0.11), 0.37, icing)
	toys.append(icing)
	for i in 8:
		await process_frame
	var saved := 0
	for label: String in TAKES:
		if not only.is_empty() and not only.has(label):
			continue
		var take: Array = TAKES[label]
		var toy := toys[take[0]]
		for other in toys:
			other.visible = other == toy
		if toy != icing:
			var state: Vector4 = take[4]
			toy.pose(state.x, state.y, state.z, state.w)
		camera.look_at_from_position(toy.to_global(take[1]), toy.to_global(take[2]))
		camera.fov = take[3]
		camera.reset_physics_interpolation()
		toy.reset_physics_interpolation()
		for i in 4:
			await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		if label.begins_with("follow_"):
			var size := shot.get_size()
			shot = shot.get_region(Rect2i(size.x >> 2, 0, size.x >> 1, size.y))
		if shot.save_jpg(folder.path_join("siege_" + label + ".jpg"), 0.96) == OK:
			saved += 1
		else:
			push_error("Cannot save " + label)
			_ok = false
	print("Saved %d siege views in %s" % [saved, folder])
	quit(0 if _ok and saved > 0 else 1)
