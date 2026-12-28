class_name RuinsRailings
extends Node3D
## Railings along the outer edges. One saves whoever is thrown into it, once: the first body cracks
## it, the next goes through and takes it along. Late in a round they are all worn and go at a touch.
## Any arena can have them: a style, a list made by art/arena/make_railings.py, and its stones.

const ART := "res://arena/meshes/railings.glb"
const METAL: Array[StringName] = [&"fire", &"gravity", &"claw"]
const LONG := 1.3
const TALL := 0.8
## Slower than this outward and it only creaks.
const FORCE := 2.6
## Fast enough to go straight through a sound one.
const SMASH := 12.5
const REACH := 0.8
const DEBRIS_FOR := 2.6

class Span:
	var body: StaticBody3D
	var shape: CollisionShape3D
	var art: Node3D
	var posts: Array[Node3D] = []
	var bit: RigidBody3D
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var out := Vector2.ZERO
	var low := 0.0
	var chunk: StringName
	## 2 sound, 1 cracked, 0 gone.
	var left := 2
	var rest := 0.0
	var tilt := 0.0
	var gone_for := 0.0
	var wear := 0.0
	## Stands on something that moves up and down.
	var rides: Node3D


## From this moment on the round every railing left standing is a cracked one.
var worn_from := 45.0
var spans: Array[Span] = []
var _stones := {}


