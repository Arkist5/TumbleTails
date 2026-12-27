class_name Grip
extends RefCounted
## Paws on things: reaching, latching with joints, hoisting, dragging, tug of war, throwing,
## and hanging from what will not lift. One instance per animal, for both holding and being held.

## The actual timed escape, distinct from a dropped hold or a struggle.
signal countered

const REACH := 1.6
const RISE := 1.45
const PAW_GAP := 0.13
## A paw this close to a thing's skin looks like it is on it.
const TOUCH := 0.07
## Heavier than this is not carried; you hold on to it instead.
const LIGHT := 30.0
const AWAKE_HOLD := 2.6
const FULL_SWING := 0.65
const STRUGGLE := 0.24
const BREAK_FROM := 0.16
const BREAK_UNTIL := 0.42
const BREAK_COST := 15.0

var prey: Fighter
var prop: RigidBody3D
var holder: Fighter
## Off the ground in somebody's paws.
var lifted := false
var clinging := false
## Lending a paw with something an ally already carries.
var helping := false
var part := -1
var swing := 0.0
var age := 0.0

var _f: Fighter
var _lift := 0.0
var _dragging := false
var _want := 0.0
var _resist := 0.0
var _fight := 0.0
var _cool := 0.0
var _knee := 0.0
var _back := 0.0
var _strain := 0.0
var _size := 0.4
var _swayed := 0.0
var _target: Node3D
var _marks: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _pins: Array[RID] = [RID(), RID()]
var _pin_body: Array[RigidBody3D] = [null, null]
var _pin_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _clearing: RigidBody3D
var _clear_in := 0.0
var _ball := SphereShape3D.new()


func _init(fighter: Fighter) -> void:
	_f = fighter
	_ball.radius = 0.62


func run_clocks(dt: float) -> void:
	if not is_instance_valid(prop):
		_forget_gone()
	if _cool > 0.0:
		_cool = maxf(0.0, _cool - dt)
	if _knee > 0.0:
		_knee = maxf(0.0, _knee - dt)
	if _back > 0.0:
		_back = maxf(0.0, _back - dt)
	if _clear_in > 0.0:
		_clear_in -= dt
		if _clear_in <= 0.0:
			_finish_clearing()
	if is_busy() and _f.state != Fighter.State.ACTIVE and _f.state != Fighter.State.HELD and not clinging:
		let_go()


## A new pairing may begin before a long throw's recovery ends, such
## as a practice reset. Call only once both fighters have let go.
func fresh_start() -> void:
	_want = 0.0
	_cool = 0.0
	_back = 0.0
	_knee = 0.0
	_resist = 0.0
	_fight = 0.0
	_target = null


func is_busy() -> bool:
	return prey != null or prop != null


## A fast handoff still needs free paws, stamina, and a press of Grab. The
## moving object checks its reach before offering itself to the receiver.
func can_receive() -> bool:
	return _f.state == Fighter.State.ACTIVE and not is_busy() and not holder and _cool <= 0.0 \
			and not _f.hand.toy and not _f.hand.trap and _f.stamina > 2.0 and _f.flinch <= 0.0 \
			and _f.roll <= 0.0 and not _f.is_guarding() and _f.strikes.move == &"" and _f.strikes.windup <= 0.0


func catch_prop(thing: RigidBody3D) -> bool:
	if not can_receive() or not _f.is_held(Fighter.GRAB) or _who_holds(thing):
		return false
	_latch(thing)
	return true


## A held thing that has been freed counts as null, so is_busy() alone would never let go of it.
func _forget_gone() -> void:
	prop = null
	if prey:
		return
	_unpin(0)
	_unpin(1)
	if not clinging:
		return
	clinging = false
	if _f.state == Fighter.State.HANGING:
		_f.regain(0.2, _f.body.mean_velocity())


## Nothing held, and the arms are back from reaching.
func is_idle() -> bool:
	return prey == null and prop == null and _want <= 0.0


func target() -> Node3D:
	if prey:
		return prey
	return prop if is_instance_valid(prop) else null


func is_overhead() -> bool:
	return prey != null and not _dragging and _hoist() > 0.6


func is_reaching() -> bool:
	return _want > 0.0 and not is_busy()


## 0 hugged in front, 1 overhead.
func carry() -> float:
	if prey:
		return 0.0 if _dragging or prey.grip.prey == _f else _hoist()
	if not prop or clinging or _size <= 0.42:
		return 0.0
	if _is_shared(prop):
		return float(prop.call(&"hoist")) if not helping and prop.has_method(&"hoist") else 0.0
	return smoothstep(0.02, 0.4, age)


## How hard this animal is struggling in somebody's paws, 0 to 1.
func fight() -> float:
	return clampf(maxf(_resist, _fight), 0.0, 1.0)


func _hoist() -> float:
	return smoothstep(0.15, 0.63, _lift)


# --- reaching ---

func tick(dt: float) -> void:
	if is_busy():
		_hold(dt)
	elif _f.is_held(Fighter.GRAB) and _cool <= 0.0 and _f.stamina > 2.0:
		_seek(dt)
	else:
		_target = null
		_want = maxf(0.0, _want - dt * 8.0)


