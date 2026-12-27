class_name FighterDriver
extends CharacterBody3D
## The upright shape that does all in-control movement. It floats a step's height above
## the ground and finds its feet with a ball cast, so kerbs, stairs and ramps are one case.
## Its origin is the point between the feet.

const RADIUS := 0.32
const STEP := 0.35
const TOP := 1.6
const PROBE := 0.18
## How far down the feet follow the ground, enough for a stair.
const SNAP := 0.36
const STEEP := 0.64
const GAP := 0.03
const FASTEST := 26.0
## Someone standing still on still ground only checks it every so many ticks.
const REST := 4

## Own velocity, without what the ground underneath adds.
var flow := Vector3.ZERO
## Nobody goes faster than this, but whoever is shot from a catapult may until they land.
var fastest := FASTEST
var ride := Vector3.ZERO
var grounded := false
var ground: Node3D
var normal := Vector3.UP
## Speed of the landing made this tick, or 0.
var landing := 0.0
## Height still to be smoothed away after a step, for the body only.
var rise := 0.0
## One tick of position correction from bodies in the way.
var nudge := Vector3.ZERO
## Turn of the ground this tick, radians.
var spin := 0.0

var _probe := ShapeCast3D.new()
var _shape := CollisionShape3D.new()
var _ground_local := Vector3.ZERO
var _ground_world := Vector3.ZERO
var _ground_heading := 0.0
var _ground_frame := Transform3D.IDENTITY
var _ground_back := Transform3D.IDENTITY
var _steep := Vector3.ZERO
var _firm := true
var _resting := 0
var _ray := PhysicsRayQueryParameters3D.new()


func _init() -> void:
	top_level = true
	collision_layer = Layers.DRIVER
	collision_mask = Layers.WORLD | Layers.PROP
	# Flat underneath, so an edge stops it like a wall and never slides it up and over.
	var trunk := CylinderShape3D.new()
	trunk.radius = RADIUS
	trunk.height = TOP - STEP
	_shape.shape = trunk
	_shape.position.y = (TOP + STEP) * 0.5
	add_child(_shape)
	var ball := SphereShape3D.new()
	ball.radius = PROBE
	_probe.shape = ball
	_probe.enabled = false
	_probe.max_results = 1
	_probe.collision_mask = collision_mask
	_probe.position.y = STEP + PROBE + GAP
	add_child(_probe)


func place(at: Vector3) -> void:
	global_position = at
	flow = Vector3.ZERO
	fastest = FASTEST
	ride = Vector3.ZERO
	nudge = Vector3.ZERO
	rise = 0.0
	leave_ground()
	reset_physics_interpolation()


## Limp and carried animals do not move by capsule.
func set_solid(on: bool) -> void:
	collision_layer = Layers.DRIVER if on else 0
	collision_mask = Layers.WORLD | Layers.PROP if on else 0


func leave_ground() -> void:
	grounded = false
	ground = null
	flow += ride
	ride = Vector3.ZERO


func ignore(body: PhysicsBody3D, on: bool) -> void:
	if on:
		add_collision_exception_with(body)
		_probe.add_exception(body)
	else:
		remove_collision_exception_with(body)
		_probe.remove_exception(body)


func advance(dt: float) -> void:
	landing = 0.0
	spin = 0.0
	rise *= exp(-22.0 * dt)
	_read_ground(dt)
	if grounded and flow.length_squared() < 1e-4 and ride == Vector3.ZERO and nudge == Vector3.ZERO and _firm:
		_resting += 1
		if _resting % REST != 0:
			return
	else:
		_resting = 0
	flow.y -= Tuning.GRAVITY * dt
	flow = flow.limit_length(fastest)
	if _steep != Vector3.ZERO and flow.dot(_steep) < 0.0:
		flow = flow.slide(_steep)
	var before := global_position.y
	velocity = flow + ride + nudge / dt
	if grounded and flow.y <= 0.0:
		velocity.y = maxf(ride.y, 0.0)
	_slide(dt)
	nudge = Vector3.ZERO
	_find_ground(before)


