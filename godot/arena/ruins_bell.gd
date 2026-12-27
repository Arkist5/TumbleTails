class_name RuinsBell
extends Node3D
## The great bell: a heavy body on a chain of real links. It hurts exactly as much as it is moving.

## The links are real bodies you can grab, but an unseen rod carries the weight, or they would stretch.
const LINK_MASS := 3.0
const ROD_MASS := 30.0
const BELL_MASS := 130.0
const TOP_SPEED := 10.5
## Slower than this it only leans on you.
const HARMLESS := 2.0
const POWER := 1.55
const MAX_POWER := 14.0

var body: RigidBody3D
var links: Array[RigidBody3D] = []
## Whoever set it moving gets the credit.
var last_by: Fighter
var _homes: Array[Transform3D] = []
var anchor: Vector3
var _rod: RigidBody3D
var _mouth := 0.85
var _tall := 1.75
var _radius := 0.92
var _was := Vector3.ZERO
var _was_spin := Vector3.ZERO
var _hurt := {}
var _toll_rest := 0.0
var _swing_side := 0.0


func setup(data: Dictionary, bell_art: Node3D, link_mesh: Mesh, link_material: Material) -> void:
	anchor = Vector3(data.anchor[0], data.anchor[1], data.anchor[2])
	_mouth = data.mouth
	_tall = data.height
	_radius = data.radius
	var top := _mouth + _tall + 0.2
	var count := int(data.links)
	var piece := (anchor.y - top) / count
	var hook := StaticBody3D.new()
	hook.position = anchor
	hook.collision_layer = 0
	add_child(hook)
	var above: PhysicsBody3D = hook
	for i in count:
		var link := RigidBody3D.new()
		link.name = "Link%d" % i
		link.position = anchor + Vector3.DOWN * piece * (i + 0.5)
		link.mass = LINK_MASS
		link.collision_layer = 8
		link.collision_mask = 0
		link.linear_damp = 0.05
		link.angular_damp = 1.2
		var holder := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.09
		shape.height = piece * 0.96
		holder.shape = shape
		link.add_child(holder)
		for n in 2:
			var ring := MeshInstance3D.new()
			ring.mesh = link_mesh
			ring.material_override = link_material
			ring.position.y = piece * (0.25 - 0.5 * n)
			ring.rotation.y = PI / 2.0 * n
			link.add_child(ring)
		link.add_to_group(&"grabbable")
		link.add_to_group(&"hang")
		add_child(link)
		_pin(above, link, anchor + Vector3.DOWN * piece * i)
		links.append(link)
		above = link
	body = _make_body(bell_art)
	add_child(body)
	var crown := Vector3(anchor.x, top, anchor.z)
	_pin(above, body, crown)
	_rod = _make_rod(anchor.y - top)
	_rod.position = (anchor + crown) / 2.0
	add_child(_rod)
	_pin(hook, _rod, anchor)
	_pin(_rod, body, crown)
	for part: RigidBody3D in links + [body, _rod]:
		_homes.append(part.transform)


func _make_rod(length: float) -> RigidBody3D:
	var rod := RigidBody3D.new()
	rod.name = "Rod"
	rod.mass = ROD_MASS
	rod.collision_layer = 0
	rod.collision_mask = 0
	rod.angular_damp = 0.05
	rod.linear_damp = 0.02
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, length, 0.6)
	holder.shape = shape
	rod.add_child(holder)
	return rod


func _make_body(art: Node3D) -> RigidBody3D:
	var bell := RuinsBellBody.new()
	bell.name = "Bell"
	bell.bell = self
	bell.position = Vector3(anchor.x, _mouth, anchor.z)
	bell.mass = BELL_MASS
	bell.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	bell.center_of_mass = Vector3(0, _tall * 0.45, 0)
	bell.linear_damp = 0.05
	bell.angular_damp = 0.25
	bell.collision_layer = 8
	bell.collision_mask = 1 | 2 | 4 | 8
	bell.contact_monitor = true
	bell.max_contacts_reported = 8
	bell.continuous_cd = true
	var slick := PhysicsMaterial.new()
	slick.friction = 0.3
	slick.bounce = 0.55
	bell.physics_material_override = slick
	var cloud := PackedVector3Array()
	for ring: Array in [[0.0, 1.0], [0.18, 0.93], [0.75, 0.66], [0.9, 0.56], [1.0, 0.3]]:
		for i in 14:
			var spoke := Vector2.from_angle(TAU * i / 14.0) * _radius * float(ring[1])
			cloud.append(Vector3(spoke.x, _tall * float(ring[0]), spoke.y))
	var holder := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = cloud
	holder.shape = shape
	bell.add_child(holder)
	bell.add_child(art)
	bell.add_to_group(&"grabbable")
	bell.add_to_group(&"hang")
	bell.body_entered.connect(_touched)
	return bell


func _pin(a: PhysicsBody3D, b: PhysicsBody3D, at: Vector3) -> void:
	var pin := PinJoint3D.new()
	pin.position = at
	add_child(pin)
	pin.node_a = pin.get_path_to(a)
	pin.node_b = pin.get_path_to(b)


