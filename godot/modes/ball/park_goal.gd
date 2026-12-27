class_name ParkGoal
extends Node3D
## One goal: a stuffed creature with its mouth open. Its eyes follow the ball, its two mittens slide in
## and out to make the mouth narrower or wider, and its net gives. Drawn for the end at +x.

const SLIDE := 0.55
var _open_at := ParkMap.wide + 0.74

## Whose goal this is. The other side scores in it.
var team := 0
var end := 1.0
## 0 mittens in, 1 mittens out of the way.
var open := 0.0

var _wanted := 0.0
var _mittens: Array[AnimatableBody3D] = []
var _eyes: Array[MeshInstance3D] = []
var _net: MeshInstance3D
var _string: ShaderMaterial
var _billow := 0.0
var _blink := 2.0
var _shut := 0.12
var _mood := 0.0
var _mood_left := 0.0
var _shake := 0.0


func setup(side: int, art: Dictionary) -> void:
	team = side
	end = -ParkMap.goal_way(side)
	position = Vector3(end * ParkMap.line, 0, 0)
	rotation.y = 0.0 if end > 0.0 else PI
	if art.has("goal%d" % side):
		var body := ParkLook.show_mesh(art["goal%d" % side], ParkLook.shared("felt"))
		add_child(body)
	for half: float in [-1.0, 1.0]:
		var mitten := AnimatableBody3D.new()
		mitten.collision_layer = Layers.WORLD
		mitten.collision_mask = 0
		mitten.sync_to_physics = false
		var box := BoxShape3D.new()
		box.size = Vector3(0.44, 2.4, 1.16)
		var holder := CollisionShape3D.new()
		holder.shape = box
		holder.position.y = 1.2
		mitten.add_child(holder)
		if art.has("mitten%d" % side):
			var glove := ParkLook.show_mesh(art["mitten%d" % side], ParkLook.shared("felt"))
			mitten.add_child(glove)
		add_child(mitten)
		_mittens.append(mitten)
		var eye := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.4
		sphere.height = 0.8
		sphere.radial_segments = 32
		sphere.rings = 16
		eye.mesh = sphere
		var look := ParkLook.shared("eye").duplicate() as ShaderMaterial
		look.set_shader_parameter(&"iris", [Color("1f6fe0"), Color("d8620c")][side])
		look.set_shader_parameter(&"lid", [Color("1f56b8"), Color("d85f10")][side])
		eye.material_override = look
		eye.position = Vector3(0.05, ParkMap.bar + 0.8, half * 0.78)
		add_child(eye)
		_eyes.append(eye)
	_add_net()
	_solid()
	_place_mittens()


## Walls for animals. The ball has its own, set back so it can sink into the net.
func _solid() -> void:
	var deep := ParkMap.deep
	var high := ParkMap.bar
	var wide := ParkMap.wide + 0.12
	for entry: Array in [
		[Vector3(deep + 0.32, high * 0.5, 0), Vector3(0.3, high, wide * 2.0), Layers.WORLD, &"net"],
		[Vector3(deep * 0.5 + 0.25, high * 0.5, wide + 0.12), Vector3(deep, high, 0.24), Layers.WORLD, &"net"],
		[Vector3(deep * 0.5 + 0.25, high * 0.5, -wide - 0.12), Vector3(deep, high, 0.24), Layers.WORLD, &"net"],
		[Vector3(0.14, high + 0.3, 0), Vector3(0.7, 0.62, wide * 2.0 + 0.6), Layers.WORLD, &"bar"],
		[Vector3(0.14, high * 0.5, wide), Vector3(0.4, high, 0.4), Layers.WORLD, &"bar"],
		[Vector3(0.14, high * 0.5, -wide), Vector3(0.4, high, 0.4), Layers.WORLD, &"bar"],
		[Vector3(deep * 0.5 + 0.4, high + 0.1, 0), Vector3(deep + 0.2, 0.2, wide * 2.0), Layers.WORLD, &"net"],
		[Vector3(deep + 1.25, 2.5, 0), Vector3(1.0, 6.0, 9.0), PawBall.CAGE, &"cage"],
		[Vector3(deep * 0.5, 2.5, wide + 0.85), Vector3(deep + 1.2, 6.0, 1.0), PawBall.CAGE, &"cage"],
		[Vector3(deep * 0.5, 2.5, -wide - 0.85), Vector3(deep + 1.2, 6.0, 1.0), PawBall.CAGE, &"cage"],
		[Vector3(deep * 0.5 + 0.6, high + 0.75, 0), Vector3(deep + 0.4, 0.8, wide * 2.0 + 1.6), PawBall.CAGE, &"cage"],
	]:
		var wall := StaticBody3D.new()
		wall.collision_layer = entry[2]
		wall.collision_mask = 0
		var box := BoxShape3D.new()
		box.size = entry[1]
		var holder := CollisionShape3D.new()
		holder.shape = box
		holder.position = entry[0]
		wall.add_child(holder)
		wall.add_to_group(entry[3])
		add_child(wall)


## What the ball must pass through to reach its own wall behind.
func soft_walls() -> Array[PhysicsBody3D]:
	var out: Array[PhysicsBody3D] = []
	for child in get_children():
		if child.is_in_group(&"net"):
			out.append(child)
	return out


