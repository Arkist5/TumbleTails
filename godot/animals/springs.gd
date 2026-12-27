class_name Springs
extends SkeletonModifier3D
## Swings the ears and tail. It runs after whoever wrote the pose, reads only where the parent bones
## ended up, and gives the skeleton back untouched, so it suits animation and ragdolls alike.

const TICK := 1.0 / 60.0
const JUMPED := 1.2
## How far an ear may lean from its rest toward the face, along the nose and across the head.
const TO_NOSE := 0.22
const TO_MIDDLE := 0.18

class Chain:
	var bones: Array[int] = []
	var parent := -1
	## Turns the parent bone's axes into the animal's own: nose along +Z, left along +X.
	var face := Basis.IDENTITY
	var rests: Array[Transform3D] = []
	var reach: Array[Vector3] = []
	## Each link in its parent's axes: which way it rests, how long it is.
	var along: Array[Vector3] = []
	var size: Array[float] = []
	var spots: Array[Vector3] = []
	var speeds: Array[Vector3] = []
	var anchor := Vector3.ZERO
	var stiff := 60.0
	var damp := 6.0
	var droop := 0.2
	var widest := 1.0
	var side := 0.0
	var lift := 1.0
	var awake := false
	## Leaning out of a hat's way, and the size that leaves.
	var lean := 0.0
	var scale := 1.0

## Extra lift and wag asked for by the mood.
var perk := 0.0
var wag := 0.0
var _chains: Array[Chain] = []
var _time := 0.0
## Where the tail is in its wag. Kept as an angle, or a change of pace would throw it across.
var _sway := 0.0


func grow(skeleton: Skeleton3D, bones: Array[StringName], numbers: Array, side: float) -> void:
	var chain := Chain.new()
	for bone in bones:
		chain.bones.append(skeleton.find_bone(bone))
	chain.parent = skeleton.get_bone_parent(chain.bones[0])
	chain.face = skeleton.get_bone_global_rest(chain.parent).basis.orthonormalized().inverse()
	for i in chain.bones.size():
		chain.rests.append(skeleton.get_bone_rest(chain.bones[i]))
		if i > 0:
			chain.reach.append(chain.rests[i].origin)
	# The last bone has no child to aim at. Bones point along their own +Y.
	chain.reach.append(Vector3.UP * chain.reach[-1].length())
	for i in chain.bones.size():
		chain.size.append(chain.reach[i].length())
		chain.along.append(chain.rests[i].basis * chain.reach[i] / chain.size[i])
	chain.stiff = numbers[0]
	chain.damp = numbers[1]
	chain.droop = numbers[2]
	chain.widest = numbers[3]
	chain.side = side
	chain.lift = numbers[4] if numbers.size() > 4 else 1.0
	chain.spots.resize(bones.size())
	chain.speeds.resize(bones.size())
	_chains.append(chain)


## Clothes need room: lean the ears out by this many radians and draw them this big, and hold the tail this far down.
func tuck(ears: float, size: float, tail: float) -> void:
	for chain in _chains:
		chain.awake = false
		if chain.side == 0.0:
			chain.lean = tail
		else:
			chain.lean = ears
			if chain.scale != size:
				chain.scale = size
				get_skeleton().set_bone_pose_scale(chain.bones[0], Vector3.ONE * size)


func settle() -> void:
	for chain in _chains:
		chain.awake = false


func _process_modification_with_delta(delta: float) -> void:
	var steps := clampi(roundi(delta / TICK), 1, 6)
	_time += delta
	_sway += delta * (4.0 + 12.0 * wag)
	for chain in _chains:
		_swing(chain, minf(delta, 0.05) / steps, steps)


