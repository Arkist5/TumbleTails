class_name Ragdoll
extends Node3D
## Eleven jointed bodies. While the animal is awake they are driven to the wanted pose; with no
## strength they are simply a body. The skeleton is drawn from them, never the other way round.

enum { HIPS, CHEST, HEAD, ARM_L, ARM_R, PAW_L, PAW_R, THIGH_L, THIGH_R, FOOT_L, FOOT_R }
const COUNT := 11
const BONES: Array[StringName] = [
	&"hips", &"chest", &"head", &"upper_arm_L", &"upper_arm_R", &"forearm_L", &"forearm_R",
	&"thigh_L", &"thigh_R", &"shin_L", &"shin_R",
]
const PARENT: Array[int] = [-1, HIPS, CHEST, CHEST, CHEST, ARM_L, ARM_R, HIPS, HIPS, THIGH_L, THIGH_R]
const MASS: Array[float] = [5.0, 4.4, 3.4, 0.9, 0.9, 1.0, 1.0, 1.3, 1.3, 1.3, 1.3]
const TOTAL_MASS := 21.8
const MAX_SPEED := 26.0
## A joint this far open means the limb is wedged in something.
const WEDGED := 0.07

## Rest-pose capsules for the left side and the middle: two ends and a radius.
const SEGMENTS := {
	HIPS: [Vector3(-0.045, 0.52, 0), Vector3(0.045, 0.52, 0), 0.225],
	CHEST: [Vector3(-0.04, 0.82, 0), Vector3(0.04, 0.82, 0), 0.21],
	HEAD: [Vector3(-0.05, 1.29, 0.02), Vector3(0.05, 1.29, 0.02), 0.345],
	ARM_L: [Vector3(0.27, 0.887, 0), Vector3(0.43, 0.783, 0), 0.095],
	PAW_L: [Vector3(0.48, 0.751, 0), Vector3(0.665, 0.63, 0), 0.105],
	THIGH_L: [Vector3(0.145, 0.42, 0), Vector3(0.15, 0.30, 0.01), 0.11],
	FOOT_L: [Vector3(0.15, 0.2, 0.01), Vector3(0.15, 0.1, 0.0), 0.095],
}
const SOLE := [Vector3(0.15, 0.085, -0.02), Vector3(0.15, 0.085, 0.13), 0.085]
## The striking end of the limbs, and its size.
const TIPS := {
	HEAD: [Vector3(0, 1.36, 0.12), 0.31],
	PAW_L: [Vector3(0.69, 0.613, 0), 0.115],
	FOOT_L: [Vector3(0.15, 0.09, 0.14), 0.11],
}
## Child: joint position, direction the limb points, axis and angle that bend it to the middle
## of its range, then how far it may swing and twist from there. Degrees.
const JOINTS := {
	CHEST: [Vector3(0, 0.71, 0), Vector3.UP, Vector3.RIGHT, 10.0, 38.0, 32.0],
	HEAD: [Vector3(0, 1.0, 0), Vector3.UP, Vector3.RIGHT, 0.0, 42.0, 45.0],
	ARM_L: [Vector3(0.25, 0.9, 0), Vector3(0.2, -0.13, 0), Vector3(0, -1, 0), 20.0, 105.0, 60.0],
	PAW_L: [Vector3(0.45, 0.77, 0), Vector3(0.17, -0.11, 0), Vector3(0, -1, 0), 58.0, 66.0, 45.0],
	THIGH_L: [Vector3(0.145, 0.46, 0), Vector3(0, -1, 0), Vector3(-1, 0, 0), 35.0, 68.0, 30.0],
	FOOT_L: [Vector3(0.15, 0.27, 0.015), Vector3(0, -1, 0), Vector3(1, 0, 0), 52.0, 58.0, 25.0],
}

var bodies: Array[RigidBody3D] = []
## Overall muscle, 0 to 1, and how much of it each part has lost to a blow just now.
var tone := 1.0
var slack := PackedFloat32Array()
var slack_rate := 3.5
var limp := false
## Wanted world transforms of the driven bones, filled by aim() and bent by reach().
var wanted: Array[Transform3D] = []
var before: PackedVector3Array = []