func _seek(dt: float) -> void:
	_want = minf(1.0, _want + dt * 14.0)
	_target = _choose()
	if _target == null:
		var ahead := _f.driver.global_position + _f.forward() * 0.62 + Vector3.UP * 0.82
		_marks = [ahead + _f.left() * 0.2, ahead - _f.left() * 0.2]
		return
	var b := _target as Fighter
	if b:
		var hand := _f.driver.global_position + _f.forward() * 0.6 + Vector3.UP * (0.3 if _f.is_held(Fighter.KICK) else 0.85)
		part = _pick_part(b, hand)
		var core := b.body.core_point(part, hand)
		_mark_sides(core, b.body.radius(part))
	else:
		var thing := _target as RigidBody3D
		_mark_sides(_surface(thing, _f.center()), 0.05)
	var middle := (_marks[0] + _marks[1]) * 0.5
	var gap := middle - _f.center()
	gap.y = 0.0
	if gap.length() > 0.55 and _f.driver.grounded:
		# Lean into the last bit of reach, so the paws really arrive.
		_f.driver.flow += gap.normalized() * 30.0 * dt
	var near := minf(_f.body.tip(Ragdoll.PAW_L).distance_to(_marks[0]), _f.body.tip(Ragdoll.PAW_R).distance_to(_marks[1]))
	if _want >= 1.0 and near < PAW_GAP + 0.1:
		_latch(_target)


func _choose() -> Node3D:
	var from := _f.driver.global_position
	var ahead := _f.forward()
	var best: Node3D
	var least := INF
	for b in Fighter.all:
		if b == _f or b.state == Fighter.State.OUT or b.state == Fighter.State.RECOVERING or b.safe > 0.0 or b.hand.trap or _f.is_ally(b):
			continue
		if b.grip.holder or (b.grip.prey and b.grip.prey != _f and b.grip.prey.grip.prey == b):
			continue
		var gap := b.center() - _f.center()
		var tall := absf(gap.y)
		gap.y = 0.0
		var distance := gap.length()
		var facing := gap.normalized().dot(ahead)
		if distance > REACH or tall > RISE or facing < 0.1:
			continue
		var score := distance - facing * 0.42
		if score < least:
			least = score
			best = b
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _ball
	query.collision_mask = Layers.PROP
	query.transform = Transform3D(Basis.IDENTITY, from + ahead * 0.55 + Vector3.UP * (0.8 if _f.driver.grounded else 1.15))
	for found in _f.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var thing := found.collider as RigidBody3D
		if thing == null or thing is Toy or thing == _f.driver.ground and thing.mass > LIGHT or thing.is_in_group(&"no_grab"):
			continue
		if thing.has_method(&"may_grab") and not thing.call(&"may_grab", _f):
			continue
		var other := _who_holds(thing)
		if other and other.team == _f.team and _f.team >= 0 and not _is_shared(thing):
			continue
		var gap := _surface(thing, _f.center()) - _f.center()
		var flat := Vector3(gap.x, 0, gap.z)
		if flat.length() > 0.2 and flat.normalized().dot(ahead) < 0.1:
			continue
		var score := flat.length() + 0.35 + absf(gap.y) * 0.3
		if score < least:
			least = score
			best = thing
	return best


static func _who_holds(thing: RigidBody3D) -> Fighter:
	for a in Fighter.all:
		if a.grip.prop == thing and not a.grip.clinging and not a.grip.helping:
			return a
	return null


## Things a whole side may carry together. They have pace(), carried_at() and toil().
static func _is_shared(thing: RigidBody3D) -> bool:
	return thing != null and thing.is_in_group(&"shared")


## What the load leaves of the ordinary carrying pace.
func burden() -> float:
	return prop.call(&"pace") if is_instance_valid(prop) and _is_shared(prop) and not clinging else 1.0


func _pick_part(b: Fighter, hand: Vector3) -> int:
	if _f.is_held(Fighter.KICK):
		return Ragdoll.FOOT_L if b.body.bodies[Ragdoll.FOOT_L].global_position.distance_to(hand) < b.body.bodies[Ragdoll.FOOT_R].global_position.distance_to(hand) else Ragdoll.FOOT_R
	var best := Ragdoll.CHEST
	var least := INF
	for i in Ragdoll.COUNT:
		var gap := b.body.core_point(i, hand).distance_to(hand) - b.body.radius(i)
		if i == Ragdoll.HEAD:
			gap += 0.25
		if gap < least:
			least = gap
			best = i
	return best


func _mark_sides(core: Vector3, radius: float) -> void:
	var toward := _f.driver.global_position + Vector3.UP * 0.9 - core
	toward = toward.normalized() * radius * 0.75
	var across := _f.left() * maxf(0.07, radius * 0.72)
	_marks = [core + toward + across, core + toward - across]


