class_name Gym
extends Node3D
## A plain yard for trying the fight: steps, a ramp, a ledge, a crate, a ball and a hanging weight.
## WASD, Space jump, F punch, G kick, H headbutt, E grab, X block, Shift run, T reset.
## Pad: Y jump, X punch, A kick, B headbutt, RT grab, RB block, LT or stick click run.

const SPAWNS: Array[Vector3] = [Vector3(-1.2, 0, 1), Vector3(1.2, 0, 1)]

var player: Fighter
var dummy: Fighter
var camera := Camera3D.new()

var _spar := 0.0
var _loose: Array[RigidBody3D] = []
var _homes: Array[Transform3D] = []


func _ready() -> void:
	_light()
	_solid(Vector3(0, -0.5, 0), Vector3(24, 1, 18), Color("6f9e6a"))
	for i in 5:
		_solid(Vector3(5.0 + i * 0.6, 0.15 * (i + 1), -4), Vector3(0.6, 0.3 * (i + 1), 3), Color("b9a58a"))
	_solid(Vector3(9.4, 0.75, -4), Vector3(2.2, 1.5, 3), Color("b9a58a"))
	var ramp := _solid(Vector3(-6, 0.55, -4), Vector3(5, 0.3, 3), Color("a8917a"))
	ramp.rotation.z = -0.32
	_solid(Vector3(-9.6, 0.68, -4), Vector3(2.6, 1.66, 3), Color("a8917a"))
	_solid(Vector3(0, 1.25, -6.5), Vector3(5, 2.5, 2.5), Color("8f9bb0"))
	_thing(Vector3(3.2, 0.4, 3), BoxShape3D.new(), 9.0, Color("c98a4b"))
	_thing(Vector3(-3.2, 0.4, 3), SphereShape3D.new(), 3.0, Color("e8584f"))
	_hang(Vector3(-4.5, 4.4, 1.5))
	player = _join(SPAWNS[0], 0, 0)
	dummy = _join(SPAWNS[1], 1, 2)
	dummy.is_bot = true
	add_child(camera)
	camera.fov = 42
	camera.position = Vector3(0, 5, 9)
	camera.look_at(Vector3(0, 0.7, 0))


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("a9cbe0")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.45
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(world)


