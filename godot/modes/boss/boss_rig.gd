class_name BossRig
extends Node3D
## Grumblegear's body: a plush walrus on a spinning top, with springs for arms and a neck. Whoever
## drives him sets goals; every part gets there on its own spring, late and a little too far.

const ART := "res://modes/boss/meshes/grumblegear.glb"
const SHADERS := "res://modes/boss/shaders/"
const NECK := Vector3(0, 3.5, 0)
const SHOULDER := Vector3(1.55, 3.0, 0.08)
const KEY := Vector3(0, 1.95, -1.42)
const REST := Vector3(2.75, 1.75, 1.15)
const SHELLS := 7
const GLOVE_MIDDLE := 0.85
# Two people and four friends. Matches the array in peek.gdshaderinc.
const SIGHT_SLOTS := 6

## lids: upper, lower, slant (minus is cross), bend. brow: height and tilt. whisk: moustache lift.
const MOODS := {
	&"calm": {lids = Vector4(0.62, -0.95, -0.05, 0.25), brow = Vector2(0.0, 0.05), mouth = 0.0, whisk = 0.0},
	&"cross": {lids = Vector4(0.36, -0.75, -0.5, 0.05), brow = Vector2(-0.1, 0.42), mouth = 0.0, whisk = 0.1},
	&"furious": {lids = Vector4(0.5, -0.7, -0.62, 0.0), brow = Vector2(-0.12, 0.6), mouth = 0.6, whisk = 0.35, heat = 1.0, pupil = 0.7},
	&"strain": {lids = Vector4(0.16, -0.34, -0.4, 0.1), brow = Vector2(-0.14, 0.45), mouth = 0.35, whisk = 0.3},
	&"smug": {lids = Vector4(0.12, -0.9, 0.12, 0.2), brow = Vector2(0.12, -0.12), mouth = 0.0, whisk = 0.22},
	&"laugh": {lids = Vector4(0.02, -0.18, 0.15, 0.55), brow = Vector2(0.14, -0.1), mouth = 1.0, whisk = 0.4},
	&"amazed": {lids = Vector4(1.3, -1.3, 0.0, 0.0), brow = Vector2(0.3, -0.2), mouth = 0.8, whisk = 0.45, pupil = 0.5},
	&"hurt": {lids = Vector4(-0.1, -0.16, -0.35, 0.0), brow = Vector2(-0.1, -0.35), mouth = 0.7, whisk = 0.5},
	&"dizzy": {lids = Vector4(1.1, -1.2, 0.0, 0.0), brow = Vector2(0.2, -0.4), mouth = 0.55, whisk = -0.3, daze = 1.0},
	&"sorry": {lids = Vector4(0.66, -1.0, 0.5, 0.15), brow = Vector2(0.12, -0.55), mouth = 0.0, whisk = -0.35},
	&"happy": {lids = Vector4(1.0, -0.42, 0.0, 0.35), brow = Vector2(0.18, -0.1), mouth = 0.7, whisk = 0.35},
}

## Goals, set from outside every tick or left alone.
var mood := &"calm"
var look_at_point := Vector3(0, 1, 6)
## Radians per second the top under him turns, and the key in his back.
var whirl := 2.5
var key_speed := 1.2
## 0 the gloves hang at his sides, bobbing. 1 they are wherever hand() put them.
var busy: Array[float] = [0.0, 0.0]

var yaw := BossSpring.new(0.0, 1.5, 0.75)
var lean := BossSpring.new(Vector3.ZERO, 1.6, 0.28)
var squash := BossSpring.new(0.0, 3.2, 0.3)
var head_out := BossSpring.new(Vector3.ZERO, 2.6, 0.3)
var head_turn := BossSpring.new(Vector3.ZERO, 2.4, 0.55)
var gloves: Array[BossSpring] = [BossSpring.new(Vector3.ZERO, 3.2, 0.42), BossSpring.new(Vector3.ZERO, 3.2, 0.42)]
## Which way each glove's knuckles and the back of its hand should point.
var knuckles: Array[Vector3] = [Vector3(0, -0.6, 1), Vector3(0, -0.6, 1)]
var backs: Array[Vector3] = [Vector3.UP, Vector3.UP]
## Extra turn of the whole of him, for spinning. The head and body share it.
var twirl := 0.0
var body_part: BossPart
var key_part: BossPart
var head_part: BossPart
var glove_parts: Array[BossPart] = []