var _bone: PackedInt32Array = []
var _offset: Array[Transform3D] = []
var _offset_back: Array[Transform3D] = []
var _aimed: PackedVector3Array = []
## Nothing was aimed at while limp, so the first target after it says nothing about speed.
var _unaimed := false
var _drift: PackedVector3Array = []
var _ends: Array[PackedVector3Array] = []
var _radius: PackedFloat32Array = []
var _tip: PackedVector3Array = []
var _tip_radius: PackedFloat32Array = []
var _joints: Array[RID] = []
var _anchor: PackedVector3Array = []
var _anchor_up: PackedVector3Array = []
var _reach: PackedFloat32Array = []
var _chest_front := Vector3.BACK
var _material := PhysicsMaterial.new()
## Seconds each limb still slips past things, by its upper part.
var _slipping: PackedFloat32Array = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]


static func mirror(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, p.z)


static func is_right(part: int) -> bool:
	return part >= ARM_L and part % 2 == 0


## The table entry for a part, flipped across the body when it is on the right.
static func segment(part: int) -> Array:
	if not is_right(part):
		return SEGMENTS[part]
	var left: Array = SEGMENTS[part - 1]
	return [mirror(left[0]), mirror(left[1]), left[2]]


func build(skeleton: Skeleton3D) -> void:
	top_level = true
	_material.friction = 0.75
	_material.bounce = 0.12
	slack.resize(COUNT)
	before.resize(COUNT)
	_aimed.resize(COUNT)
	_drift.resize(COUNT)
	_tip.resize(COUNT)
	_anchor.resize(COUNT)
	_anchor_up.resize(COUNT)
	_tip_radius.resize(COUNT)
	for part in COUNT:
		_bone.append(skeleton.find_bone(BONES[part]))
		_add_body(part, skeleton.get_bone_global_rest(_bone[part]))
	for part in COUNT:
		if PARENT[part] >= 0:
			_joints.append(_add_joint(part))
	for part: int in [ARM_L, PAW_L, THIGH_L, FOOT_L]:
		_reach.append(_length(part))


func _exit_tree() -> void:
	for joint in _joints:
		PhysicsServer3D.free_rid(joint)
	_joints.clear()


func _add_body(part: int, rest: Transform3D) -> void:
	var ends := segment(part)
	var frame := Transform3D(rest.basis, (ends[0] + ends[1]) * 0.5)
	if part >= FOOT_L:
		frame.origin += Vector3(0, -0.02, 0.03)
	var body := RigidBody3D.new()
	body.name = String(BONES[part])
	body.top_level = true
	body.mass = MASS[part]
	body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	body.physics_material_override = _material
	body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.linear_damp = 0.0
	body.angular_damp = 0.0
	body.can_sleep = false
	body.set_meta(&"part", part)
	_add_shape(body, frame, ends)
	if part >= FOOT_L:
		_add_shape(body, frame, SOLE if part == FOOT_L else [mirror(SOLE[0]), mirror(SOLE[1]), SOLE[2]])
	add_child(body)
	body.global_transform = frame
	bodies.append(body)
	var back := frame.affine_inverse()
	if part == CHEST:
		_chest_front = back.basis * Vector3.BACK
	_offset.append(rest.affine_inverse() * frame)
	_offset_back.append(back * rest)
	_ends.append(PackedVector3Array([back * (ends[0] as Vector3), back * (ends[1] as Vector3)]))
	_radius.append(ends[2])
	wanted.append(rest)
	var source := part - 1 if is_right(part) else part
	if TIPS.has(source):
		var at: Vector3 = TIPS[source][0]
		_tip[part] = back * (mirror(at) if is_right(part) else at)
		_tip_radius[part] = TIPS[source][1]
	_aimed[part] = frame.origin


func _add_shape(body: RigidBody3D, frame: Transform3D, ends: Array) -> void:
	var a: Vector3 = frame.affine_inverse() * (ends[0] as Vector3)
	var b: Vector3 = frame.affine_inverse() * (ends[1] as Vector3)
	var capsule := CapsuleShape3D.new()
	capsule.radius = ends[2]
	capsule.height = a.distance_to(b) + 2.0 * capsule.radius
	var node := CollisionShape3D.new()
	node.shape = capsule
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	body.add_child(node)