func _paint(mesh: Mesh, colour: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var coat := StandardMaterial3D.new()
	coat.albedo_color = colour
	coat.roughness = 0.9
	node.material_override = coat
	return node


func _solid(at: Vector3, size: Vector3, colour: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.add_child(_paint(_box(size), colour))
	body.position = at
	add_child(body)
	return body


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _thing(at: Vector3, shape: Shape3D, mass: float, colour: Color) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = Layers.PROP
	body.collision_mask = Layers.WORLD | Layers.DRIVER | Layers.BODY | Layers.PROP
	body.mass = mass
	var mesh: Mesh
	if shape is BoxShape3D:
		shape.size = Vector3.ONE * 0.75
		mesh = _box(shape.size)
	else:
		(shape as SphereShape3D).radius = 0.36
		mesh = SphereMesh.new()
		mesh.radius = 0.36
		mesh.height = 0.72
		body.physics_material_override = PhysicsMaterial.new()
		body.physics_material_override.bounce = 0.6
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	body.add_child(_paint(mesh, colour))
	body.position = at
	add_child(body)
	_loose.append(body)
	_homes.append(body.transform)
	return body


## A heavy weight on a short chain of links, to hit, hold and swing from.
func _hang(from: Vector3) -> void:
	var above: PhysicsBody3D = _solid(from, Vector3(0.4, 0.4, 0.4), Color("555b66"))
	var at := from + Vector3.DOWN * 0.2
	for i in 5:
		var last := i == 4
		var link := RigidBody3D.new()
		link.collision_layer = Layers.PROP
		link.collision_mask = Layers.WORLD | Layers.DRIVER | Layers.BODY | Layers.PROP
		link.mass = 60.0 if last else 6.0
		link.angular_damp = 0.8
		link.add_to_group(&"hang")
		var shape := CollisionShape3D.new()
		var tall := 0.8 if last else 0.4
		shape.shape = CylinderShape3D.new()
		shape.shape.height = tall
		shape.shape.radius = 0.4 if last else 0.06
		link.add_child(shape)
		var mesh := CylinderMesh.new()
		mesh.height = tall
		mesh.top_radius = shape.shape.radius * (0.7 if last else 1.0)
		mesh.bottom_radius = shape.shape.radius
		link.add_child(_paint(mesh, Color("c8a24a") if last else Color("555b66")))
		link.position = at + Vector3.DOWN * tall * 0.5
		add_child(link)
		var pin := PinJoint3D.new()
		pin.position = at
		add_child(pin)
		pin.node_a = pin.get_path_to(above)
		pin.node_b = pin.get_path_to(link)
		above = link
		at += Vector3.DOWN * tall
		_loose.append(link)
		_homes.append(link.transform)


func _join(at: Vector3, seat: int, animal: int) -> Fighter:
	var f := Fighter.new()
	f.seat = seat
	f.animal = animal
	f.position = at
	add_child(f)
	return f


func reset() -> void:
	player.spawn(SPAWNS[0], 0.0)
	dummy.spawn(SPAWNS[1], -PI / 2)
	for i in _loose.size():
		_loose[i].global_transform = _homes[i]
		_loose[i].linear_velocity = Vector3.ZERO
		_loose[i].angular_velocity = Vector3.ZERO
		_loose[i].reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	_read(player.intent)
	_spar_with(dt)
	if Input.is_physical_key_pressed(KEY_T) or player.state == Fighter.State.OUT or dummy.state == Fighter.State.OUT:
		reset()
	var middle := (player.center() + dummy.center()) * 0.5
	var apart := player.center().distance_to(dummy.center())
	var want := middle + Vector3(0, 3.4 + apart * 0.35, 6.2 + apart * 0.6)
	camera.position = camera.position.lerp(want, 1.0 - exp(-4.0 * dt))
	camera.look_at(camera.position + Vector3(0, -3.0 - apart * 0.35, -6.2 - apart * 0.6))


func _read(i: Intent) -> void:
	var key := func(code: Key) -> bool: return Input.is_physical_key_pressed(code)
	var pad := func(button: JoyButton) -> bool: return Input.is_joy_button_pressed(0, button)
	var move := Vector2(float(key.call(KEY_D)) - float(key.call(KEY_A)), float(key.call(KEY_S)) - float(key.call(KEY_W)))
	var tilt := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if tilt.length() > 0.18:
		move = tilt
	i.move = move.limit_length(1.0)
	i.run = key.call(KEY_SHIFT) or pad.call(JOY_BUTTON_LEFT_STICK) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4
	i.jump = key.call(KEY_SPACE) or pad.call(JOY_BUTTON_Y)
	i.punch = key.call(KEY_F) or pad.call(JOY_BUTTON_X)
	i.kick = key.call(KEY_G) or pad.call(JOY_BUTTON_A)
	i.headbutt = key.call(KEY_H) or pad.call(JOY_BUTTON_B)
	i.grab = key.call(KEY_E) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	i.guard = key.call(KEY_X) or pad.call(JOY_BUTTON_RIGHT_SHOULDER)


## Walks up, jabs now and then, and otherwise lets itself be hit.
func _spar_with(dt: float) -> void:
	_spar += dt
	var i := dummy.intent
	var gap := player.center() - dummy.center()
	var flat := Vector2(gap.x, gap.z)
	i.move = flat.normalized() * (0.7 if flat.length() > 1.5 else 0.05)
	i.punch = flat.length() < 1.5 and fmod(_spar, 2.6) < 0.06
	i.jump = dummy.held_by() != null and fmod(_spar, 0.3) < 0.1