## Closest point on a thing's skin, near enough for paws.
static func _surface(thing: RigidBody3D, to: Vector3) -> Vector3:
	var best := thing.global_position
	var least := INF
	for child in thing.get_children():
		var node := child as CollisionShape3D
		if node == null or node.shape == null:
			continue
		var frame := node.global_transform
		var local := frame.affine_inverse() * to
		var on := Vector3.ZERO
		if node.shape is BoxShape3D:
			var half := (node.shape as BoxShape3D).size * 0.5
			on = local.clamp(-half, half)
		elif node.shape is SphereShape3D:
			on = local.limit_length((node.shape as SphereShape3D).radius)
		elif node.shape is CapsuleShape3D or node.shape is CylinderShape3D:
			var tall: float = node.shape.height * 0.5
			var wide: float = node.shape.radius
			var ring := Vector2(local.x, local.z).limit_length(wide)
			on = Vector3(ring.x, clampf(local.y, -tall, tall), ring.y)
		else:
			var box := node.shape.get_debug_mesh().get_aabb()
			on = local.clamp(box.position, box.end)
		var at := frame * on
		if at.distance_to(to) < least:
			least = at.distance_to(to)
			best = at
	return best


static func _extent(thing: RigidBody3D) -> float:
	var size := 0.2
	for child in thing.get_children():
		var node := child as CollisionShape3D
		if node and node.shape:
			if node.shape is SphereShape3D:
				size = maxf(size, (node.shape as SphereShape3D).radius)
			elif node.shape is BoxShape3D:
				var box := (node.shape as BoxShape3D).size
				size = maxf(size, (box.x + box.y + box.z) / 6.0)
			else:
				size = maxf(size, node.shape.get_debug_mesh().get_aabb().size.length() * 0.3)
	return size


# --- latching ---

func _latch(what: Node3D) -> void:
	_want = 1.0
	age = 0.0
	_lift = 0.0
	swing = 0.0
	_strain = 0.0
	_swayed = 0.0
	_finish_clearing()
	var b := what as Fighter
	if b:
		prey = b
		_dragging = b.is_limp() and part >= Ragdoll.THIGH_L
		if b.state == Fighter.State.HANGING:
			b.ledge.drop()
			b.grip.let_go()
			b.regain(0.2, Vector3.ZERO)
		if not b.is_limp():
			b.strikes.cancel()
			if b.grip.prey != _f:
				b.grip.let_go()
				b.state = Fighter.State.HELD
				b.grip.lifted = false
		b.grip.holder = _f
		b.grip._resist = 0.0
		b.grip._fight = 0.0
		_pin_both(b.body.bodies[part])
	else:
		prop = what as RigidBody3D
		_size = _extent(prop)
		var other := _who_holds(prop) if prop else null
		helping = other != null and other != _f and _f.is_ally(other) and _is_shared(prop)
		if other and other != _f and not helping:
			other.grip.let_go()
		prop = what as RigidBody3D
		prop.sleeping = false
		clinging = (not _f.driver.grounded or _is_anchored(prop)) and not _is_shared(prop)
		if not clinging:
			_ignore(prop, true)
			_unpin(0)
			_unpin(1)
		else:
			_pin_both(prop)
		if clinging and not _f.driver.grounded:
			_start_dangling()
	Bus.grabbed.emit(_f, what)


static func _is_anchored(thing: RigidBody3D) -> bool:
	return thing.mass > LIGHT or thing.freeze or thing.is_in_group(&"hang")


func _pin_both(to: RigidBody3D) -> void:
	for i in 2:
		_pin(i, to, _marks[i])


## A real joint between paw and whatever it touched. A paw that is not there yet stays free.
func _pin(i: int, to: RigidBody3D, at: Vector3) -> void:
	_unpin(i)
	_pin_body[i] = to
	_pin_at[i] = to.global_transform.affine_inverse() * at
	var paw := _f.body.bodies[Ragdoll.PAW_L + i]
	var tip := _f.body.tip(Ragdoll.PAW_L + i)
	if tip.distance_to(at) > PAW_GAP + 0.12:
		return
	var joint := PhysicsServer3D.joint_create()
	PhysicsServer3D.joint_make_pin(joint, paw.get_rid(), paw.global_transform.affine_inverse() * tip, to.get_rid(), to.global_transform.affine_inverse() * tip)
	PhysicsServer3D.joint_disable_collisions_between_bodies(joint, true)
	_pin_at[i] = to.global_transform.affine_inverse() * tip
	_pins[i] = joint
	to.tree_exiting.connect(_loses(i))


## A joint has to go before what it holds. Freed after a toy that vanished, it takes the whole game down.
func _loses(i: int) -> Callable:
	return _lose_left if i == 0 else _lose_right


func _lose_left() -> void:
	_unpin(0)


func _lose_right() -> void:
	_unpin(1)


func _unpin(i: int) -> void:
	if _pins[i].is_valid():
		PhysicsServer3D.free_rid(_pins[i])
	if is_instance_valid(_pin_body[i]) and _pin_body[i].tree_exiting.is_connected(_loses(i)):
		_pin_body[i].tree_exiting.disconnect(_loses(i))
	_pins[i] = RID()
	_pin_body[i] = null


func _ignore(thing: RigidBody3D, on: bool) -> void:
	_f.driver.ignore(thing, on)
	for b in _f.body.bodies:
		if on:
			b.add_collision_exception_with(thing)
		else:
			b.remove_collision_exception_with(thing)


