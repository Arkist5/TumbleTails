class_name ToyHand
extends RefCounted
## What toys do to one animal: the one in its paw, and the bubble, cream and flattening it may be
## suffering. The Fighter asks a few questions here; without a toy every answer is "as usual".

const FLAT := 0.2
## Seconds of springing back into shape after being flat.
const SPRING := 0.5

var toy: Toy
## The bubble or the ice this animal is caught in.
var trap: ToyTrap
## Seconds left with a face full of cream.
var creamed := 0.0

## Seconds left of standing on something slippery.
var slick := 0.0

var _f: Fighter
var _right := -1
var _forearm := -1
var _head := -1
var _paw_fit := Basis.IDENTITY
## The press that picked it up must end before the button means anything else.
var _let_go := true
var _flat := 0.0
var _splat: MeshInstance3D
var _wobble := 0.0
var _wearing: StringName = &""
# Kinds this one has used before, and a toy lying in reach: for the button shown beside a player.
var _knows := {}
var _in_reach := false
var _look_in := 0.0


func _init(fighter: Fighter) -> void:
	_f = fighter


func reset() -> void:
	if toy:
		toy.fall_apart(true)
	toy = null
	if is_instance_valid(trap):
		trap.pop(true)
	trap = null
	creamed = 0.0
	slick = 0.0
	_flat = 0.0
	_wear()
	_drop_cream()


## The toy left on its own account.
func forget(which: Toy) -> void:
	if toy == which:
		toy = null
		_wear()


# ---- Every tick -------------------------------------------------------------------------

func tick(dt: float) -> void:
	if creamed > 0.0:
		creamed -= dt
		_wobble += dt
		if _f.tapped:
			creamed -= ToyTuning.PIE.wipe
		if creamed <= 0.0:
			_wiped()
	if _flat > 0.0:
		_flat = maxf(0.0, _flat - dt)
	if slick > 0.0:
		slick -= dt
	if not _f.is_held(Fighter.GRAB):
		_let_go = true
	if toy and (_f.state == Fighter.State.KNOCKED_OUT or trap):
		drop()
	if _f.state == Fighter.State.ACTIVE and _f.is_held(Fighter.GRAB) and _wants_one():
		_look_for_one()
	if toy == null:
		_look_in -= dt
		if _look_in <= 0.0 and not _f.is_bot:
			_look_in = 0.1
			_in_reach = _nearest() != null
		return
	_in_reach = false
	toy.global_transform = frame_of(toy)
	if toy.frees_paws():
		toy.tick(dt, false, false)
		if toy:
			_knows[toy.kind] = true
		return
	if _f.state != Fighter.State.ACTIVE or _f.flinch > 0.0:
		toy.cancel()
		return
	if _f.grip.is_busy() or _f.roll > 0.0:
		toy.cancel()
		return
	# While there is a toy in it, the paw does not punch.
	var pressed := _f.is_tapped(Fighter.PUNCH) and _f.strikes.move == &"" and not _f.strikes.guarding
	var down := _f.is_held(Fighter.PUNCH)
	_f.held &= ~Fighter.PUNCH
	_f.tapped &= ~Fighter.PUNCH
	if not _let_go:
		_f.held &= ~Fighter.GRAB
	elif pressed and _f.is_held(Fighter.GRAB) and not toy.busy and not (toy.flies() and not _f.is_grounded()):
		throw()
		return
	if toy.busy:
		_f.held &= ~(Fighter.KICK | Fighter.HEADBUTT | Fighter.GRAB | Fighter.GUARD)
		_f.tapped &= ~(Fighter.KICK | Fighter.HEADBUTT | Fighter.GRAB | Fighter.GUARD)
	toy.tick(dt, pressed, down)
	if toy:
		if toy.busy:
			_knows[toy.kind] = true
		_wear()


## One in the paw is only swapped on a fresh press, and not when that press is meant for a rival.
## A bot with a toy never presses it for another one.
func _wants_one() -> bool:
	if _f.flinch > 0.0 or _f.strikes.move != &"" or _f.grip.is_busy() or _f.roll > 0.0 or trap:
		return false
	if toy == null:
		return _let_go
	return not _f.is_bot and _let_go and _f.is_tapped(Fighter.GRAB) and not toy.busy and not _f.grip._choose() is Fighter


func _look_for_one() -> void:
	var best := _nearest()
	if best:
		take(best)


## The one button worth showing this player now, if any.
func prompt() -> StringName:
	if trap:
		return &"jump"
	if _f.state != Fighter.State.ACTIVE:
		return &""
	if toy:
		return &"" if _knows.has(toy.kind) else &"punch"
	return &"grab" if _in_reach else &""


