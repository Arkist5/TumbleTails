class_name Worn
extends RefCounted
## One piece of clothing on one animal. Its parts ride the head or chest bone; soft parts trail
## behind on two loose points, wings flap, and anything that turns, turns.

const JUMPED := 1.5
## Pieces with a node that is drawn see-through.
const GLAZED: Array[StringName] = [&"bubble", &"snowdome"]

var id: StringName
var meshes: Array[MeshInstance3D] = []

var _skeleton: Skeleton3D
var _bone := -1
var _place := Transform3D.IDENTITY
var _holders: Array[Node3D] = []
var _swinging: Array[MeshInstance3D] = []
var _wings: Array[Node3D] = []
var _spinner: Node3D
var _flame: Node3D
var _kit: Dictionary
var _tail := 0.0
var _root := Vector3.ZERO
var _tip := Vector3.ZERO
var _mid_at := Vector3.INF
var _end_at := Vector3.ZERO
var _mid_speed := Vector3.ZERO
var _end_speed := Vector3.ZERO
var _was := Vector3.INF
var _quick := 0.0
# Out of step with the others, without touching the dice a fight with a fixed seed uses.
var _time := float(get_instance_id() % 89) * 0.1
var _turned := 0.0


func _init(skin: AnimalSkin, piece: StringName) -> void:
	id = piece
	_kit = Wardrobe.PIECES[id]
	_skeleton = skin.skeleton
	_tail = Wardrobe.TAIL[skin.animal]
	var model: Node3D = Wardrobe.scene(id).instantiate()
	var by_anchor := {}
	for part in model.get_children():
		var words := String(part.name).split("-at-")
		var anchor := words[1] if words.size() > 1 else "skull"
		if not by_anchor.has(anchor):
			by_anchor[anchor] = _hold(skin.animal, anchor)
		model.remove_child(part)
		part.owner = null
		(by_anchor[anchor] as Node3D).add_child(part)
		_take(part as MeshInstance3D, words[0])
	model.free()
	if _kit.has("tip"):
		_root = _kit.tip[0]
		_tip = _kit.tip[1]
		for mesh in _swinging:
			mesh.set_instance_shader_parameter(&"hang", _tip - _root)


func _hold(animal: int, anchor: String) -> Node3D:
	var bone := &"chest" if anchor in ["neck", "back"] else &"head"
	var follow := BoneAttachment3D.new()
	follow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_skeleton.add_child(follow)
	follow.bone_name = bone
	_holders.append(follow)
	var index := _skeleton.find_bone(bone)
	var spot := _skeleton.get_bone_global_rest(index).affine_inverse() * Wardrobe.place(animal, anchor, id)
	if _bone < 0:
		_bone = index
		_place = spot
	var hook := Node3D.new()
	hook.transform = spot
	follow.add_child(hook)
	return hook


func _take(mesh: MeshInstance3D, part: String) -> void:
	meshes.append(mesh)
	mesh.material_override = Wardrobe.glass() if part == "glass" and id in GLAZED else Wardrobe.cloth()
	match part:
		"glass" when id in GLAZED:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"wing_L", "wing_R":
			_wings.append(mesh)
		"spin":
			_spinner = mesh
		"flame":
			_flame = mesh
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _kit.has("tip"):
		_swinging.append(mesh)
		mesh.extra_cull_margin = 0.4


func remove() -> void:
	for holder in _holders:
		holder.queue_free()


func show(seen: bool) -> void:
	if not _holders[0].visible and seen:
		settle()
	for holder in _holders:
		holder.visible = seen


func settle() -> void:
	_mid_at = Vector3.INF
	_was = Vector3.INF