func _finish_clearing() -> void:
	_clear_in = 0.0
	if is_instance_valid(_clearing):
		_ignore(_clearing, false)
	_clearing = null


## Drop whatever is held, or stop hanging. Safe to call at any time.
func let_go(cool := 0.24, quiet := false) -> void:
	_unpin(0)
	_unpin(1)
	if not is_busy():
		return
	var was := target()
	var loose := prey
	var thing := prop
	prey = null
	prop = null
	part = -1
	swing = 0.0
	_lift = 0.0
	_dragging = false
	helping = false
	_target = null
	_cool = maxf(_cool, cool)
	if loose and is_instance_valid(loose):
		loose.grip.holder = null
		loose.grip._set_down()
	if thing and is_instance_valid(thing) and not clinging:
		_clearing = thing
		_clear_in = 0.35
	if clinging:
		clinging = false
		if _f.state == Fighter.State.HANGING:
			_f.regain(0.2, _f.body.mean_velocity())
	if not quiet and is_instance_valid(was):
		Bus.released.emit(_f, was)


## Let go of by the holder: back on your feet, or tumbling if you were in the air.
func _set_down() -> void:
	var was := lifted
	lifted = false
	if _f.state != Fighter.State.HELD:
		return
	if was:
		_f.hurt.tumble(0.12)
	else:
		_f.state = Fighter.State.ACTIVE


# --- holding ---

func _hold(dt: float) -> void:
	age += dt
	var what := target()
	if not is_instance_valid(what):
		prey = null
		prop = null
		clinging = false
		return
	if not _f.is_held(Fighter.GRAB) or _f.stamina <= 0.0:
		let_go()
		return
	if _f.is_tapped(Fighter.PUNCH):
		_throw()
		return
	var move := _f.stick()
	if move.length() > 0.5 and move.normalized().dot(_f.forward()) < -0.35:
		_back = 0.3
	if prey:
		_hold_fighter(dt)
	elif clinging:
		_tether_to(prop, dt)
		_f.spend(4.0 * dt)
	elif helping:
		_help(dt)
	else:
		_carry_prop(dt)


func _hold_fighter(dt: float) -> void:
	var b := prey
	if b.state == Fighter.State.OUT or b.center().distance_to(_f.center()) > 2.4:
		let_go()
		return
	if b.grip.prey == _f:
		_tug(dt)
		return
	if _f.is_tapped(Fighter.HEADBUTT) and not b.is_limp():
		_knee_them()
	if _f.is_tapped(Fighter.KICK):
		_dragging = not _dragging
		_unpin(0)
		_unpin(1)
		if _dragging and part < Ragdoll.THIGH_L:
			part = _pick_leg(b)
	var awake := not b.is_limp()
	var resist := b.grip._resist if awake else 0.0
	_lift += dt * (1.0 - 0.62 * resist)
	if _dragging:
		_lift = minf(_lift, 0.3)
	var swinging := _f.intent.run and (_dragging or _hoist() > 0.5)
	swing = clampf(swing + (dt * (0.66 + absf(_f.turn) * 0.095) if swinging else -dt * 1.05), 0.0, 1.0)
	_f.spend(dt * ((18.0 if awake else 10.0) + swing * 11.0))
	if awake and not b.grip.lifted:
		if _lift < 0.2:
			_pull_together(b, 0.86, 60.0, 9.0, dt)
			_keep_pins()
			return
		b.grip.lifted = true
		b.go_loose()
		b.body.can_kick(true)
	if _dragging:
		_drag(dt)
	else:
		_raise(dt, resist)
	# What the arms do to the rival, the rival does back.
	var pull := (b.body.mean_velocity() - _f.driver.flow) * (1.0 - exp(-(1.2 + 2.0 * swing) * dt))
	_f.driver.flow += Vector3(pull.x, 0, pull.z)
	if awake and age > AWAKE_HOLD:
		_cool = 0.8
		let_go(0.8)


func _pick_leg(b: Fighter) -> int:
	var here := _f.center()
	return Ragdoll.FOOT_L if b.body.bodies[Ragdoll.FOOT_L].global_position.distance_to(here) < b.body.bodies[Ragdoll.FOOT_R].global_position.distance_to(here) else Ragdoll.FOOT_R


## Laid across the top of the head, belly down, limbs hanging either side of the paws.
func _raise(dt: float, resist: float) -> void:
	var up := _hoist()
	var o := _f.driver.global_position
	var ahead := _f.forward()
	var left := _f.left()
	var top := lerpf(0.55, 1.88 - 0.55 * swing, up * (1.0 - 0.18 * resist))
	var out := lerpf(0.92, 0.06, up) + 0.85 * swing
	var middle := o + ahead * out + Vector3.UP * top + left * sin(age * 8.0) * swing * 0.7
	var firm := 0.1 + 0.42 * up
	var body := prey.body
	_haul(body, Ragdoll.CHEST, middle - left * 0.15, firm, dt)
	_haul(body, Ragdoll.HIPS, middle + left * 0.15, firm, dt)
	_grab_what_hangs(up)