## The two bodies get different joint frames, so the free range is centred on a bent limb
## while the rest pose stays straight.
func _add_joint(part: int) -> RID:
	var right := is_right(part)
	var entry: Array = JOINTS[part - 1 if right else part]
	var at: Vector3 = mirror(entry[0]) if right else entry[0]
	var along: Vector3 = (mirror(entry[1]) if right else entry[1] as Vector3).normalized()
	var axis: Vector3 = entry[2]
	if right:
		axis = Vector3(axis.x, -axis.y, -axis.z)
	var side := along.cross(Vector3.BACK).normalized()
	var straight := Basis(along, side, along.cross(side))
	var bent := Basis(axis, deg_to_rad(entry[3])) * straight
	var a := bodies[PARENT[part]]
	var b := bodies[part]
	_anchor[part] = b.global_transform.affine_inverse() * at
	_anchor_up[part] = a.global_transform.affine_inverse() * at
	var joint := PhysicsServer3D.joint_create()
	PhysicsServer3D.joint_make_cone_twist(
		joint,
		a.get_rid(), a.global_transform.affine_inverse() * Transform3D(bent, at),
		b.get_rid(), b.global_transform.affine_inverse() * Transform3D(straight, at),
	)
	PhysicsServer3D.cone_twist_joint_set_param(joint, PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN, deg_to_rad(entry[4]))
	PhysicsServer3D.cone_twist_joint_set_param(joint, PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN, deg_to_rad(entry[5]))
	PhysicsServer3D.joint_disable_collisions_between_bodies(joint, true)
	return joint


func _length(part: int) -> float:
	var start: Vector3 = JOINTS[part][0]
	match part:
		ARM_L:
			return start.distance_to(JOINTS[PAW_L][0])
		THIGH_L:
			return start.distance_to(JOINTS[FOOT_L][0])
	return start.distance_to(TIPS[part][0])


## Awake limbs only feel the world, so paws never bat a sleeping body about by accident.
func set_limp(on: bool) -> void:
	_unaimed = limp and not on
	limp = on
	_slipping.fill(0.0)
	for part in COUNT:
		var body := bodies[part]
		var core := part <= HEAD
		if on:
			body.collision_layer = Layers.BODY
			body.collision_mask = Layers.WORLD | Layers.BODY | Layers.PROP
		else:
			body.collision_layer = Layers.BODY if core else 0
			body.collision_mask = (Layers.BODY if core else 0) | (0 if part == HIPS or part >= THIGH_L else Layers.WORLD)
		body.angular_damp = 2.6 if on else 0.0
		body.linear_damp = 0.08 if on else 0.0
		body.continuous_cd = on and core
		body.can_sleep = on
		if not on:
			body.sleeping = false


## A little fight left in a body that is being carried or is hanging.
func can_kick(on: bool) -> void:
	tone = 0.16 if on else tone
	for body in bodies:
		body.can_sleep = not on


func ghost() -> void:
	_slipping.fill(0.0)
	for body in bodies:
		body.collision_layer = 0


## Put every body on the wanted pose at once.
func teleport(velocity: Vector3) -> void:
	_unaimed = false
	for part in COUNT:
		var body := bodies[part]
		body.global_transform = wanted[part] * _offset[part]
		body.linear_velocity = velocity
		body.angular_velocity = Vector3.ZERO
		body.reset_physics_interpolation()
		before[part] = body.global_position
		_aimed[part] = body.global_position
		slack[part] = 0.0


## `pose` holds one transform per part.
func aim(base: Transform3D, pose: Array[Transform3D]) -> void:
	for part in COUNT:
		wanted[part] = base * pose[part]


## The base that puts the wanted hips exactly where the real ones are.
func own_base(pose: Array[Transform3D]) -> Transform3D:
	return bodies[HIPS].global_transform * _offset_back[HIPS] * pose[HIPS].affine_inverse()


