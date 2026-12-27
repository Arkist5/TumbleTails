extends SceneTree
## One wall and two eyes at the same spot. The holes must follow the correct
## animal, keep the opposite side intact and never touch the wall behind them.
## godot --path godot --fixed-fps 60 -s tests/film/foreground.gd -- out=res://shots/foreground

const Foreground = preload("res://front/camera/foreground.gd")
const SIZE := Vector2i(480, 540)
const SPOTS := [Vector3(-1.95, -0.15, -10.0), Vector3(1.95, -0.15, -10.0)]
var _ports: Array[SubViewport] = []
var _eyes: Array[Camera3D] = []
var _failed := 0
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
	if _out:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	root.disable_3d = true
	var wall := MeshInstance3D.new()
	var blocks := BoxMesh.new()
	blocks.size = Vector3(25.0, 25.0, 0.35)
	wall.mesh = blocks
	var cloth := ShaderMaterial.new()
	cloth.shader = Shader.new()
	cloth.shader.code = 'shader_type spatial;
render_mode unshaded;
#include "res://front/camera/foreground.gdshaderinc"
void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	ALBEDO = vec3(0.03, 0.08, 0.13);
}'
	wall.material_override = cloth
	wall.position.z = -3.7
	root.add_child(wall)
	for seat in 2:
		var marker := MeshInstance3D.new()
		marker.mesh = CapsuleMesh.new()
		var colour := StandardMaterial3D.new()
		colour.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		colour.albedo_color = Color(0.92, 0.74, 0.02) if seat == 0 else Color(1.0, 0.04, 0.23)
		marker.material_override = colour
		marker.position = SPOTS[seat]
		root.add_child(marker)
		var port := SubViewport.new()
		port.size = SIZE
		port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(port)
		var eye := Camera3D.new()
		eye.fov = 50.0
		port.add_child(eye)
		_eyes.append(eye)
		_ports.append(port)
		Foreground.mark(eye, seat)
		Foreground.hide(seat)
	await _check("dark", 0)
	Foreground.show(_eyes[0], 0, SPOTS[0])
	await _check("first", 1)
	Foreground.show(_eyes[1], 1, SPOTS[1])
	await _check("both", 3)
	_eyes[0].cull_mask = 0xfffff
	await _check("shared", 2)
	Foreground.shared(_eyes[0], true)
	await _check("together", 7)
	Foreground.shared(_eyes[0], false)
	await _check("intact", 2)
	Foreground.mark(_eyes[0], 0)
	wall.position.z = -13.0
	await _check("behind", 15)
	# The background outside each silhouette must be an intact wall.
	for seat in 2:
		var box := _ports[seat].get_texture().get_image()
		var sample := Vector2i(_eyes[seat].unproject_position(SPOTS[seat])) + Vector2i(46, 0)
		var pixel := box.get_pixelv(sample)
		if pixel.r > 0.4 or pixel.b < 0.30:
			_failed += 1
			print("FAIL missing wall behind ", seat, " ", pixel)
		Foreground.hide(seat)
	print("foreground film ", "PASS" if _failed == 0 else "FAIL")
	quit(_failed)


func _check(label: String, visible: int) -> void:
	for each in 4:
		await RenderingServer.frame_post_draw
	for seat in 2:
		var frame := _ports[seat].get_texture().get_image()
		if _out:
			frame.save_png(_out.path_join(label + str(seat) + ".png"))
		for actor in 2:
			var at := Vector2i(_eyes[seat].unproject_position(SPOTS[actor]))
			var pixels := 0
			for dx in range(-14, 15):
				for dy in range(-24, 25):
					if frame.get_pixelv(at + Vector2i(dx, dy)).r > 0.65:
						pixels += 1
			var wanted := bool(visible & (1 << (seat if actor == seat else seat + 2)))
			var ok := pixels > 1320 if wanted else pixels == 0
			print("  ", "ok" if ok else "FAIL", " ", label, " seat ", seat, " actor ", actor, " pixels ", pixels)
			if not ok:
				_failed += 1