## move_and_slide keeps the length of the motion, which turns running at a wall into height.
## Here a wall only takes away what goes into it.
func _slide(dt: float) -> void:
	var left := velocity * dt
	for i in 3:
		var touch := move_and_collide(left)
		if touch == null:
			return
		var side := touch.get_normal()
		_shove(touch, dt)
		left = touch.get_remainder()
		if left.dot(side) < 0.0:
			left = left.slide(side)
		var into := flow.dot(side)
		if into < 0.0:
			var rising := flow.y
			flow -= side * into
			# A rail on a rolling deck leans a few degrees. Sliding
			# against it can arrest a fall but mustn't grant a jump.
			if rising > 0.0 or side.y < STEEP:
				flow.y = minf(flow.y, maxf(rising, 0.0))


## Whatever the feet stand on is followed by watching a point on it, so tweened floors,
## falling stones and rolling props all work the same.
func _read_ground(dt: float) -> void:
	if not grounded:
		return
	if not is_instance_valid(ground) or not ground.is_inside_tree():
		leave_ground()
		return
	var frame := ground.global_transform
	# Parts of an arena that will fall later are frozen until then, and as good as a floor.
	_firm = not ground is RigidBody3D or (ground as RigidBody3D).freeze
	if _firm and frame == _ground_frame:
		# A conveyor has fixed bearings but moving tread. Give the feet
		# the same surface speed as a loose toy or a tumbling body.
		ride = (ground as StaticBody3D).constant_linear_velocity if ground is StaticBody3D else Vector3.ZERO
		return
	ride = (frame * _ground_local - _ground_world) / dt
	if ride.length_squared() < 1e-6 or ride.length_squared() > 625.0:
		ride = Vector3.ZERO
	var heading := atan2(frame.basis.z.x, frame.basis.z.z)
	spin = clampf(angle_difference(_ground_heading, heading), -0.1, 0.1)
	if not _firm:
		(ground as RigidBody3D).apply_force(Vector3.DOWN * 20.0 * Tuning.GRAVITY, _ground_world - ground.global_position)


func _find_ground(before: float) -> void:
	var was := grounded
	var at := global_position
	if flow.y > 0.05:
		if was:
			leave_ground()
		return
	var reach := SNAP if was else 0.01
	_probe.target_position = Vector3(0, -(STEP + GAP + reach), 0)
	_probe.force_shapecast_update()
	_steep = Vector3.ZERO
	if not _probe.is_colliding():
		if was:
			leave_ground()
		return
	var fraction := _probe.get_closest_collision_safe_fraction()
	if fraction <= 0.0:
		if was:
			flow.y = 0.0
		return
	var height := at.y + STEP + GAP - fraction * (STEP + GAP + reach)
	var slope := _probe.get_collision_normal(0)
	if slope.y < 0.995:
		# A slope or the edge of a step: ask what is straight below.
		var hit := look(at + Vector3.UP * (STEP + GAP), at + Vector3.DOWN * 0.35)
		if hit and hit.normal.y < STEEP:
			_steep = hit.normal
			if was:
				leave_ground()
			return
		if hit and absf(hit.position.y - height) < 0.12:
			height = hit.position.y
		slope = hit.normal if hit else Vector3.UP
	if not was and height > before + STEP:
		return
	if not was:
		landing = -flow.y
		fastest = FASTEST
	if absf(height - at.y) > 0.012 and was:
		rise = clampf(rise + height - at.y - ride.y / 120.0, -STEP, STEP)
	elif height > at.y + 0.06:
		rise = clampf(rise + height - at.y, -STEP, STEP)
	flow.y = 0.0
	normal = slope
	grounded = true
	ground = _probe.get_collider(0) as Node3D
	if absf(height - at.y) > 1e-5:
		global_position.y = height
	_ground_world = Vector3(at.x, height, at.z)
	var frame := ground.global_transform
	if frame != _ground_frame:
		_ground_frame = frame
		_ground_back = frame.affine_inverse()
	_ground_local = _ground_back * _ground_world
	var facing := frame.basis.z
	_ground_heading = atan2(facing.x, facing.z)


func _shove(touch: KinematicCollision3D, dt: float) -> void:
	var body := touch.get_collider() as RigidBody3D
	if body == null or body.freeze:
		return
	var into := -touch.get_normal()
	var closing := (velocity + into * 1.2 - body.linear_velocity).dot(into)
	if closing > 0.0:
		var force := minf(closing * body.mass / dt * 0.5, 420.0)
		body.apply_impulse(into * force * dt, touch.get_position() - body.global_position)


func look(from: Vector3, to: Vector3, mask := Layers.WORLD | Layers.PROP) -> Dictionary:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray(_ray)
