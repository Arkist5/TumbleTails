extends SceneTree
## Paws rest on the head, never inside it: plays every scripted turn and measures how deep each paw goes
## into the real head of every animal. `loud` prints every turn, `ellipsoid` how each head measures up.

const DT := 1.0 / 120.0
## Paw and cheek each wear about 35 mm of soft fur, so this much overlap is only a squeeze, in metres.
const MOST := 0.07
## Heads wider than WIDE have cheek ruffs: loose fluff past RUFF that a paw may brush through.
const WIDE := 0.52
const RUFF := 0.42
## A get-up starts from wherever the limp body lay.
const LYING := 0.9
const RINGS := 18
const SPOKES := 36

class Shape:
	var who := ""
	var animal := 0
	## Furthest skin from the middle of the head, by direction.
	var reach := PackedFloat32Array()
	var paw_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var paw_size := 0.0

## Middle of every head in the head bone's own upright axes, seen from its joint.
var _middle := Vector3(0, 0.30, 0.02)
var _shapes: Array[Shape] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in Roster.ANIMALS.size():
		_shapes.append(_read(i, args.has("ellipsoid")))
	var worst := 0.0
	var turns: Dictionary = load("res://motion/scenes.gd").all()
	for turn: String in turns:
		var found := _play(turns[turn], LYING if turn.begins_with("get_up") else 0.0)
		worst = maxf(worst, found[0])
		if args.has("loud") or found[0] > MOST:
			print("%s %-16s %.3f m deep, %s at %.2f s; mean over animals %.3f" % ["FAIL" if found[0] > MOST else "ok  ", turn, found[0], found[1], found[2], found[3]])
	print("motion_paws: deepest %.3f m of %.3f allowed" % [worst, MOST])
	quit(1 if worst > MOST else 0)


## Moves differ between animals only by the room their heads take, so one of each size plays for the rest.
func _play(turn: Array, after: float) -> Array:
	var sizes := {}
	for shape in _shapes:
		sizes.get_or_add(Looks.head(shape.animal), []).append(shape)
	var worst := [0.0, "nobody", 0.0, 0.0]
	for size: Vector3 in sizes:
		var found := _play_for(turn, sizes[size], after)
		found[3] += worst[3]
		worst = found if found[0] > worst[0] else [worst[0], worst[1], worst[2], found[3]]
	return worst


func _play_for(turn: Array, shapes: Array, after: float) -> Array:
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	actor.animal = shapes[0].animal
	if turn.size() > 3:
		actor.height = turn[3]
	root.add_child(actor)
	var motion: Node = actor.motion
	var head: int = motion.rig.bone("head")
	var hands: Array[int] = [motion.rig.bone("hand_L"), motion.rig.bone("hand_R")]
	var head_rest: Basis = actor.skin.skeleton.get_bone_global_rest(head).basis.orthonormalized()
	var deep := PackedFloat32Array()
	deep.resize(shapes.size())
	var out := [0.0, "nobody", 0.0, 0.0]
	for tick in roundi(3.2 / DT):
		turn[1].call(actor, tick, tick * DT)
		actor.tick(DT)
		if tick % 2 or tick * DT < after:
			continue
		var pose: Transform3D = motion.pose[head]
		var back := Transform3D(pose.basis * head_rest.inverse(), pose.origin).affine_inverse()
		for i in shapes.size():
			var shape: Shape = shapes[i]
			for side in 2:
				var at: Vector3 = back * (motion.pose[hands[side]] * shape.paw_at[side]) - _middle
				var into := shape.reach[_cell(at)] + shape.paw_size - at.length()
				deep[i] = maxf(deep[i], into)
				if into > out[0]:
					out = [into, "%s at %s" % [shape.who, at.snapped(Vector3.ONE * 0.01)], tick * DT, 0.0]
	for d in deep:
		out[3] += d / _shapes.size()
	actor.free()
	return out


func _cell(at: Vector3) -> int:
	var up := acos(clampf(at.y / maxf(at.length(), 0.001), -1.0, 1.0)) / PI
	var round_it := fposmod(atan2(at.x, at.z) / TAU, 1.0)
	return mini(int(up * RINGS), RINGS - 1) * SPOKES + mini(int(round_it * SPOKES), SPOKES - 1)


func _read(animal: int, loud: bool) -> Shape:
	var shape := Shape.new()
	shape.animal = animal
	shape.who = Roster.ANIMALS[animal].name
	shape.reach.resize(RINGS * SPOKES)
	var skin := AnimalSkin.make(animal)
	var bones := skin.skeleton
	var coat: MeshInstance3D = skin._parts.coat
	var data := coat.mesh.surface_get_arrays(0)
	var spots: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var owners: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var each := owners.size() / spots.size()
	var joint := bones.get_bone_global_rest(bones.find_bone("head")).origin
	var cheeks: Array[Vector3] = []
	var paws: Array[PackedVector3Array] = [[], []]
	for v in spots.size():
		var share := {}
		for k in each:
			var bone := String(coat.skin.get_bind_name(owners[v * each + k]))
			share[bone] = share.get(bone, 0.0) + weights[v * each + k]
		if share.get("head", 0.0) > 0.85:
			var at := spots[v] - joint - _middle
			cheeks.append(at)
		for side in 2:
			if share.get(["hand_L", "hand_R"][side], 0.0) > 0.6:
				paws[side].append(spots[v])
	var ruffs := cheeks.any(func(at: Vector3) -> bool: return absf(at.x) > WIDE)
	for at in cheeks:
		if not ruffs or absf(at.x) < RUFF:
			shape.reach[_cell(at)] = maxf(shape.reach[_cell(at)], at.length())
	for side in 2:
		var middle := Vector3.ZERO
		for at in paws[side]:
			middle += at / paws[side].size()
		for at in paws[side]:
			shape.paw_size += at.distance_to(middle) / paws[side].size() * 0.5
		shape.paw_at[side] = bones.get_bone_global_rest(bones.find_bone(["hand_L", "hand_R"][side])).affine_inverse() * middle
	if loud:
		var box := AABB(cheeks[0], Vector3.ZERO)
		for at in cheeks:
			box = box.expand(at)
		print("%-8s head %s to %s, paw %.3f at %s" % [shape.who, box.position.snapped(Vector3.ONE * 0.01), box.end.snapped(Vector3.ONE * 0.01), shape.paw_size, shape.paw_at[0].snapped(Vector3.ONE * 0.01)])
	skin.free()
	return shape