## A sheet of string for the back, each side and the top. Red says how freely it may swing.
func _add_net() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deep := ParkMap.deep + 0.12
	var top := ParkMap.bar - 0.06
	var back := ParkMap.bar * 0.62
	var wide := ParkMap.wide + 0.12
	var count := 0
	# Along the sides the roof slopes from the bar down to the back frame.
	var roof := func(x: float) -> float: return lerpf(top, back, smoothstep(0.35, 1.0, x / deep))
	for sheet in 4:
		var wide_steps := 28 if sheet in [0, 3] else 14
		var high_steps := 14
		for a in wide_steps + 1:
			for b in high_steps + 1:
				var s := float(a) / wide_steps
				var t := float(b) / high_steps
				var at := Vector3.ZERO
				var normal := Vector3.ZERO
				var uv := Vector2.ZERO
				match sheet:
					0:
						at = Vector3(deep, t * back, lerpf(-wide, wide, s))
						normal = Vector3.RIGHT
						uv = Vector2(at.z, at.y)
					1, 2:
						var turn := 1.0 if sheet == 1 else -1.0
						at = Vector3(0.14 + s * (deep - 0.14), 0, wide * turn)
						at.y = t * (roof.call(at.x) as float)
						normal = Vector3(0, 0, turn)
						uv = Vector2(at.x, at.y)
					3:
						at = Vector3(0.14 + t * (deep - 0.14), 0, lerpf(-wide, wide, s))
						at.y = roof.call(at.x)
						normal = Vector3(0.35, 1, 0).normalized()
						uv = Vector2(at.z, at.x * 1.15)
				var loose := sin(s * PI) * sin(t * PI)
				tool.set_color(Color(clampf(loose * 1.5, 0.0, 1.0), 0, 0))
				tool.set_normal(normal)
				tool.set_uv(uv)
				tool.add_vertex(at)
		for a in wide_steps:
			for b in high_steps:
				var i := count + a * (high_steps + 1) + b
				for v: int in [i, i + 1, i + high_steps + 1, i + 1, i + high_steps + 2, i + high_steps + 1]:
					tool.add_index(v)
		count += (wide_steps + 1) * (high_steps + 1)
	_string = ParkLook.shared("net").duplicate() as ShaderMaterial
	_string.set_shader_parameter(&"string_tint", Color("fff6e4").lerp(ParkLook.TEAMS[team], 0.18))
	_net = ParkLook.show_mesh(tool.commit(), _string)
	_net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_net.extra_cull_margin = 2.0
	add_child(_net)


func slide(to_open: bool) -> void:
	_wanted = 1.0 if to_open else 0.0


func reset() -> void:
	_wanted = 0.0
	open = 0.0
	_billow = 0.0
	_mood_left = 0.0
	_place_mittens()


## Ouch or hooray: seconds of squeezed eyes, or of wide ones.
func feel(happy: bool, seconds: float) -> void:
	_mood = -0.5 if happy else 0.95
	_mood_left = seconds
	_shake = 0.0 if happy else 1.0


func swallow(at: Vector3, speed: float) -> void:
	_billow = clampf(speed / 15.0, 0.55, 1.2)
	_string.set_shader_parameter(&"billow_at", to_local(at).clamp(Vector3(0, 0.6, -3), Vector3(ParkMap.deep, 1.6, 3)))


func _physics_process(delta: float) -> void:
	if open != _wanted:
		open = move_toward(open, _wanted, delta / SLIDE)
		_place_mittens()


func _place_mittens() -> void:
	var out := lerpf(ParkMap.mouth + 0.58, _open_at, smoothstep(0.0, 1.0, open))
	for index in 2:
		var half := -1.0 if index == 0 else 1.0
		_mittens[index].position = Vector3(0.52, 0, half * out)


func half_mouth() -> float:
	return lerpf(ParkMap.mouth, ParkMap.wide, open)


func watch(at: Vector3, delta: float) -> void:
	_billow = maxf(0.0, _billow - delta * (0.35 + _billow * 0.55))
	_string.set_shader_parameter(&"billow", _billow)
	_string.set_shader_parameter(&"ball", to_local(at))
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.4, 4.5)
	_mood_left -= delta
	var wanted := _mood if _mood_left > 0.0 else 0.16
	if _blink < 0.0:
		wanted = 1.0
	_shut = lerpf(_shut, wanted, 1.0 - exp(-22.0 * delta))
	_shake = maxf(0.0, _shake - delta * 0.7)
	for eye in _eyes:
		var way := at - eye.global_position
		# They lean toward the camera, or you would only ever see their backs.
		way += Vector3(0, 0, 5.5) + Vector3(0, 1.0, 0)
		if way.length() > 0.5:
			var facing := Basis.looking_at(way.normalized(), Vector3.UP)
			eye.global_basis = eye.global_basis.orthonormalized().slerp(facing, 1.0 - exp(-14.0 * delta))
		eye.set_instance_shader_parameter(&"shut", _shut)
		eye.set_instance_shader_parameter(&"small", 1.0 if _mood_left > 0.0 and _mood > 0.0 else 0.0)
	scale = Vector3(1.0, 1.0 + sin(Time.get_ticks_msec() * 0.045) * 0.025 * _shake, 1.0)