var hat_on := true
var tusks_on := [true, true]
## The neck stays out: from the third phase he is a jack-in-the-box.
var long_neck := 0.0
## The head is aimed by hand: head_turn.goal is somebody else's.
var head_hold := false

var _nodes := {}
var _lean := Node3D.new()
var _head := Node3D.new()
var _hands: Array[Node3D] = [Node3D.new(), Node3D.new()]
var _arms: Array[MeshInstance3D] = []
var _neck: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _buttons: Array[MeshInstance3D] = []
var _woven: Array[ShaderMaterial] = []
var _meshes: Array[MeshInstance3D] = []
var _flash := 0.0
var _flash_shown := 0.0
var _time := 0.0
var _spin := 0.0
var _key_turn := 0.0
var _mood_for := 0.0
var _passing := &""
var _face := {lids = Vector4(0.6, -0.9, 0, 0.2), brow = Vector2.ZERO, mouth = 0.0, whisk = 0.0, heat = 0.0, pupil = 1.0, daze = 0.0}
var _whisk := BossSpring.new(0.0, 3.6, 0.22)
var _hat := BossSpring.new(0.0, 3.0, 0.2)
var _blink := 2.0
var _gaze := Vector2.ZERO
var _was := Vector3.ZERO
var _speed := Vector3.ZERO
var _holes := PackedVector4Array()
var _fluff := {}
var _glows := {key = 0.0, nose = 0.0, glove_0 = 0.0, glove_1 = 0.0}


func _init() -> void:
	name = "Grumblegear"
	_holes.resize(SIGHT_SLOTS)
	_holes.fill(Vector4.ZERO)