func move(delta: float) -> void:
	if delta <= 0.0 or not _skeleton.is_inside_tree():
		return
	_time += delta
	var home := _skeleton.global_transform * _skeleton.get_bone_global_pose(_bone) * _place
	if _was == Vector3.INF or _was.distance_to(home.origin) > JUMPED:
		_was = home.origin
	var speed := (home.origin - _was) / delta
	_was = home.origin
	_quick = lerpf(_quick, clampf(speed.length() / 5.0, 0.0, 1.0), 1.0 - exp(-delta * 7.0))
	if not _swinging.is_empty():
		_swing(home, minf(delta, 0.05))
	if _wings:
		var beat: Array = _kit.flap
		_turned += delta * beat[0] * (1.0 + 1.4 * _quick)
		var open: float = beat[2] + sin(_turned) * beat[1] * (0.75 + 0.35 * _quick)
		_wings[0].rotation.y = open
		_wings[1].rotation.y = -open
	if _spinner:
		var turn: Array = _kit.spin
		_turned = fposmod(_turned + delta * turn[1] * (1.0 + turn[2] * 3.0 * _quick), TAU)
		_spinner.basis = Basis(turn[0], _turned)
	if _flame:
		var up := clampf(speed.y * 0.10, 0.0, 0.8)
		var size := 0.55 + 0.45 * _quick + up + sin(_time * 31.0) * 0.07 + sin(_time * 19.0) * 0.06
		_flame.scale = Vector3(0.9 + 0.1 * size, size, 0.9 + 0.1 * size)


func _swing(home: Transform3D, delta: float) -> void:
	var cape: bool = _kit.get("cape", false)
	var rest_end := _tip
	if cape:
		rest_end += Vector3(0, _tail * 0.66, -_tail)
	var rest_mid := _root.lerp(rest_end, 0.5)
	if _mid_at == Vector3.INF or _mid_at.distance_to(home * rest_mid) > JUMPED:
		_mid_at = home * rest_mid
		_end_at = home * rest_end
		_mid_speed = Vector3.ZERO
		_end_speed = Vector3.ZERO
	var numbers: Array = [30.0, 5.0, 0.55, 0.0] if cape else _kit.soft
	var steps := clampi(ceili(delta * 60.0 - 0.01), 1, 3)
	var dt := delta / steps
	var size := (rest_end - _root).length()
	var middle := rest_mid
	var end := rest_end
	for step in steps:
		var down: Vector3 = Vector3.DOWN * (4.0 if cape else numbers[3] * numbers[0] * 9.0)
		var wind := Vector3.ZERO
		if cape:
			# A cape is never quite still, and streams out behind a sprint.
			wind = home.basis.z * -(0.5 + sin(_time * 2.3) * 0.5) * (0.6 + 5.0 * _quick)
		var slow: float = 1.0 / (1.0 + numbers[1] * dt)
		_mid_speed = (_mid_speed + ((home * rest_mid - _mid_at) * numbers[0] * 1.6 + down + wind) * dt) * slow
		_mid_at += _mid_speed.limit_length(14.0) * dt
		_end_speed = (_end_speed + ((home * rest_end - _end_at) * numbers[0] + (_mid_at - home * rest_mid) * numbers[0] * 0.5 + down + wind * 1.5) * dt) * slow
		_end_at += _end_speed.limit_length(14.0) * dt
	# Back in the piece's own space, keep its length and stay outside the body.
	var back := home.affine_inverse()
	middle = back * _mid_at
	end = back * _end_at
	if cape:
		middle.z = minf(middle.z, -0.285)
		end.z = minf(end.z, -0.33 - _tail * 0.75)
		middle.y = minf(middle.y, 0.02)
	middle = rest_mid + (middle - rest_mid).limit_length(numbers[2] * 0.6)
	end = rest_end + (end - rest_end).limit_length(numbers[2])
	middle = _root + (middle - _root).normalized() * size * 0.5
	end = middle + (end - middle).normalized() * size * 0.5
	_mid_at = home * middle
	_end_at = home * end
	var bend_mid := middle - _root.lerp(_tip, 0.5)
	var bend_end := end - _tip
	for mesh in _swinging:
		mesh.set_instance_shader_parameter(&"bend_mid", bend_mid)
		mesh.set_instance_shader_parameter(&"bend_end", bend_end)