## Walk off with a leg: the foot stays in the paws like the end of a rope, the rest follows.
func _drag(dt: float) -> void:
	var body := prey.body
	var o := _f.driver.global_position
	var foot := body.bodies[part].global_position
	var line := foot - o
	line.y = 0.0
	line = line.normalized() if line.length() > 0.05 else _f.forward()
	var goal := o + line * (0.62 + swing * 0.35) + Vector3.UP * (0.62 + swing * 0.45)
	if swing > 0.05:
		# Round and round by the ankle.
		goal = o + _f.forward() * (0.7 + swing * 0.3) + Vector3.UP * (0.7 + swing * 0.4)
		_f.facing = wrapf(_f.facing + swing * 7.0 * dt, -PI, PI)
	_haul(body, part, goal, 0.45, dt)
	var core := body.core_point(part, o + Vector3.UP * 0.9)
	_mark_sides(core, body.radius(part))
	if not _pins[0].is_valid() and age > 0.1:
		_pin_both(body.bodies[part])
	_keep_pins()


func _haul(body: Ragdoll, which: int, goal: Vector3, firm: float, _dt: float) -> void:
	var b := body.bodies[which]
	b.sleeping = false
	var want := ((goal - b.global_position) * 13.0).limit_length(8.5) + _f.driver.flow + _f.driver.ride
	b.linear_velocity = b.linear_velocity.lerp(want, firm)


## Each paw takes whichever part of the body hangs nearest to it.
func _grab_what_hangs(up: float) -> void:
	var body := prey.body
	for i in 2:
		var shoulder := _f.body.bodies[Ragdoll.ARM_L + i].global_position
		var hand := shoulder + Vector3.UP * 0.42 + _f.left() * (0.16 if i == 0 else -0.16)
		if up < 0.9:
			hand = body.bodies[Ragdoll.HIPS if i == 0 else Ragdoll.CHEST].global_position
		var which := body.nearest_part(hand)
		var core := body.core_point(which, hand)
		_marks[i] = core + (hand - core).limit_length(body.radius(which) * 0.8)
		if _pins[i].is_valid() and (_pin_body[i] != body.bodies[which] and age > 0.7 and _swayed <= 0.0):
			_unpin(i)
			_swayed = 0.4
	_swayed = maxf(0.0, _swayed - 1.0 / 120.0)
	if up >= 0.95:
		for i in 2:
			if not _pins[i].is_valid():
				var which := body.nearest_part(_marks[i])
				_pin(i, body.bodies[which], _marks[i])
	else:
		_unpin(0)
		_unpin(1)
	_keep_pins()


## A pinned paw aims where its joint is; a joint pulled too far has slipped.
func _keep_pins() -> void:
	for i in 2:
		if not _pins[i].is_valid() or not is_instance_valid(_pin_body[i]):
			continue
		var at := _pin_body[i].global_transform * _pin_at[i]
		_marks[i] = at
		var arm := _f.body
		if arm.tip(Ragdoll.PAW_L + i).distance_to(at) > 0.22 or maxf(arm.joint_gap(Ragdoll.PAW_L + i), arm.joint_gap(Ragdoll.ARM_L + i)) > 0.1:
			_unpin(i)


## A damped spring between two standing animals; each feels half.
func _pull_together(b: Fighter, length: float, stiff: float, damping: float, dt: float, most := 50.0) -> void:
	var gap := b.driver.global_position - _f.driver.global_position
	gap.y = 0.0
	var line := gap.normalized() if gap.length() > 0.01 else _f.forward()
	var force := line * (length - gap.length()) * stiff
	var ease := (_f.driver.flow - b.driver.flow) * damping
	force += Vector3(ease.x, 0, ease.z)
	force = force.limit_length(most)
	_f.driver.flow -= force * dt
	b.driver.flow += force * dt


## Both have hold of each other: plant your feet and pull.
func _tug(dt: float) -> void:
	_f.spend(12.0 * dt)
	# Stiffer than two people walking apart, so only a break or a throw ends it.
	if _f.get_instance_id() < prey.get_instance_id():
		_pull_together(prey, 0.95, 200.0, 8.0, dt, 140.0)
	var move := _f.stick()
	if _f.driver.grounded and _f.stamina > 1.0:
		_f.driver.flow += move * dt * 14.0
		_f.spend(move.length() * dt * 6.0)
	var gap := prey.driver.global_position - _f.driver.global_position
	_f.facing = lerp_angle(_f.facing, atan2(gap.x, gap.z), 1.0 - exp(-14.0 * dt))
	_keep_pins()


func _knee_them() -> void:
	if _knee > 0.0 or _f.stamina < 8.0:
		return
	_knee = 0.42
	age += 0.3
	_lift += 0.12
	prey.hurt.gather = minf(10.4, prey.hurt.gather + 2.6)
	prey.grip._resist *= 0.4
	prey.body.strike(Ragdoll.CHEST, prey.center(), _f.forward() * 2.4 + Vector3.UP * 1.6)
	prey.spend(5.0)
	_f.spend(7.0)
	_f.motion.play(&"knee", 1)
	Bus.swung.emit(_f, &"knee")