func _nearest() -> Toy:
	var best: Toy
	var least := INF
	var feet := _f.driver.global_position
	for other in Toy.all:
		if not other.is_free():
			continue
		var gap := other.global_position - feet
		if gap.y > ToyTuning.REACH_UP or gap.y < -0.7:
			continue
		gap.y = 0.0
		var far := gap.length()
		if far > ToyTuning.REACH or far > 0.45 and gap.normalized().dot(_f.forward()) < -0.1:
			continue
		if far < least:
			least = far
			best = other
	return best


func take(which: Toy) -> void:
	if toy:
		drop()
	toy = which
	_let_go = false
	which.go_to(_f)
	_f.motion.play(&"toy_pick", Toy.SIDE)
	_f.skin.set_mood(&"happy", 1.0)
	_wear()
	Bus.grabbed.emit(_f, which)
	if not _f.is_bot:
		ToyFx.shout(which.title, _f.center() + Vector3.UP * 1.0, which.hue)


func drop() -> void:
	var was := toy
	toy = null
	_wear()
	if was:
		was.let_fall(_f.velocity() * 0.6 + Vector3(randf_range(-1.0, 1.0), 3.4, randf_range(-1.0, 1.0)), Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))


## Away with it, like any prop: it knocks over whoever it meets.
func throw() -> void:
	var was := toy
	var way := aim(9.0, 0.32)
	var out := 11.5 * (0.65 + 0.0035 * _f.stamina)
	_f.spend(8.0)
	_f.motion.play(&"toy_toss", Toy.SIDE)
	_f.driver.flow -= way * 0.7
	toy = null
	_let_go = false
	_wear()
	was.let_fall(way * (out + clampf(_f.driver.flow.dot(way), 0.0, 5.0) * 0.5) + Vector3.UP * 3.6, Vector3(way.z, 0, -way.x) * 12.0)
	Crowd.launch(was, _f)
	Bus.thrown.emit(_f, was, out)


## Where we face, eased toward a rival who is nearly on that line. People only.
func aim(far: float, cone: float) -> Vector3:
	var yaw := _f.facing
	if not _f.is_bot:
		var least := INF
		for other in Fighter.all:
			if other == _f or other.state == Fighter.State.OUT or _f.is_ally(other):
				continue
			var gap := other.center() - _f.center()
			var flat := Vector2(gap.x, gap.z).length()
			var off := angle_difference(_f.facing, atan2(gap.x, gap.z))
			if flat > far or absf(off) > cone + 0.3 / maxf(flat, 0.3):
				continue
			var score := flat * 0.1 + absf(off)
			if score < least:
				least = score
				yaw = _f.facing + off * 0.9
	return Vector3(sin(yaw), 0, cos(yaw))


# ---- Answers for the Fighter ------------------------------------------------------------

func pace() -> float:
	return toy.pace() if toy else 1.0


func agility() -> float:
	return toy.agility() if toy else 1.0


## Share of the usual grip on the floor.
func floor_grip() -> float:
	var share := toy.floor_grip() if toy else 1.0
	return minf(share, ToyTuning.SLICK.slide) if slick > 0.0 else share


func sheltered(push: Vector3) -> Vector3:
	return toy.sheltered(push) if toy else push


func shields(by: Fighter, power: float, point: Vector3, direction: Vector3) -> bool:
	if trap:
		trap.struck(by, &"", power, point, direction)
		return true
	return toy != null and _f.state == Fighter.State.ACTIVE and toy.shields(by, power, point, direction)


## With cream in the eyes the feet have ideas of their own.
func steer(move: Vector3) -> Vector3:
	if creamed <= 0.0:
		return move
	var turn := sin(_wobble * 3.1) * 0.75 + sin(_wobble * 5.3 + 1.0) * 0.45
	return (move * 0.8).rotated(Vector3.UP, turn) + Vector3(sin(_wobble * 4.0), 0, cos(_wobble * 3.3)) * 0.16


# ---- Mishaps ----------------------------------------------------------------------------

func flatten(seconds: float) -> void:
	_flat = seconds + SPRING


func cream(seconds: float) -> void:
	creamed = maxf(creamed, seconds)
	_f.skin.set_mood(&"scared", seconds)
	if _splat == null:
		_splat = ToyArt.part(&"splat")
		_splat.top_level = true
		_f.add_child(_splat)
	_splat.visible = true