func _swing(chain: Chain, dt: float, steps: int) -> void:
	var skeleton := get_skeleton()
	var world := skeleton.global_transform.orthonormalized()
	var holder := world * skeleton.get_bone_global_pose(chain.parent)
	holder.basis = holder.basis.orthonormalized()
	var root := holder * chain.rests[0]
	var head := holder.basis * chain.face
	var from := chain.anchor
	if not chain.awake or from.distance_to(root.origin) > JUMPED:
		var at := root
		for i in chain.bones.size():
			if i > 0:
				at = at * chain.rests[i]
			chain.spots[i] = at * chain.reach[i]
			chain.speeds[i] = Vector3.ZERO
		chain.awake = true
		from = root.origin
	chain.anchor = root.origin
	var turns: Array[Quaternion] = []
	turns.resize(chain.bones.size())
	var posed := _posed(chain)
	var slow := 1.0 / (1.0 + chain.damp * dt)
	var weight := Vector3.DOWN * 9.8 * chain.droop
	# Ride along with half of the parent's travel so a sprint does not pin everything back.
	var ride := (root.origin - from) / steps * 0.5
	for step in steps:
		var above := holder.basis
		var hinge := from.lerp(root.origin, float(step + 1) / steps)
		for i in chain.bones.size():
			var size := chain.size[i]
			var want := above * posed[i]
			var spot := chain.spots[i] + ride
			var speed := chain.speeds[i]
			var pull := (hinge + want * size - spot) * chain.stiff * (1.0 + 0.4 * i)
			# Implicit damping cannot overshoot, whatever the tick length.
			speed = (speed + (pull + weight) * dt) * slow
			spot += speed.limit_length(12.0) * dt
			var way := (spot - hinge).normalized()
			if way.is_zero_approx():
				way = want
			var angle := want.angle_to(way)
			if angle > chain.widest:
				way = want.slerp(way, chain.widest / angle) if angle < PI - 0.01 else want
				speed = speed.slide(way) * 0.5
			var along := above * chain.along[i]
			if chain.side != 0.0:
				way = _clear_of_face(chain.side, head, along, way)
			var landed := hinge + way * size
			chain.speeds[i] = speed - way * speed.dot(way)
			chain.spots[i] = landed
			var rest := above * chain.rests[i].basis
			var basis := (Basis(Quaternion(along, way)) * rest if along.dot(way) > -0.999 else rest).orthonormalized()
			if step == steps - 1:
				turns[i] = (above.transposed() * basis).get_rotation_quaternion()
			above = basis
			hinge = landed
	for i in chain.bones.size():
		skeleton.set_bone_pose_rotation(chain.bones[i], turns[i])
	if chain.scale != 1.0:
		skeleton.set_bone_pose_scale(chain.bones[0], Vector3.ONE * chain.scale)


## Ears may fly back and out as they like, but never swing over the eyes.
func _clear_of_face(side: float, head: Basis, rest: Vector3, way: Vector3) -> Vector3:
	var nose := head.z
	var out := head.x * side
	var ahead := minf(way.dot(nose), maxf(rest.dot(nose), 0.0) + TO_NOSE)
	# An ear that hangs lies on the cheek already: any further in and it is inside the head.
	var least := rest.dot(out) if rest.dot(head.y) < -0.2 else minf(rest.dot(out), 0.3) - TO_MIDDLE
	var outward := maxf(way.dot(out), least)
	if is_equal_approx(ahead, way.dot(nose)) and is_equal_approx(outward, way.dot(out)):
		return way
	# Whatever length is left goes up or down, the way the ear naturally hangs.
	var hangs := rest.dot(head.y) if absf(rest.dot(head.y)) > 0.3 else way.dot(head.y)
	var along := sqrt(maxf(0.0, 1.0 - ahead * ahead - outward * outward))
	return (nose * ahead + out * outward + head.y * (along if hangs >= 0.0 else -along)).normalized()


## Where each link would like to point, in its parent's axes: its rest, moved by mood and a little idle life.
func _posed(chain: Chain) -> Array[Vector3]:
	var posed: Array[Vector3] = []
	if chain.side == 0.0:
		# A joyous lift should still leave enough room for the pack or cape.
		var lift := Basis(Vector3.RIGHT, perk * (0.05 if chain.lean > 0.0 else 0.30))
		for i in chain.bones.size():
			var sway := sin(_sway - i * 0.7) * (0.10 + 0.45 * wag)
			posed.append(Basis(Vector3.RIGHT, -chain.lean * [1.0, 0.45, 0.2][i]) * lift * chain.along[i].rotated(Vector3.UP, sway))
		return posed
	var twitch := pow(maxf(0.0, sin(_time * 0.9 + chain.side * 1.7)), 60.0) * sin(_time * 40.0) * 0.25
	# Under a hat a glad face must not push them back up through it.
	var tip := Basis(Vector3.BACK, chain.side * (perk * 0.35 * chain.lift * (0.3 if chain.lean > 0.0 else 1.0) + twitch - chain.lean))
	for along in chain.along:
		posed.append(tip * along)
	# A frightened animal pins its ears back along the skull. Fold at the
	# root, leaving the free end to catch up on its own spring. This works
	# for both upright and hanging ears, including a view from behind.
	if perk < -0.18:
		var fold := smoothstep(0.18, 0.93, -perk) * (0.46 if chain.lean > 0.0 else 0.82)
		var away := chain.face * Vector3(chain.side * 0.24, 0.0, -1.0)
		posed[0] = (posed[0] + away * fold).normalized()
	return posed