## Under the other side of what an ally carries. If they let go, it is mine.
func _help(dt: float) -> void:
	var lead := _who_holds(prop)
	if lead == null or not _f.is_ally(lead):
		helping = false
		age = 0.0
		return
	var gap := prop.global_position - _f.driver.global_position
	gap.y = 0.0
	if gap.length() > 2.3 or absf(prop.global_position.y - _f.center().y) > 1.8:
		let_go()
		return
	var line := gap.normalized() if gap.length() > 0.05 else _f.forward()
	var pull := line * (gap.length() - 0.42 - _size) * 60.0 + (lead.driver.flow - _f.driver.flow) * 5.0
	pull.y = 0.0
	_f.driver.flow += pull.limit_length(60.0) * dt
	_f.spend(float(prop.call(&"toil")) * dt)
	for i in 2:
		var shoulder := _f.body.bodies[Ragdoll.ARM_L + i].global_position
		_marks[i] = _surface(prop, shoulder + _f.left() * (0.12 if i == 0 else -0.12) + Vector3.DOWN * 0.25)


func _carry_prop(dt: float) -> void:
	var o := _f.driver.global_position
	var up := smoothstep(0.02, 0.4, age)
	var big := _size > 0.42
	var goal := o + _f.forward() * (0.12 if big else 0.34 + _size) + Vector3.UP * (1.41 + _size if big else 1.0)
	goal = goal.lerp(o + _f.forward() * (0.6 + _size) + Vector3.UP * 0.7, 1.0 - up)
	var shared := _is_shared(prop)
	swing = clampf(swing + (dt * 0.75 if _f.intent.run and not shared else -dt * 1.05), 0.0, 1.0)
	goal += Vector3.UP * 0.12 * swing - _f.forward() * 0.2 * swing
	if shared:
		goal = prop.call(&"carried_at", _f)
	var off := goal - prop.global_position
	var want := (off * 14.0).limit_length(9.0) + _f.driver.flow + _f.driver.ride
	# Only as strong as an animal: something chained down will not come along.
	var change := (want - prop.linear_velocity).limit_length(110.0 * dt * minf(1.0, 12.0 / prop.mass))
	prop.linear_velocity += change + Vector3.UP * Tuning.GRAVITY * dt * prop.gravity_scale
	prop.angular_velocity = prop.angular_velocity.lerp(_squaring(prop.global_basis) * 9.0, 1.0 - exp(-14.0 * dt))
	_f.spend((float(prop.call(&"toil")) if shared else 4.0 + minf(prop.mass, 30.0) * 0.25 + swing * 6.0) * dt)
	_strain = _strain + dt if off.length() > 0.55 and age > 0.4 else 0.0
	if _strain > 0.35 and shared:
		# Stuck behind a wall: he slips out of the paws.
		if _strain > 0.9:
			let_go()
			return
	elif _strain > 0.35:
		clinging = true
		_ignore(prop, false)
		_pin_both(prop)
		return
	for i in 2:
		if _pins[i].is_valid():
			continue
		var out := _f.left() * (0.12 if i == 0 else -0.12)
		var shoulder := _f.body.bodies[Ragdoll.ARM_L + i].global_position
		_marks[i] = _surface(prop, shoulder + out + Vector3.DOWN * (0.0 if big else 0.1))
		if up >= 1.0 and _f.body.tip(Ragdoll.PAW_L + i).distance_to(_marks[i]) < TOUCH:
			_pin(i, prop, _marks[i])
	_keep_pins()


## The turn that brings a thing's nearest faces level and square to the holder.
func _squaring(basis: Basis) -> Vector3:
	return _nearest_axis(basis, Vector3.UP).cross(Vector3.UP) + Vector3.UP * _nearest_axis(basis, _f.forward()).cross(_f.forward()).y


static func _nearest_axis(basis: Basis, way: Vector3) -> Vector3:
	var best := way
	var most := 0.0
	for i in 3:
		var axis := basis[i].normalized()
		var along := axis.dot(way)
		if absf(along) > most:
			most = absf(along)
			best = axis * signf(along)
	return best


## Standing with paws on something that will not lift: pull it, or be pulled by it.
func _tether_to(thing: RigidBody3D, dt: float) -> void:
	if not _f.driver.grounded:
		_start_dangling()
		return
	_keep_pins()
	var at := (_marks[0] + _marks[1]) * 0.5
	var gap := at - (_f.driver.global_position + Vector3.UP * 0.9)
	var over := gap.length() - 0.72
	if over > 0.9:
		let_go()
		return
	if over <= 0.0:
		return
	var line := gap.normalized()
	var force := minf(over * 420.0, 260.0)
	_f.driver.flow += Vector3(line.x, 0, line.z) * force / 20.0 * dt
	thing.sleeping = false
	thing.apply_force(-line * force, at - thing.global_position)
	if line.y > 0.55 and over > 0.12:
		_start_dangling()


# --- hanging from something ---