func _ready() -> void:
	var art := {}
	var scene: Node = (load(ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		art[String(node.name)] = node.mesh
	scene.free()
	var toy := _material("toy")
	toy.set_shader_parameter(&"grain_map", load("res://arena/textures/stone.png"))
	add_child(_lean)
	_piece(art, "base", _lean, toy)
	_plush(art, "body", _lean, 0.085)
	_piece(art, "body_bits", _lean, toy)
	_piece(art, "key", _lean, toy).position = KEY
	for part: Node3D in [_head, _hands[0], _hands[1]]:
		part.top_level = true
		add_child(part)
	_plush(art, "head", _head, 0.075)
	_piece(art, "head_bits", _head, toy)
	_piece(art, "nose", _head, toy).position = Vector3(0, 0.98, 1.34)
	_piece(art, "mouth", _head, toy).position = Vector3(0, 0.17, 1.02)
	_piece(art, "hat", _head, toy).position = Vector3(0.22, 1.93, 0.02)
	for i in 2:
		var side: String = ["L", "R"][i]
		var k := 1.0 - 2.0 * i
		_piece(art, "tusk_" + side, _head, toy)
		_plush(art, "whisker_" + side, _head, 0.07).position = Vector3(0.05 * k, 0.72, 1.38)
		_plush(art, "brow_" + side, _head, 0.05).position = Vector3(0.44 * k, 1.68, 0.92)
		_eyes.append(_eye(k))
		_piece(art, "glove_" + side, _hands[i], toy)
		var button := _piece(art, "button", _hands[i], toy, "button_" + side)
		button.position = Vector3(0, 0.72, 0.86)
		_buttons.append(button)
		_arms.append(_spring_wire(0.30, 9.0))
	_neck = _spring_wire(0.62, 5.0)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(mesh)
	_add_parts()
	stand(global_position, 0.0)


func _material(which: String) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = load(SHADERS + which + ".gdshader")
	if which != "coil":
		out.set_shader_parameter(&"strands", load("res://animals/fur/strands.png"))
	_woven.append(out)
	return out


func _piece(art: Dictionary, key: String, parent: Node3D, paint: Material, as_name := "") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = as_name if as_name else key
	mesh.mesh = art[key]
	mesh.material_override = paint
	parent.add_child(mesh)
	_nodes[String(mesh.name)] = mesh
	return mesh


## Cloth with a pile on it: every shell is the same mesh drawn once more, a little bigger.
func _plush(art: Dictionary, key: String, parent: Node3D, pile: float) -> MeshInstance3D:
	var skin := _material("toy")
	skin.set_shader_parameter(&"grain_map", load("res://arena/textures/stone.png"))
	var shells: Array[ShaderMaterial] = []
	for i in SHELLS:
		var shell := _material("fluff")
		shell.set_shader_parameter(&"layer", (i + 1.0) / SHELLS)
		shell.set_shader_parameter(&"pile_length", pile)
		shells.append(shell)
	_fluff[key] = [skin, shells]
	return _piece(art, key, parent, skin)


func _eye(side: float) -> MeshInstance3D:
	var dome := SurfaceTool.new()
	dome.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var around := 32
	for ring in rings + 1:
		var a := ring * 1.35 / rings
		for turn in around + 1:
			var t := turn * TAU / around
			var way := Vector3(sin(a) * cos(t), sin(a) * sin(t), cos(a))
			dome.set_uv(Vector2(way.x, way.y) / sin(1.35))
			dome.set_normal(way)
			dome.add_vertex(way)
	for ring in rings:
		for turn in around:
			var at := ring * (around + 1) + turn
			for corner: int in [at, at + around + 2, at + around + 1, at, at + 1, at + around + 2]:
				dome.add_index(corner)
	var eye := MeshInstance3D.new()
	eye.name = "eye_L" if side > 0.0 else "eye_R"
	eye.mesh = dome.commit()
	if not _nodes.has("eye_paint"):
		_nodes.eye_paint = _material("boss_eye")
	eye.material_override = _nodes.eye_paint
	eye.set_instance_shader_parameter(&"side", side)
	eye.position = Vector3(0.45 * side, 1.27, 0.80)
	eye.rotation = Vector3(-0.12, 0.24 * side, 0)
	eye.scale = Vector3(0.37, 0.42, 0.32)
	_head.add_child(eye)
	return eye


func _spring_wire(wide: float, turns: float) -> MeshInstance3D:
	var wire := SurfaceTool.new()
	wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := int(turns * 14)
	var round_it := 7
	for i in long + 1:
		for j in round_it + 1:
			wire.set_uv(Vector2(float(i) / long, float(j) / round_it))
			wire.set_normal(Vector3.UP)
			wire.add_vertex(Vector3(0, float(i) / long, 0))
	for i in long:
		for j in round_it:
			var at := i * (round_it + 1) + j
			for corner: int in [at, at + round_it + 2, at + round_it + 1, at, at + 1, at + round_it + 2]:
				wire.add_index(corner)
	var out := MeshInstance3D.new()
	out.name = "Coil"
	out.mesh = wire.commit()
	out.top_level = true
	out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var paint := _material("coil")
	paint.set_shader_parameter(&"wide", wide)
	paint.set_shader_parameter(&"turns", turns)
	paint.set_shader_parameter(&"thick", 0.07 if turns > 6.0 else 0.09)
	out.material_override = paint
	out.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 40, 60))
	add_child(out)
	return out


func _add_parts() -> void:
	var trunk := CylinderShape3D.new()
	trunk.radius = 1.45
	trunk.height = 3.2
	body_part = BossPart.make(&"body", trunk, Vector3(0, 1.95, 0))
	var bow := BoxShape3D.new()
	bow.size = Vector3(2.7, 2.2, 0.6)
	key_part = BossPart.make(&"key", bow)
	var skull := SphereShape3D.new()
	skull.radius = 1.12
	head_part = BossPart.make(&"head", skull, Vector3(0, 0.8, 0.1))
	for part in [body_part, key_part, head_part]:
		part.top_level = true
		add_child(part)
	for i in 2:
		var fist := CylinderShape3D.new()
		fist.radius = 0.78
		fist.height = 1.9
		var part := BossPart.make(&"glove_%d" % i, fist)
		part.top_level = true
		add_child(part)
		glove_parts.append(part)


# ---- Driving him ------------------------------------------------------------------------