## Bend a limb so its tip goes to a point. Upper part, point, 0..1, and where the middle joint leans.
func reach(upper: int, point: Vector3, weight: float, pole: Vector3) -> void:
	if weight <= 0.001:
		return
	var lower := upper + 2
	var arm := upper <= ARM_R
	var one := _reach[0] if arm else _reach[2]
	var two := _reach[1] if arm else _reach[3]
	var root := wanted[upper].origin
	var tip := wanted_tip(lower)
	var goal := tip.lerp(point, weight)
	var line := goal - root
	var length := clampf(line.length(), 0.12, one + two - 0.004)
	line = line.normalized() if line.length_squared() > 1e-6 else Vector3.DOWN
	var along := (one * one - two * two + length * length) / (2.0 * length)
	var out := sqrt(maxf(0.0, one * one - along * along))
	var lean := pole - line * pole.dot(line)
	lean = lean.normalized() if lean.length_squared() > 1e-6 else line.cross(Vector3.RIGHT).normalized()
	var middle := root + line * along + lean * out
	_point(upper, root, middle, wanted[lower].origin - root)
	_point(lower, middle, root + line * length, tip - wanted[lower].origin)


func _point(part: int, from: Vector3, to: Vector3, was: Vector3) -> void:
	var turn := Quaternion(was.normalized(), (to - from).normalized())
	wanted[part] = Transform3D(Basis(turn) * wanted[part].basis, from)


## Close on the wanted pose. At full strength a body arrives within the tick; below that it is a
## damped spring, solved implicitly so any strength is stable.
func drive(dt: float) -> void:
	if limp:
		_free_wedged(dt)
	var lift := Vector3(0, Tuning.GRAVITY * dt, 0)
	var per := 1.0 / dt
	var fade := slack_rate * dt
	for part in COUNT:
		var body := bodies[part]
		var goal := wanted[part] * _offset[part]
		var at := goal.origin
		var loose := slack[part]
		var strength := tone * (1.0 - loose)
		if loose > 0.0:
			slack[part] = maxf(0.0, loose - fade)
		var now := body.global_transform
		var from := now.origin
		before[part] = from
		var moved := ((at - _aimed[part]) * per).limit_length(MAX_SPEED)
		_aimed[part] = at
		if strength < 0.02:
			continue
		var turn := (goal.basis * now.basis.transposed()).get_rotation_quaternion()
		var bend := Vector3(turn.x, turn.y, turn.z)
		if turn.w < 0.0:
			bend = -bend
		bend *= 2.0 + 0.34 * bend.length_squared()
		if strength > 0.985:
			body.linear_velocity = moved + ((at - from) * per - moved).limit_length(13.0) + lift
			body.angular_velocity = (bend * per).limit_length(70.0)
			continue
		var rate := 4.0 + 130.0 * strength * strength
		var give := 1.0 / (1.0 + 2.0 * rate * dt + rate * rate * dt * dt)
		var pull := rate * rate * dt * give
		var ease := (2.0 * rate * dt + rate * rate * dt * dt) * give
		var v := body.linear_velocity
		if _unaimed:
			moved = v
		body.linear_velocity = (v + (moved - v) * ease + (at - from) * pull).limit_length(MAX_SPEED) + lift * minf(1.0, strength * 1.6)
		var w := body.angular_velocity
		body.angular_velocity = (w - w * ease + bend * pull).limit_length(50.0)
	_unaimed = false


## Legs of someone awake are not solid, so they can be inside a crate at the moment they go limp.
## Such a limb slips out of whatever is not the floor instead of being torn off.
func _free_wedged(dt: float) -> void:
	for upper: int in [ARM_L, ARM_R, THIGH_L, THIGH_R]:
		if bodies[upper].sleeping or bodies[upper].collision_layer == 0 and _slipping[upper] <= 0.0:
			continue
		var gap := maxf(joint_gap(upper), joint_gap(upper + 2))
		if gap > WEDGED:
			if _slipping[upper] <= 0.0:
				_let_slip(upper, true)
			_slipping[upper] = 0.15
		elif _slipping[upper] > 0.0:
			_slipping[upper] -= dt
			if _slipping[upper] <= 0.0:
				_let_slip(upper, false)


func _let_slip(upper: int, on: bool) -> void:
	for part: int in [upper, upper + 2]:
		bodies[part].collision_layer = 0 if on else Layers.BODY
		bodies[part].collision_mask = Layers.WORLD if on else Layers.WORLD | Layers.BODY | Layers.PROP