func reset() -> void:
	last_by = null
	_hurt.clear()
	_toll_rest = 0.0
	var parts := links + [body, _rod]
	for i in parts.size():
		var part: RigidBody3D = parts[i]
		PhysicsServer3D.body_set_state(part.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform * _homes[i])
		PhysicsServer3D.body_set_state(part.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
		PhysicsServer3D.body_set_state(part.get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
		part.transform = _homes[i]
		part.reset_physics_interpolation()
	_was = Vector3.ZERO
	_was_spin = Vector3.ZERO


## A paw, foot or head landed on it.
func struck(by: Fighter, _move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	last_by = by
	var push := direction
	push.y *= 0.2
	push = push.normalized() * power * 0.46 * BELL_MASS
	body.apply_impulse(push, (point - body.global_position) * Vector3(0.3, 1, 0.3))
	toll(point, power / 9.0)


func toll(point: Vector3, strength: float) -> void:
	if _toll_rest > 0.0 or strength < 0.12:
		return
	_toll_rest = 0.35
	Bus.arena_moment.emit(&"bell", point, clampf(strength, 0.0, 1.0))


func speed_at(point: Vector3) -> Vector3:
	return _was + _was_spin.cross(point - body.to_global(body.center_of_mass))


func _physics_process(delta: float) -> void:
	if not body:
		return
	_toll_rest -= delta
	for who: Fighter in _hurt.keys():
		_hurt[who] -= delta
		if _hurt[who] <= 0.0 or not is_instance_valid(who):
			_hurt.erase(who)
	_was = body.linear_velocity
	_was_spin = body.angular_velocity
	# The clapper speaks each time a big swing passes the bottom.
	var flat := Vector3(_was.x, 0, _was.z)
	var out := body.global_position - Vector3(anchor.x, _mouth, anchor.z)
	var side := signf(out.dot(flat)) if flat.length() > 2.6 else _swing_side
	if side > 0.0 and _swing_side < 0.0:
		toll(body.global_position, flat.length() / 12.0)
	_swing_side = side


func _touched(other: Node) -> void:
	var middle := body.to_global(body.center_of_mass)
	var fighter := fighter_of(other)
	if not fighter:
		if other is RigidBody3D:
			toll(middle, (_was - (other as RigidBody3D).linear_velocity).length() / 10.0)
			if other is RuinsProp and (other as RuinsProp).thrower:
				last_by = (other as RuinsProp).thrower
		return
	var spot := fighter.center()
	var away := spot - middle
	away.y = 0.0
	away = away.normalized()
	var speed := speed_at(spot).dot(away)
	toll(middle.lerp(spot, 0.6), maxf(speed, fighter.velocity().length() * 0.8) / 8.0)
	if speed < HARMLESS or _hurt.has(fighter):
		return
	_hurt[fighter] = 0.7
	var by := last_by if is_instance_valid(last_by) and last_by != fighter else null
	fighter.take_hit(by, &"bell", power_of(speed), middle.lerp(spot, 0.6), (away + Vector3.UP * 0.35).normalized())


static func power_of(speed: float) -> float:
	return clampf(speed * POWER, 0.0, MAX_POWER)


static func fighter_of(node: Node) -> Fighter:
	while node and not node is Fighter:
		node = node.get_parent()
	return node as Fighter


## Will it sweep through here, fast enough to hurt, within the next `ahead` seconds?
func threatens(at: Vector3, ahead: float) -> bool:
	if at.y > _mouth + _tall + 0.6 or at.y < _mouth - 2.2:
		return false
	var rest := Vector2(anchor.x, anchor.z)
	var out := Vector2(body.global_position.x, body.global_position.z) - rest
	var going := Vector2(body.linear_velocity.x, body.linear_velocity.z)
	var rate := sqrt(Tuning.GRAVITY / (anchor.y - _mouth - _tall * 0.45))
	if out.length() * rate + going.length() < HARMLESS * 1.3:
		return false
	var spot := Vector2(at.x, at.z)
	for i in 13:
		var t := minf(ahead, 1.8) * i / 12.0
		var where := rest + out * cos(rate * t) + going / rate * sin(rate * t)
		var fast := going * cos(rate * t) - out * rate * sin(rate * t)
		if fast.length() > HARMLESS and where.distance_to(spot) < _radius + 0.5:
			return true
	return false


## Hanging still, it can be sent any way: stand behind it and strike. Offered from eight sides.
func chances(map: RuinsMap) -> Array[Chance]:
	var out: Array[Chance] = []
	if not body or _was.length() > 1.6:
		return out
	for i in 8:
		var way := Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0))
		var stand := Vector3(anchor.x, 0, anchor.z) - way * (_radius + 0.5)
		if not map.is_floor(stand + Vector3.UP * 0.1, 1.5):
			continue
		var chance := Chance.make(StringName("bell%d" % i), &"kick", stand, stand + way)
		chance.delay = 0.45
		chance.catches = func(at: Vector3, _after: float) -> float:
			var gap := at - anchor
			var along := gap.x * way.x + gap.z * way.z
			var aside := absf(gap.x * way.z - gap.z * way.x)
			return 1.0 if along > 0.7 and along < 3.2 and aside < 1.1 and at.y < _mouth + 1.2 else 0.0
		out.append(chance)
	return out