## Put him somewhere at once, everything at rest.
func stand(at: Vector3, heading: float) -> void:
	position = at
	twirl = 0.0
	yaw.put(heading)
	lean.put(Vector3.ZERO)
	squash.put(0.0)
	head_out.put(Vector3.ZERO)
	head_turn.put(Vector3.ZERO)
	_whisk.put(0.0)
	_hat.put(0.0)
	_was = at
	_speed = Vector3.ZERO
	long_neck = 0.0
	head_hold = false
	head_out.quick = 2.6
	head_out.damp = 0.3
	mood = &"calm"
	_mood_for = 0.0
	whirl = 2.5
	key_speed = 1.2
	_flash = 0.0
	for i in 2:
		busy[i] = 0.0
		gloves[i].quick = 3.2
		gloves[i].damp = 0.42
		gloves[i].put(_rest_of(i))
	for key: String in _glows:
		glow(key, 0.0)
	hat_on = true
	tusks_on = [true, true]
	_show_parts()
	advance(1.0 / 120.0)
	for part: Node3D in [self, _lean, _head, _hands[0], _hands[1], body_part, key_part, head_part, glove_parts[0], glove_parts[1]]:
		part.reset_physics_interpolation()


func facing() -> Vector3:
	return Vector3(sin(yaw.at), 0, cos(yaw.at))


func face(point: Vector3) -> void:
	var way := point - position
	if Vector2(way.x, way.z).length() > 0.3:
		yaw.goal = yaw.at + angle_difference(yaw.at, atan2(way.x, way.z))


## Send a glove somewhere: where its middle should be, which way the knuckles point, which way its button looks.
func hand(i: int, middle: Vector3, fist: Vector3, back: Vector3, quick := 3.2, damp := 0.5) -> void:
	busy[i] = 1.0
	knuckles[i] = fist.normalized()
	backs[i] = back
	gloves[i].quick = quick
	gloves[i].damp = damp
	gloves[i].goal = middle


## The same, with no spring: it is there now. Its speed is kept for when the spring takes over again.
func hand_now(i: int, middle: Vector3, fist: Vector3, back: Vector3, delta: float) -> void:
	hand(i, middle, fist, back)
	gloves[i].speed = (middle - gloves[i].at) / maxf(delta, 0.001)
	gloves[i].at = middle


func rest_hand(i: int) -> void:
	busy[i] = 0.0
	gloves[i].quick = 2.6
	gloves[i].damp = 0.4


## A face for a moment, over whatever he feels otherwise.
func pull_face(which: StringName, seconds: float) -> void:
	_passing = which
	_mood_for = seconds


## A blow landed on him from this side: everything loose is thrown the other way.
func flinch(way: Vector3, much: float) -> void:
	lean.kick(way * 1.6 * much)
	squash.kick(-2.6 * much)
	head_out.kick(way * 2.4 * much + Vector3.UP * 2.0 * much)
	head_turn.kick(Vector3(-2.2, randf_range(-3, 3), randf_range(-4, 4)) * much)
	_whisk.kick(9.0 * much)
	_hat.kick(4.0 * much)
	_flash = maxf(_flash, minf(0.6, 0.12 + much * 0.24))


func glow(which: String, amount: float) -> void:
	_glows[which] = amount
	# What wants to be bonked swells a little with every blink.
	if which == "nose":
		(_nodes.nose as Node3D).scale = Vector3.ONE * (1.0 + 0.45 * amount)
	elif which != "key":
		_buttons[0 if which == "glove_0" else 1].scale = Vector3.ONE * (1.0 + 0.22 * amount)
	match which:
		"key":
			(_nodes.key as MeshInstance3D).set_instance_shader_parameter(&"glow", Color(1.0, 0.85, 0.15, amount))
		"nose":
			(_nodes.nose as MeshInstance3D).set_instance_shader_parameter(&"glow", Color(1.0, 0.16, 0.14, amount))
		"glove_0":
			_buttons[0].set_instance_shader_parameter(&"glow", Color(1.0, 0.85, 0.15, amount))
		"glove_1":
			_buttons[1].set_instance_shader_parameter(&"glow", Color(1.0, 0.85, 0.15, amount))