static func build(arena: Arena, style: StringName, file: String, stones: Dictionary) -> RuinsRailings:
	var out := RuinsRailings.new()
	out.name = "Railings"
	out._stones = stones
	arena.add_child(out)
	if not FileAccess.file_exists(file):
		return out
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	out.worn_from = data.worn_from
	var post: Mesh
	var span: Mesh
	var scene: Node = (load(ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if node.name == String(style) + "_post":
			post = node.mesh
		elif node.name == String(style) + "_span":
			span = node.mesh
	scene.free()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://arena/shaders/railing.gdshader")
	paint.set_shader_parameter(&"metal", style in METAL)
	for run: Dictionary in data.runs:
		out._add_run(run, post, span, paint)
	return out


func _add_run(run: Dictionary, post: Mesh, span: Mesh, paint: Material) -> void:
	var from := Vector2(run.from[0], run.from[1])
	var to := Vector2(run.to[0], run.to[1])
	var count := maxi(1, roundi(from.distance_to(to) / LONG))
	var first: Node3D = _place(post, paint, from, run.y, 0.0)
	for i in count:
		var one := Span.new()
		one.from = from.lerp(to, float(i) / count)
		one.to = from.lerp(to, float(i + 1) / count)
		one.low = run.y
		one.chunk = run.chunk
		one.out = Vector2(run.out[0], run.out[1])
		one.wear = fposmod(one.from.x * 1.7 + one.from.y * 2.3, 1.0)
		var middle := (one.from + one.to) / 2.0
		var way := one.to - one.from
		var yaw := atan2(-way.y, way.x)
		one.body = StaticBody3D.new()
		one.body.collision_layer = 1
		one.body.collision_mask = 0
		one.body.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(middle.x, one.low, middle.y))
		one.shape = _box(way.length() + 0.12)
		one.body.add_child(one.shape)
		add_child(one.body)
		one.art = _mesh(span, paint)
		one.art.scale.x = way.length() / LONG
		one.body.add_child(one.art)
		var last := _place(post, paint, one.to, run.y, yaw)
		one.posts = [first, last]
		first = last
		one.bit = _debris(span, paint, one.art.scale)
		if _stones.has(one.chunk) and &"height" in _stones[one.chunk]:
			one.rides = _stones[one.chunk]
		spans.append(one)


func _place(mesh: Mesh, paint: Material, at: Vector2, y: float, yaw: float) -> Node3D:
	var out := _mesh(mesh, paint)
	out.position = Vector3(at.x, y, at.y)
	out.rotation.y = yaw
	add_child(out)
	return out


static func _mesh(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = paint
	return out


static func _box(long: float) -> CollisionShape3D:
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(long, TALL, 0.2)
	holder.shape = box
	holder.position.y = TALL / 2.0
	return holder


func _debris(mesh: Mesh, paint: Material, size: Vector3) -> RigidBody3D:
	var bit := RigidBody3D.new()
	bit.mass = 4.0
	bit.collision_layer = 0
	bit.collision_mask = 0
	bit.freeze = true
	bit.visible = false
	var look := _mesh(mesh, paint)
	look.scale = size
	look.position.y = -TALL / 2.0
	bit.add_child(look)
	var holder := _box(LONG * 0.8)
	holder.position.y = 0.0
	bit.add_child(holder)
	add_child(bit)
	return bit


func reset() -> void:
	for one in spans:
		one.left = 2
		one.rest = 0.0
		one.tilt = 0.0
		one.gone_for = 0.0
		one.shape.disabled = false
		one.art.visible = true
		one.art.rotation = Vector3.ZERO
		for post in one.posts:
			post.visible = true
			post.rotation.x = 0.0
			post.rotation.z = 0.0
		_stow(one)


func _stow(one: Span) -> void:
	one.bit.visible = false
	one.bit.freeze = true
	one.bit.collision_mask = 0
	one.gone_for = 0.0


func advance(delta: float, clock: float) -> void:
	for one in spans:
		one.rest -= delta
		if one.rides:
			_ride(one)
		if one.gone_for > 0.0:
			one.gone_for -= delta
			one.bit.get_child(0).scale = Vector3(one.art.scale.x, 1, 1) * clampf(one.gone_for * 2.0, 0.01, 1.0)
			if one.gone_for <= 0.0:
				_stow(one)
		if one.left == 0:
			continue
		if _stones.has(one.chunk) and _stones[one.chunk].state >= RuinsStone.State.FALLING:
			_break(one, Vector3(one.out.x, 0.5, one.out.y) * 1.2, false)
			for post in one.posts:
				post.visible = false
		elif one.left == 2 and clock > worn_from + one.wear * 8.0:
			_crack(one, 0.5)
		elif absf(one.tilt) > 0.0:
			one.art.rotation.x = move_toward(one.art.rotation.x, one.tilt, delta * 1.5)
	for fighter in Fighter.all:
		# Only somebody who is flying can break one. Running into it or being shoved against it cannot.
		if fighter.state == Fighter.State.OUT or not fighter.is_node_ready() or not fighter.is_limp():
			continue
		var speed := fighter.velocity()
		if speed.length_squared() > FORCE * FORCE:
			_meet(fighter, speed)


func _ride(one: Span) -> void:
	var at: float = one.rides.height
	if one.left == 0 or is_equal_approx(at, one.low):
		return
	one.low = at
	one.body.position.y = at
	for post in one.posts:
		post.position.y = at


func _meet(fighter: Fighter, speed: Vector3) -> void:
	var at := fighter.center()
	var flat := Vector2(at.x, at.z)
	for one in spans:
		if one.left == 0 or one.rest > 0.0 or at.y < one.low - 0.1 or at.y > one.low + 1.25:
			continue
		var push := speed.x * one.out.x + speed.z * one.out.y
		if push < FORCE:
			continue
		var gap := (Geometry2D.get_closest_point_to_segment(flat, one.from, one.to) - flat)
		if gap.length() > REACH or gap.dot(one.out) < -0.1:
			continue
		one.rest = 0.5
		if one.left == 1 or push > SMASH:
			_break(one, speed * 0.7, true)
		else:
			_crack(one, clampf(push / 8.0, 0.4, 1.0))


func _crack(one: Span, power: float) -> void:
	one.left = 1
	# Leaning out, and one end lower than the other: anybody can see the next one goes through.
	var side := 1.0 if Vector2(-(one.to - one.from).y, (one.to - one.from).x).dot(one.out) > 0.0 else -1.0
	one.tilt = side * (0.16 + 0.1 * one.wear)
	one.art.rotation.z = 0.07 * (1.0 if one.wear > 0.5 else -1.0)
	for post in one.posts:
		post.rotation.x = one.tilt * 0.35
	Bus.arena_moment.emit(&"rail_crack", one.body.global_position + Vector3.UP * 0.6, power * 0.35)


func _break(one: Span, speed: Vector3, loud: bool) -> void:
	one.left = 0
	one.shape.set_deferred(&"disabled", true)
	one.art.visible = false
	one.gone_for = DEBRIS_FOR
	var bit := one.bit
	bit.global_transform = Transform3D(one.body.global_basis, one.body.global_position + Vector3.UP * TALL / 2.0)
	bit.reset_physics_interpolation()
	bit.visible = true
	bit.freeze = false
	bit.linear_velocity = speed + Vector3.UP * 1.6
	bit.angular_velocity = Vector3(one.out.y, one.wear - 0.5, -one.out.x) * 6.0
	if loud:
		Bus.arena_moment.emit(&"rail_crack_through", one.body.global_position + Vector3.UP * 0.5, 0.7)


## Is there a railing in the way of leaving here in this direction?
func fenced(at: Vector3, way: Vector3, far: float) -> bool:
	var flat := Vector2(at.x, at.z)
	var end := flat + Vector2(way.x, way.z) * far
	for one in spans:
		if one.left > 0 and absf(at.y - one.low) < 1.2 and Geometry2D.segment_intersects_segment(flat, end, one.from, one.to) != null:
			return true
	return false