func _wiped() -> void:
	creamed = 0.0
	if _splat and _splat.visible:
		ToyFx.cream(_splat.global_position, _f.forward() * 2.0, 5)
	_drop_cream()


func _drop_cream() -> void:
	if _splat:
		_splat.queue_free()
		_splat = null


# ---- Pose and picture -------------------------------------------------------------------

func _wear() -> void:
	var clip := toy.pose() if toy else &""
	if clip != _wearing and _f.motion:
		_wearing = clip
		_f.motion.wear(clip, Toy.SIDE)


func _find_bones() -> void:
	var bones := _f.skin.skeleton
	_right = bones.find_bone(&"hand_R")
	_forearm = bones.find_bone(&"forearm_R")
	_head = bones.find_bone(&"head")
	var hand := bones.get_bone_global_rest(_right)
	var along := (hand.origin - bones.get_bone_global_rest(bones.find_bone(&"upper_arm_R")).origin).normalized()
	var thumb := (Vector3.BACK - along * along.z).normalized()
	_paw_fit = hand.basis.orthonormalized().inverse() * Basis(thumb.cross(along), thumb, along)


## The middle of the right paw: +Z out along the arm, +Y the side of the thumb.
func _paw(forearm: Transform3D) -> Transform3D:
	if _right < 0:
		_find_bones()
	var pose := _f.motion.pose
	var hand := Transform3D(pose[_forearm].basis.inverse() * pose[_right].basis, _f.skin.skeleton.get_bone_rest(_right).origin)
	return _grip_point(forearm * hand)


func _grip_point(hand: Transform3D) -> Transform3D:
	var basis := hand.basis.orthonormalized() * _paw_fit
	return Transform3D(basis, hand.origin + basis.z * MotionRig.PAW)


func _seat(which: Toy, paw: Transform3D) -> Transform3D:
	if which.level and not _f.is_limp():
		paw.basis = Basis(Vector3.UP, _f.facing)
	return paw * which.fit


## Where the toy is this tick, for hitting with.
func frame_of(which: Toy) -> Transform3D:
	if which.is_perched():
		return which.perch(_f._base())
	return _seat(which, _paw(_f.body.bone_at(Ragdoll.PAW_R)))


## And where it is drawn this frame.
func drawn_frame_of(which: Toy) -> Transform3D:
	if _right < 0:
		_find_bones()
	var bones := _f.skin.skeleton
	if which.is_perched():
		return which.perch(bones.global_transform.orthonormalized())
	return _seat(which, _grip_point(bones.global_transform * bones.get_bone_global_pose(_right)))


## The other paw comes over to help with big things.
func bend() -> void:
	if toy == null or toy.is_perched() or _f.grip.is_busy() or _f.strikes.move != &"":
		return
	var help := toy.second_paw()
	if help.w <= 0.0:
		return
	var wanted := _f.body.wanted[Ragdoll.PAW_R]
	var at := _seat(toy, _paw(wanted)) * Vector3(help.x, help.y, help.z)
	_f.body.reach(Ragdoll.ARM_L, at, help.w, _f.left() * 0.8 + Vector3.DOWN * 0.6)


## Called once the skeleton is written, every drawn frame.
func draw() -> void:
	if _flat > 0.0:
		_draw_flat()
	if _splat and _splat.visible:
		var bones := _f.skin.skeleton
		var head := bones.global_transform * bones.get_bone_global_pose(_head if _head >= 0 else bones.find_bone(&"head"))
		var size: Vector3 = Looks.head(_f.animal)
		var slide := smoothstep(0.7, 0.0, creamed)
		head = head.translated_local(MotionRig.HEAD_MIDDLE + Vector3.DOWN * 0.22 * slide)
		_splat.global_transform = head.scaled_local(size * Vector3(0.98, 1.0 + 0.2 * slide, 1.02))


## Pressed like a flower, then back with a boing.
func _draw_flat() -> void:
	var tall := FLAT
	if _flat < SPRING:
		var t := 1.0 - _flat / SPRING
		tall = 1.0 - (1.0 - FLAT) * cos(t * 17.0) * exp(-5.5 * t)
	var wide := clampf(1.0 / sqrt(maxf(tall, 0.05)), 0.7, 1.75)
	var size := Vector3(wide, tall, wide)
	var low := _f.body.bodies[Ragdoll.HIPS].get_global_transform_interpolated().origin
	for part in Ragdoll.COUNT:
		low.y = minf(low.y, _f.body.bodies[part].global_position.y - _f.body.radius(part))
	_f.skin.global_transform = Transform3D(Basis.from_scale(size), low - low * size) * _f.skin.global_transform