## Where the head hangs from right now. head_out is measured from here.
func socket() -> Vector3:
	return _head.global_position - (head_out.at as Vector3)


func glove_at(i: int) -> Vector3:
	return gloves[i].at


func head_middle() -> Vector3:
	return _head.global_transform * Vector3(0, 0.85, 0.2)


func nose_at() -> Vector3:
	return _head.global_transform * Vector3(0, 0.98, 1.45)


func key_at() -> Vector3:
	return _lean.global_transform * (KEY + Vector3(0, 0, -0.78))


## Where a loose piece starts from when it comes off.
func piece(which: String) -> MeshInstance3D:
	return _nodes[which]


func lose_piece(which: String) -> void:
	if which == "hat":
		hat_on = false
	elif which == "tusk_L":
		tusks_on[0] = false
	elif which == "tusk_R":
		tusks_on[1] = false
	_show_parts()


func _show_parts() -> void:
	(_nodes.hat as Node3D).visible = hat_on
	(_nodes.tusk_L as Node3D).visible = tusks_on[0]
	(_nodes.tusk_R as Node3D).visible = tusks_on[1]


# ---- The tick ---------------------------------------------------------------------------

func _rest_of(i: int) -> Vector3:
	var k := 1.0 - 2.0 * i
	var bob := sin(_time * 2.1 + i * 2.2) * 0.13
	var at := Vector3(REST.x * k, REST.y + bob, REST.z + sin(_time * 1.3 + i) * 0.08)
	return position + Vector3(0, squash.at * 1.2, 0) + Basis(Vector3.UP, yaw.at + twirl) * at + lean.at * 1.2


func advance(delta: float) -> void:
	_time += delta
	var speed := (position - _was) / delta
	_was = position
	# He leans into his own movement a moment late, like anything top-heavy.
	var pull := speed - _speed
	_speed = speed
	lean.kick(-pull * 0.075)
	head_out.kick(-pull * 0.16)
	yaw.step(delta)
	lean.step(delta)
	squash.step(delta)
	# A top is never quite still.
	var sway := Vector3(cos(_time * 1.7), 0, sin(_time * 1.7)) * 0.025
	var tip: Vector3 = lean.at + sway
	var turn := Basis(Vector3.UP, yaw.at + twirl)
	var tilt := Basis.IDENTITY
	if tip.length() > 0.001:
		tilt = Basis(Vector3.UP.cross(tip).normalized(), minf(tip.length(), 1.35))
	var tall: float = clampf(1.0 + squash.at, 0.45, 1.5)
	var wide := 1.0 / sqrt(tall)
	_lean.transform = Transform3D(tilt * turn * Basis.from_scale(Vector3(wide, tall, wide)), Vector3.ZERO)
	_spin = wrapf(_spin + whirl * delta, -PI, PI)
	(_nodes.base as Node3D).rotation.y = _spin
	_key_turn = wrapf(_key_turn + key_speed * delta, -PI, PI)
	(_nodes.key as Node3D).rotation.z = _key_turn
	_move_head(delta, turn, tilt)
	_move_hands(delta)
	_place_parts()


func _move_head(delta: float, turn: Basis, tilt: Basis) -> void:
	var body := Transform3D(tilt * turn, position)
	var socket: Vector3 = position + tilt * turn * Vector3(0, NECK.y * clampf(1.0 + squash.at, 0.45, 1.5) + long_neck, 0.05)
	head_out.step(delta)
	var from: Vector3 = socket + head_out.at
	var way := turn.inverse() * (look_at_point - (from + Vector3.UP * 1.1))
	var side := clampf(atan2(way.x, way.z), -0.95, 0.95)
	if way.z < -1.0 and absf(way.x) < 1.0:
		side = 0.0
	var down := clampf(atan2(-way.y, Vector2(way.x, way.z).length()), -0.35, 0.55)
	if not head_hold:
		head_turn.goal = Vector3(down, side, 0)
	head_turn.step(delta)
	var bow: Vector3 = head_turn.at
	_head.global_transform = Transform3D(body.basis * Basis(Vector3.UP, bow.y) * Basis(Vector3.RIGHT, bow.x) * Basis(Vector3.BACK, bow.z), from)