func _start_dangling() -> void:
	if _f.state == Fighter.State.HANGING:
		return
	var speed := _f.velocity()
	_f.go_loose()
	_f.body.can_kick(true)
	_f.state = Fighter.State.HANGING
	for b in _f.body.bodies:
		b.linear_velocity = speed
	for i in 2:
		if not _pins[i].is_valid():
			_pin(i, prop, _surface(prop, _f.body.tip(Ragdoll.PAW_L + i)))


func dangle(dt: float) -> void:
	var hips := _f.body.bodies[Ragdoll.HIPS]
	_f.driver.global_position = hips.global_position + Vector3.DOWN * 0.5
	if not is_instance_valid(prop) or not _f.is_held(Fighter.GRAB) or _f.stamina <= 0.0 or not (_pins[0].is_valid() or _pins[1].is_valid()):
		let_go(0.35)
		return
	age += dt
	_f.spend(7.0 * dt)
	for i in 2:
		if _pins[i].is_valid() and _f.body.tip(Ragdoll.PAW_L + i).distance_to(prop.global_transform * _pin_at[i]) > 0.4:
			_unpin(i)
	var move := _f.stick()
	if move.length() > 0.05:
		for b in _f.body.bodies:
			b.linear_velocity += move * 7.0 * dt
		_f.turn_toward(atan2(move.x, move.z), dt * 0.5)
	if _f.is_tapped(Fighter.JUMP):
		var speed := _f.body.mean_velocity()
		let_go(0.45)
		_f.driver.flow = Vector3(speed.x, maxf(speed.y, 0.0) + 6.6, speed.z) + move * 1.8
		Bus.jumped.emit(_f)


# --- being held ---

## Let the badge anticipate the lift. The actual guard tap still has
## to land in the short interval after the paws catch.
func can_break(preview := false) -> bool:
	return _f.state == Fighter.State.HELD and is_instance_valid(holder) and _f.stamina >= BREAK_COST \
			and holder.grip.age <= BREAK_UNTIL and (preview or holder.grip.age >= BREAK_FROM)


func struggle(dt: float) -> void:
	if holder == null or not is_instance_valid(holder):
		lifted = false
		_f.hurt.tumble(0.1)
		return
	var who := holder
	if lifted:
		_f.driver.global_position = _f.body.bodies[Ragdoll.HIPS].global_position + Vector3.DOWN * 0.5
	# A block timed to the lift breaks it at once.
	if _f.is_tapped(Fighter.GUARD) and can_break():
		_f.spend(BREAK_COST)
		_break_free(who, 4.0)
		countered.emit()
		return
	_fight = maxf(0.0, _fight - dt * 0.35)
	if _f.is_tapped(Fighter.JUMP | Fighter.HEADBUTT | Fighter.PUNCH):
		_fight += STRUGGLE * (1.0 if _f.stamina > 5.0 else 0.5) * (1.25 if who.stamina < 30.0 else 1.0)
		_f.spend(3.0)
		if lifted:
			var body := _f.body
			body.strike(Ragdoll.CHEST, _f.center(), Vector3(randf_range(-1, 1), 0.7, randf_range(-1, 1)) * 2.4)
			for i in range(Ragdoll.THIGH_L, Ragdoll.COUNT):
				body.strike(i, body.bodies[i].global_position, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 3.0)
	if _f.is_tapped(Fighter.KICK):
		who.hurt.gather = minf(10.4, who.hurt.gather + 3.0)
		who.driver.flow -= who.forward() * 1.36
		who.spend(10.0)
		_fight += STRUGGLE * 0.6
	if _fight >= 1.0:
		_break_free(who, 3.0)
		return
	if lifted:
		return
	# Still standing: lean away from them, or take hold as well.
	var move := _f.stick()
	var away := _f.global_position - who.global_position
	away.y = 0.0
	away = away.normalized()
	var effort := clampf(move.dot(away), 0.0, 1.0)
	_resist += (effort - _resist) * (1.0 - exp(-18.0 * dt))
	if _f.stamina > 1.0 and move.length() > 0.05:
		_f.spend(7.0 * dt)
		_f.driver.flow += move * 17.0 * dt
	var brake := exp(-6.0 * dt)
	_f.driver.flow.x *= brake
	_f.driver.flow.z *= brake
	_f.facing = lerp_angle(_f.facing, atan2(-away.x, -away.z), 1.0 - exp(-8.0 * dt))
	if _f.is_held(Fighter.GRAB) and _cool <= 0.0 and who.center().distance_to(_f.center()) < 1.5:
		_grab_back(who)


func _grab_back(who: Fighter) -> void:
	_f.state = Fighter.State.ACTIVE
	prey = who
	who.grip.holder = _f
	part = Ragdoll.CHEST
	age = 0.0
	_want = 1.0
	_lift = 0.0
	_mark_sides(who.center(), who.body.radius(Ragdoll.CHEST))
	_pin_both(who.body.bodies[Ragdoll.CHEST])
	Bus.grabbed.emit(_f, who)


