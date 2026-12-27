extends SceneTree
## Live chest positions are shared between views, even without a root camera.
## godot --headless --fixed-fps 60 --path godot -s tests/boss_sight.gd
## tests/film/boss_sight.gd checks the resulting pixels in two simultaneous cameras.

var arena: Node3D
var rig: Node3D
var cast: Array[Node3D] = []
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _build(count: int) -> void:
	seed(261226)
	arena = load("res://modes/boss/boss_arena.gd").new()
	root.add_child(arena)
	rig = arena.boss.rig
	rig.stand(Vector3.ZERO, 0.0)
	for seat in count:
		var actor: Node3D = load("res://fighter/fighter.gd").new()
		actor.seat = seat
		actor.animal = seat
		actor.is_bot = seat >= 2
		root.add_child(actor)
		actor.spawn(Vector3(seat - 2.5, 0.05, 3.0), PI)
		cast.append(actor)


func _run() -> void:
	_build(6)
	_check(not root.get_camera_3d(), "no root camera")
	_targets([0, 1, 2, 3, 4, 5], "full team")
	var view := Camera3D.new()
	root.add_child(view)
	view.global_position = cast[0].center()
	_targets([0, 1, 2, 3, 4, 5], "camera on a chest plane")
	cast[0].fall_out()
	cast[0].skin.show() # State alone must exclude an eliminated seat.
	cast[1].state = load("res://fighter/fighter.gd").State.KNOCKED_OUT
	cast[2].hide()
	cast[3].skin.hide()
	cast[4].free()
	_targets([1, 5], "a knockout stays visible, gone or hidden animals leave no holes")
	cast[0].spawn(Vector3(0, 0, -3), 0.0)
	cast[5].spawn(Vector3(4, 0, 1), PI)
	_targets([0, 1, 5], "return and move")
	for seat in [0, 1, 5]:
		cast[seat].hide()
	_targets([], "empty team")
	print("boss_sight ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _targets(seats: Array, label: String) -> void:
	arena._process(1.0 / 60.0)
	var expected := PackedVector4Array()
	for seat: int in seats:
		var at: Vector3 = cast[seat].center()
		expected.append(Vector4(at.x, at.y, at.z, 1.0))
	while expected.size() < 6:
		expected.append(Vector4.ZERO)
	_check(rig._holes == expected, label)
	_check(not rig._woven.is_empty(), "boss has materials")
	for paint: ShaderMaterial in rig._woven:
		if paint.get_shader_parameter(&"holes") != expected:
			_check(false, label + " on " + paint.shader.resource_path)
			break


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("boss sight: " + label)