func _move_hands(delta: float) -> void:
	for i in 2:
		if busy[i] <= 0.0:
			gloves[i].goal = _rest_of(i)
			var out := Basis(Vector3.UP, yaw.at + twirl)
			var k := 1.0 - 2.0 * i
			knuckles[i] = (out * Vector3(-0.25 * k, -0.75, 1.0)).normalized()
			backs[i] = out * Vector3(0.5 * k, 1, 0.4)
		gloves[i].step(delta)
		var ahead := knuckles[i]
		var up := backs[i]
		var across := up.cross(ahead)
		if across.length_squared() < 0.001:
			across = Vector3.RIGHT
		across = across.normalized()
		var wanted := Basis(across, ahead.cross(across), ahead).get_rotation_quaternion()
		var now := _hands[i].global_basis.get_rotation_quaternion()
		var turned := now.slerp(wanted, 1.0 - exp(-14.0 * delta))
		var basis_now := Basis(turned)
		# Knuckle leather gives when it moves fast.
		var quick: float = clampf(gloves[i].speed.length() / 60.0, 0.0, 0.22)
		_hands[i].global_transform = Transform3D(basis_now * Basis.from_scale(Vector3(1.0 - quick * 0.4, 1.0 - quick * 0.4, 1.0 + quick)), gloves[i].at - basis_now.z * GLOVE_MIDDLE)


func _place_parts() -> void:
	body_part.global_transform = Transform3D(Basis(Vector3.UP, yaw.at), position)
	key_part.global_transform = Transform3D(_lean.global_basis.orthonormalized(), Vector3(key_at().x, 1.15 + position.y, key_at().z))
	head_part.global_transform = Transform3D(_head.global_basis.orthonormalized(), _head.global_position)
	for i in 2:
		var part := glove_parts[i]
		part.global_transform = Transform3D(Basis.IDENTITY, gloves[i].at)


func _process(delta: float) -> void:
	_draw_springs()
	_draw_face(delta)
	_flash = maxf(0.0, _flash - delta * 5.0)
	if not is_equal_approx(_flash, _flash_shown):
		_flash_shown = _flash
		for mesh in _meshes:
			mesh.set_instance_shader_parameter(&"flash", _flash)


func _draw_springs() -> void:
	var body := _lean.get_global_transform_interpolated()
	for i in 2:
		var k := 1.0 - 2.0 * i
		var hand_now_ := _hands[i].get_global_transform_interpolated()
		var from := body * Vector3(SHOULDER.x * k, SHOULDER.y, SHOULDER.z)
		var to := hand_now_ * Vector3(0, 0, -0.3)
		var reach := from.distance_to(to)
		_wire(_arms[i], from, body.basis * Vector3(k, 0.15, 0.1).normalized() * clampf(reach * 0.4, 0.4, 3.0), to, -hand_now_.basis.z.normalized() * clampf(reach * 0.35, 0.3, 2.6))
	var top := _head.get_global_transform_interpolated()
	var socket := body * Vector3(0, 3.55, 0)
	var chin := top * Vector3(0, 0.15, 0)
	var gap := socket.distance_to(chin)
	_neck.visible = gap > 0.55
	_wire(_neck, socket, body.basis.y.normalized() * clampf(gap * 0.45, 0.1, 3.5), chin, -top.basis.y.normalized() * clampf(gap * 0.3, 0.1, 2.0))


static func _wire(wire: MeshInstance3D, from: Vector3, from_way: Vector3, to: Vector3, to_way: Vector3) -> void:
	wire.set_instance_shader_parameter(&"from_at", from)
	wire.set_instance_shader_parameter(&"from_way", from_way)
	wire.set_instance_shader_parameter(&"to_at", to)
	wire.set_instance_shader_parameter(&"to_way", to_way)