func _break_free(who: Fighter, speed: float) -> void:
	var away := _f.center() - who.center()
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else -who.forward()
	who.grip.let_go(0.8)
	_f.regain(0.16, away * speed + Vector3.UP * 4.6)
	_f.grace = maxf(_f.grace, 0.3)
	_cool = 0.3
	who.flinch = 0.32
	who.driver.flow -= away * 3.0


## The nap ran out while being carried: now they can fight it.
func wake_in_arms() -> void:
	_f.state = Fighter.State.HELD
	lifted = true
	_fight = 0.0
	_f.body.can_kick(true)
	holder.grip.age = maxf(0.0, AWAKE_HOLD - 1.3)


# --- throwing ---

func _throw() -> void:
	if clinging or helping:
		let_go()
		return
	var way := _throw_line()
	var speed := clampf(_f.driver.flow.dot(way), 0.0, 5.0)
	var tired := 0.65 + 0.0035 * _f.stamina
	if prop:
		_throw_prop(way, speed, tired)
		return
	var b := prey
	var set_ := 1.0 if b.is_limp() else maxf(0.45 * _hoist(), minf(1.0, swing / FULL_SWING))
	if _hoist() > 0.9:
		set_ = 1.0
	var out := (10.2 * (0.62 + 0.38 * set_) * (1.0 + 0.3 * swing)) * tired + speed * 0.3
	var up := 3.4 + 1.9 * set_ + 1.3 * swing
	if _dragging and swing < 0.3:
		out *= 0.75
	var power := 6.1 + 3.4 * set_ + 1.3 * swing
	var seconds := 0.0
	if set_ > 0.7:
		seconds = lerpf(Tuning.KO_SHORT, Tuning.KO_LONG, 0.35 * swing)
	if _f.is_held(Fighter.JUMP):
		out *= 0.12
		up = 8.4 + 1.8 * set_
	elif _back > 0.0:
		out *= 0.55
	_f.spend(14.0)
	b.grip.holder = null
	b.grip.lifted = false
	prey = null
	_dragging = false
	swing = 0.0
	part = -1
	_unpin(0)
	_unpin(1)
	_cool = 0.52
	_want = 0.0
	var style := &"throw_up" if _f.is_held(Fighter.JUMP) else &"throw_back" if _back > 0.0 else &"throw_forward"
	var over := Vector3(way.z, 0, -way.x)
	b.hurt.thrown(_f, way * out + Vector3.UP * up, over * (3.0 + power * 0.35), seconds)
	Crowd.launch(b, _f)
	_f.driver.flow -= way * 1.4
	_f.motion.play(style, 1)
	Bus.thrown.emit(_f, b, power)


func _throw_prop(way: Vector3, speed: float, tired: float) -> void:
	var thing := prop
	var load_ := clampf(10.0 / maxf(thing.mass, 1.0), 0.45, 1.3)
	var out := 11.0 * minf(1.0, 0.55 + 0.45 * load_) * tired * (1.0 + 0.4 * swing) + speed * 0.5
	var up := 3.8 + 1.6 * swing
	if _is_shared(thing):
		# A short lob by default. A clean pass can use a different arc on Bus.thrown.
		out *= 0.25 + 0.4 * minf(1.0, float(thing.call(&"pace")))
	_f.spend(14.0)
	prop = null
	_clearing = thing
	_clear_in = 0.35
	_unpin(0)
	_unpin(1)
	_cool = 0.4
	_want = 0.0
	thing.sleeping = false
	thing.linear_velocity = way * out + Vector3.UP * up
	thing.angular_velocity = Vector3(way.z, 0, -way.x) * 5.0
	Crowd.launch(thing, _f)
	_f.driver.flow -= way * 0.9
	_f.motion.play(&"throw_forward", 1)
	Bus.thrown.emit(_f, thing, out)
	swing = 0.0


## Where we face, eased toward a rival who is nearly on that line.
func _throw_line() -> Vector3:
	var way := _f.forward()
	var move := _f.stick()
	if _back > 0.0 and move.length() > 0.5:
		return move.normalized()
	if _f.is_bot:
		return way
	var best := 0.3
	var yaw := _f.facing
	for b in Fighter.all:
		if b == _f or b == prey or b.state == Fighter.State.OUT or _f.is_ally(b):
			continue
		var gap := b.center() - _f.center()
		var distance := Vector2(gap.x, gap.z).length()
		var off := angle_difference(_f.facing, atan2(gap.x, gap.z))
		if distance > 1.5 and distance < 9.0 and absf(off) < best:
			best = absf(off)
			yaw = _f.facing + off * 0.85
	return Vector3(sin(yaw), 0, cos(yaw))


# --- arms ---

func bend() -> void:
	if _want <= 0.001 or clinging and _f.state == Fighter.State.HANGING:
		return
	var body := _f.body
	for i in 2:
		var out := _f.left() * (1.0 if i == 0 else -1.0)
		body.reach(Ragdoll.ARM_L + i, _marks[i], _want, out * 0.8 + Vector3.DOWN * 0.5 - _f.forward() * 0.3)
		if _pins[i].is_valid():
			# Leave the joint in charge and only help it.
			body.slack[Ragdoll.ARM_L + i] = 0.6
			body.slack[Ragdoll.PAW_L + i] = 0.7