## With no strength there is nothing to drive, only a sane speed to keep.
func loosen() -> void:
	for part in COUNT:
		var body := bodies[part]
		before[part] = body.global_position
		if body.sleeping:
			continue
		if body.linear_velocity.length_squared() > MAX_SPEED * MAX_SPEED:
			body.linear_velocity = body.linear_velocity.limit_length(MAX_SPEED)
		if body.angular_velocity.length_squared() > 900.0:
			body.angular_velocity = body.angular_velocity.limit_length(30.0)


func push(acceleration: Vector3, dt: float) -> void:
	for body in bodies:
		body.sleeping = false
		body.linear_velocity += acceleration * dt


## Give the whole body one velocity plus a spin about its middle.
func fling(velocity: Vector3, spin: Vector3) -> void:
	var middle := mass_center()
	for part in COUNT:
		var body := bodies[part]
		# Paws and feet are late, which is what makes it read as cloth and stuffing.
		var share := 1.0 if part <= HEAD else 0.85 if part <= ARM_R or part == THIGH_L or part == THIGH_R else 0.6
		body.sleeping = false
		body.linear_velocity = velocity * share + spin.cross(body.global_position - middle) * share
		body.angular_velocity = spin * (1.0 if part <= HEAD else 0.3)


## A real blow at a point on one part, as a change of that part's speed.
func strike(part: int, point: Vector3, change: Vector3) -> void:
	var body := bodies[part]
	body.sleeping = false
	body.apply_impulse(change * body.mass, (point - body.global_position).limit_length(_radius[part]))


## Where the skeleton bone of a part is drawn this frame.
func bone_now(part: int) -> Transform3D:
	return bodies[part].get_global_transform_interpolated() * _offset_back[part]


func turn_now(part: int) -> Quaternion:
	return (bodies[part].get_global_transform_interpolated().basis * _offset_back[part].basis).get_rotation_quaternion()


## The same at the last physics tick, without smoothing between ticks.
func bone_at(part: int) -> Transform3D:
	return bodies[part].global_transform * _offset_back[part]


func chest_forward() -> Vector3:
	return (bodies[CHEST].global_transform.basis * _chest_front).normalized()


func mass_center() -> Vector3:
	var sum := Vector3.ZERO
	for part in COUNT:
		sum += bodies[part].global_position * MASS[part]
	return sum / TOTAL_MASS


func mean_velocity() -> Vector3:
	var sum := Vector3.ZERO
	for part in COUNT:
		sum += bodies[part].linear_velocity * MASS[part]
	return sum / TOTAL_MASS


func tip(part: int) -> Vector3:
	return bodies[part].global_transform * _tip[part]


## Where the pose alone would have the paw or foot.
func wanted_tip(part: int) -> Vector3:
	return (wanted[part] * _offset[part]) * _tip[part]


func tip_radius(part: int) -> float:
	return _tip_radius[part]


## Closest point of a part's core line to a point; add the radius to reach its surface.
func core_point(part: int, to: Vector3) -> Vector3:
	var frame := bodies[part].global_transform
	return Geometry3D.get_closest_point_to_segment(to, frame * _ends[part][0], frame * _ends[part][1])


func radius(part: int) -> float:
	return _radius[part]


## Distance between a moving ball's path and the skin of a part, measured in the part's own motion.
func sweep(part: int, from: Vector3, to: Vector3) -> float:
	var frame := bodies[part].global_transform
	var start := from + frame.origin - before[part]
	var close := Geometry3D.get_closest_points_between_segments(start, to, frame * _ends[part][0], frame * _ends[part][1])
	return close[0].distance_to(close[1]) - _radius[part]


## Where a part's body is wanted, before the last tick moved it. For tests.
func goal(part: int) -> Vector3:
	return _aimed[part]


func nearest_part(point: Vector3) -> int:
	var best := HIPS
	var least := INF
	for part in COUNT:
		var gap := core_point(part, point).distance_to(point) - _radius[part]
		if gap < least:
			least = gap
			best = part
	return best


## The joint pulled furthest apart, and by how much. For tests.
func worst_part() -> int:
	var worst := 1
	for part in range(1, COUNT):
		if joint_gap(part) > joint_gap(worst):
			worst = part
	return worst


func worst_joint() -> float:
	return joint_gap(worst_part())


func joint_gap(part: int) -> float:
	var up := bodies[PARENT[part]].global_transform * _anchor_up[part]
	return up.distance_to(bodies[part].global_transform * _anchor[part])