func _draw_face(delta: float) -> void:
	_mood_for = maxf(0.0, _mood_for - delta)
	var want: Dictionary = MOODS[_passing if _mood_for > 0.0 else mood]
	var ease := 1.0 - exp(-20.0 * delta)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.4, 4.2)
	_face.lids = (_face.lids as Vector4).lerp(want.lids, ease)
	_face.brow = (_face.brow as Vector2).lerp(want.brow, ease)
	for key: String in ["mouth", "whisk"]:
		_face[key] = lerpf(_face[key], want[key], ease)
	_face.heat = lerpf(_face.heat, want.get("heat", 0.0), ease * 0.5)
	_face.daze = lerpf(_face.daze, want.get("daze", 0.0), ease)
	_face.pupil = lerpf(_face.pupil, want.get("pupil", 1.0), ease)
	var lids: Vector4 = _face.lids
	if _blink < 0.0 and _face.daze < 0.5:
		lids = Vector4(-0.3, -0.3, lids.z, lids.w)
	var to := _head.global_transform.affine_inverse() * look_at_point - Vector3(0, 1.27, 0)
	var aim := Vector2(to.x, to.y) / maxf(to.length(), 0.5)
	_gaze = _gaze.lerp(aim.limit_length(0.8), 1.0 - exp(-12.0 * delta))
	for eye in _eyes:
		eye.set_instance_shader_parameter(&"lids", lids)
		eye.set_instance_shader_parameter(&"gaze", Vector4(_gaze.x, _gaze.y, _face.pupil, _face.daze))
		eye.set_instance_shader_parameter(&"heat", _face.heat)
	_whisk.goal = _face.whisk
	_whisk.step(minf(delta, 0.05))
	_hat.step(minf(delta, 0.05))
	var laugh := sin(_time * 26.0) * 0.5 + 0.5 if want == MOODS[&"laugh"] else 1.0
	var gape: float = _face.mouth * laugh
	for i in 2:
		var k := 1.0 - 2.0 * i
		var side: String = ["L", "R"][i]
		(_nodes["whisker_" + side] as Node3D).position.y = 0.72 + 0.16 * gape
		(_nodes["whisker_" + side] as Node3D).rotation = Vector3(0, -0.12 * k * _whisk.at, k * (_whisk.at * 0.9 + sin(_time * 2.0) * 0.03 + laugh * _face.mouth * 0.08))
		var brow: Node3D = _nodes["brow_" + side]
		brow.position = Vector3(0.44 * k, 1.68 + _face.brow.x, 0.93)
		brow.rotation = Vector3(0, 0.2 * k, k * _face.brow.y)
	(_nodes.mouth as Node3D).scale = Vector3(0.75 + 0.35 * gape, 0.05 + 0.95 * gape, 0.5 + 0.5 * gape)
	(_nodes.mouth as Node3D).position.y = 0.24 - 0.30 * gape
	(_nodes.hat as Node3D).rotation = Vector3(0, 0, -0.16 + _hat.at * 0.5)
	(_nodes.hat as Node3D).position.y = 1.93 + absf(_hat.at) * 0.22


# ---- For the picture --------------------------------------------------------------------

## The cameras share world positions. Each draw decides what is actually in the way.
func see_through(crowd: Array[Fighter]) -> void:
	var slot := 0
	var changed := false
	for fighter in crowd:
		if fighter.state == Fighter.State.OUT or not fighter.skin or not fighter.skin.is_visible_in_tree():
			continue
		var at := fighter.center()
		var point := Vector4(at.x, at.y, at.z, 1.0)
		if _holes[slot] != point:
			_holes[slot] = point
			changed = true
		slot += 1
		if slot == SIGHT_SLOTS:
			break
	while slot < SIGHT_SLOTS and _holes[slot].w > 0.0:
		_holes[slot] = Vector4.ZERO
		changed = true
		slot += 1
	if not changed:
		return
	for paint in _woven:
		paint.set_shader_parameter(&"holes", _holes)


## 0 low, 1 medium, 2 high: how many shells of pile he wears.
func set_quality(level: int) -> void:
	var most: int = [0, 4, SHELLS][level]
	for key: String in _fluff:
		var before: ShaderMaterial = _fluff[key][0]
		for i in SHELLS:
			var shell: ShaderMaterial = _fluff[key][1][i]
			shell.set_shader_parameter(&"layer", (i + 1.0) / maxf(most, 1.0))
			before.next_pass = shell if i < most else null
			before = shell
