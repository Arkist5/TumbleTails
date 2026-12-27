class_name ReplayTape
extends Node
## Remembers the last few seconds of a round as it looked: every animal's bones, whatever moves in
## the arena, and every puff and spark. It only reads. Times are game seconds, so slow motion is
## stored in fine steps.

const FaceStrip := preload("res://front/replay/face_strip.gd")
const SPAN := 6.0
const MOST := 540
## Closer together than this adds nothing.
const STEP := 1.0 / 130.0
## Nodes of the arena looked at each frame to find out which ones move.
const LOOKED_AT := 40
## Shader numbers that arenas change on single meshes: cracks, embers, flames.
const PAINTS: Array[StringName] = [&"warn", &"glow", &"heat", &"grow", &"ring"]
const TURNING: Array[StringName] = [
	&"hips", &"chest", &"head", &"upper_arm_L", &"upper_arm_R", &"forearm_L", &"forearm_R",
	&"thigh_L", &"thigh_R", &"shin_L", &"shin_R", &"spine", &"hand_L", &"hand_R", &"foot_L", &"foot_R",
]
const TURNS := 16
## Seat of the ball in Paw Ball, for whatever asks where somebody was.
const BALL := 99
## These two also move within their parent.
const HIPS := 0
const CHEST := 1

## One moving thing: when it changed, and to what.
class Track:
	var node: Node3D
	var is_body := false
	var times := PackedFloat32Array()
	var spots: Array[Transform3D] = []
	var seen := PackedByteArray()
	var last := Transform3D.IDENTITY
	var shown := true
	## Frames for which to keep asking for the smooth position after the last change.
	var busy := 0

	func add(at: float, spot: Transform3D, on: bool) -> void:
		times.append(at)
		spots.append(spot)
		seen.append(1 if on else 0)
		if times.size() > 1100:
			times = times.slice(400)
			spots = spots.slice(400)
			seen = seen.slice(400)

	## Before its first entry it stood where that entry says.
	func spot_at(at: float) -> Transform3D:
		var next := times.bsearch(at, false)
		if next == 0:
			return spots[0]
		if next >= times.size():
			return spots[-1]
		var gap := times[next] - times[next - 1]
		# After a long rest the first change starts one frame before it was noticed.
		var share := clampf(1.0 - (times[next] - at) / minf(maxf(gap, 0.0001), 0.02), 0.0, 1.0)
		if spots[next - 1].origin.distance_squared_to(spots[next].origin) > 4.0:
			return spots[next - 1]
		return spots[next - 1].interpolate_with(spots[next], share)

	func seen_at(at: float) -> bool:
		return seen[clampi(times.bsearch(at, false) - 1, 0, seen.size() - 1)] == 1

	func cut(begin: float, end: float) -> Track:
		var first := maxi(times.bsearch(begin) - 1, 0)
		var after := mini(times.bsearch(end, false) + 1, times.size())
		var clip := Track.new()
		if is_instance_valid(node):
			clip.node = node
		clip.is_body = is_body
		clip.times = times.slice(first, after)
		clip.spots = spots.slice(first, after)
		clip.seen = seen.slice(first, after)
		return clip


class Paint:
	var mesh: GeometryInstance3D
	var name: StringName
	var times := PackedFloat32Array()
	var values: Array = []

	func add(at: float, value: Variant) -> void:
		times.append(at)
		values.append(value)
		if times.size() > 1100:
			times = times.slice(400)
			values = values.slice(400)

	func value_at(at: float) -> Variant:
		return values[clampi(times.bsearch(at, false) - 1, 0, values.size() - 1)]

	func cut(begin: float, end: float) -> Paint:
		var first := maxi(times.bsearch(begin) - 1, 0)
		var after := mini(times.bsearch(end, false) + 1, times.size())
		var clip := Paint.new()
		clip.mesh = mesh
		clip.name = name
		clip.times = times.slice(first, after)
		clip.values = values.slice(first, after)
		return clip


var now := 0.0
var running := false
var fighters: Array[Fighter] = []
var tracks: Array[Track] = []
# Most of a mountain's rails and every pot shard start folded away. Keep
# their opening poses on the tape, but read no transforms until they appear.
var _active: Array[Track] = []
var _packed: Dictionary[RigidBody3D, Array] = {}
var paints: Array[Paint] = []
## Everything the effects drew, as [time, arguments of Bursts.one], and [time, name, arguments] of swings and naps.
var sparks: Array[Array] = []
var events: Array[Array] = []
## What a frame of this costs, in microseconds.
var cost := 0.0

var _count := 0
var _first := 0
var _times := PackedFloat32Array()
var _places: Array[Transform3D] = []
var _hips := PackedVector3Array()
var _chests := PackedVector3Array()
var _turns: Array[Quaternion] = []
var _middles := PackedVector3Array()
var _seen := PackedByteArray()
var _faces: Array[FaceStrip] = []
var _bones: Array[PackedInt32Array] = []
var _others: Array[Node3D] = []
var _known: Array[Transform3D] = []
var _known_seen := PackedByteArray()
var _unread: Array[GeometryInstance3D] = []
var _next := 0
var _arena: Arena
var _ball: Track


func _init() -> void:
	# After the animals are drawn, before the camera.
	process_priority = 45


func follow(all: Array[Fighter]) -> void:
	fighters = all
	_bones.clear()
	_faces.clear()
	for fighter in fighters:
		_faces.append(FaceStrip.new(fighter.skin, MOST))
		var bones := PackedInt32Array()
		for bone in TURNING:
			bones.append(fighter.skin.skeleton.find_bone(bone))
		_bones.append(bones)
	var cells := MOST * fighters.size()
	_times.resize(MOST)
	_places.resize(cells)
	_hips.resize(cells)
	_chests.resize(cells)
	_turns.resize(cells * TURNS)
	_middles.resize(cells)
	_seen.resize(cells)


func park_faces() -> void:
	for face in _faces:
		face.park()


func resume_faces() -> void:
	for face in _faces:
		face.resume()


## A new round, perhaps in a new arena.
func start(arena: Arena) -> void:
	_active.clear()
	_packed.clear()
	now = 0.0
	_count = 0
	_first = 0
	sparks.clear()
	events.clear()
	if arena != _arena or tracks.any(func(track: Track) -> bool: return not is_instance_valid(track.node)) or paints.any(func(paint: Paint) -> bool: return not is_instance_valid(paint.mesh)):
		_arena = arena
		_find_movers()
	else:
		for track in tracks:
			_open(track)
		for paint in paints:
			paint.times.clear()
			paint.values.clear()
			paint.add(0.0, paint.mesh.get_instance_shader_parameter(paint.name))
	running = true


func follow_ball(ball: Node3D) -> void:
	_ball = null
	for track in tracks:
		if track.node == ball:
			_ball = track


## Some mode art, like the crown, lives outside the arena. Follow it
## from frame one, even when it starts hidden.
func follow_art(node: Node3D) -> void:
	for known in tracks:
		if known.node == node:
			return
	var track := Track.new()
	track.node = node
	_open(track)
	tracks.append(track)


func stop() -> void:
	running = false


func note(name: StringName, arguments: Array) -> void:
	if running:
		events.append([now, name, arguments])


func note_spark(arguments: Array) -> void:
	if running:
		sparks.append([now, arguments])


func starts_at() -> float:
	return _times[_first] if _count > 0 else now


func _find_movers() -> void:
	tracks.clear()
	paints.clear()
	_unread.clear()
	_others.clear()
	_known.clear()
	_known_seen.clear()
	_next = 0
	for node: Node3D in _arena.find_children("*", "Node3D", true, false):
		if node is CollisionShape3D or node is Joint3D or node is StaticBody3D and not node is AnimatableBody3D:
			continue
		if node is GeometryInstance3D:
			_unread.append(node)
		if node is PhysicsBody3D or node.get_parent() is RigidBody3D or node.get_parent() is AnimatableBody3D:
			var track := Track.new()
			track.node = node
			track.is_body = node is PhysicsBody3D
			_open(track)
			tracks.append(track)
		else:
			_others.append(node)
			_known.append(node.transform)
			_known_seen.append(1 if node.visible else 0)


func _open(track: Track) -> void:
	track.times.clear()
	track.spots.clear()
	track.seen.clear()
	track.last = track.node.global_transform if track.is_body else track.node.transform
	track.shown = track.node.visible
	track.busy = 0
	track.add(now, track.last, track.shown)
	var rigid := (track.node if track.is_body else track.node.get_parent()) as RigidBody3D
	if not rigid or rigid.visible:
		_active.append(track)
		return
	if not _packed.has(rigid):
		_packed[rigid] = []
		var wake := _unpack.bind(rigid)
		if not rigid.visibility_changed.is_connected(wake):
			rigid.visibility_changed.connect(wake)
	_packed[rigid].append(track)


func _unpack(body: RigidBody3D) -> void:
	if running and body.visible and _packed.has(body):
		# Children also shrink as a piece settles. Record their local poses
		# from this same frame, including after a replay or a round reset.
		_active.append_array(_packed[body])
		_packed.erase(body)


func _process(delta: float) -> void:
	if not running:
		return
	now += delta
	var latest := (_first + _count - 1) % MOST
	if _count > 0 and now - _times[latest] < STEP:
		return
	var began := Time.get_ticks_usec()
	_write_animals()
	_write_tracks()
	_look_round()
	while sparks and sparks[0][0] < now - SPAN:
		sparks.pop_front()
	while events and events[0][0] < now - SPAN:
		events.pop_front()
	cost = lerpf(cost, Time.get_ticks_usec() - began, 0.02)


func _write_animals() -> void:
	var slot := (_first + _count) % MOST
	if _count == MOST:
		_first = (_first + 1) % MOST
	else:
		_count += 1
	while _count > 2 and now - _times[_first] > SPAN:
		_first = (_first + 1) % MOST
		_count -= 1
	_times[slot] = now
	for seat in fighters.size():
		var fighter := fighters[seat]
		var skin := fighter.skin
		var cell := slot * fighters.size() + seat
		var shown := skin.visible and fighter.state != Fighter.State.OUT
		_seen[cell] = 1 if shown else 0
		_middles[cell] = fighter.center()
		if not shown:
			continue
		var skeleton := skin.skeleton
		var bones := _bones[seat]
		_places[cell] = skin.global_transform
		_hips[cell] = skeleton.get_bone_pose_position(bones[HIPS])
		_chests[cell] = skeleton.get_bone_pose_position(bones[CHEST])
		_faces[seat].record(slot)
		var base := cell * TURNS
		for turn in TURNS:
			_turns[base + turn] = skeleton.get_bone_pose_rotation(bones[turn])


func _write_tracks() -> void:
	for track in _active:
		if not is_instance_valid(track.node):
			continue
		var node := track.node
		var shown := node.visible
		if not shown and not track.shown:
			continue
		var spot := node.global_transform if track.is_body else node.transform
		if spot != track.last:
			track.last = spot
			track.busy = 4
		elif track.busy == 0 and shown == track.shown:
			continue
		else:
			track.busy = maxi(track.busy - 1, 0)
		track.shown = shown
		track.add(now, node.get_global_transform_interpolated() if track.is_body else spot, shown)
	for paint in paints:
		if not is_instance_valid(paint.mesh):
			continue
		var value: Variant = paint.mesh.get_instance_shader_parameter(paint.name)
		if value != paint.values[-1]:
			paint.add(now, value)


## A few of the arena's other nodes each frame: whichever has moved is followed from now on.
func _look_round() -> void:
	for step in mini(LOOKED_AT, _others.size()):
		if _others.is_empty():
			break
		_next = (_next + 1) % _others.size()
		var node := _others[_next]
		if not is_instance_valid(node):
			_forget_other()
			continue
		if node.transform != _known[_next] or node.visible != (_known_seen[_next] == 1):
			var track := Track.new()
			track.node = node
			track.times.append(maxf(0.0, now - 0.1))
			track.spots.append(_known[_next])
			track.seen.append(_known_seen[_next])
			track.last = node.transform
			track.shown = node.visible
			track.add(now, node.transform, node.visible)
			tracks.append(track)
			_active.append(track)
			_forget_other()

	# Read each mesh once, including those mounted on moving bodies and
	# those whose motion was discovered before the first material scan.
	# A broken prop can already have freed the last few entries.
	for i in mini(LOOKED_AT, _unread.size()):
		var mesh: Variant = _unread.pop_back()
		if not is_instance_valid(mesh):
			continue
		for name in PAINTS:
			var value: Variant = mesh.get_instance_shader_parameter(name)
			if value != null:
				var paint := Paint.new()
				paint.mesh = mesh
				paint.name = name
				paint.add(0.0, value)
				paints.append(paint)


## A slice of cake can disappear between scans. Discard any dead tail
## entries before swapping in a node. A typed array cannot accept a
## reference to an object already freed by the game.
func _forget_other() -> void:
	var last := _others.size() - 1
	while last > _next and not is_instance_valid(_others[last]):
		last -= 1
	if last > _next:
		_others[_next] = _others[last]
		_known[_next] = _known[last]
		_known_seen[_next] = _known_seen[last]
	_others.resize(last)
	_known.resize(last)
	_known_seen.resize(last)
	_next -= 1


# ---- Saving just one passage for the end of the match -----------------------------------

## Packed arrays and typed arrays both have fast native slices. The last
## frame of a ring can be followed immediately by its first frame.
static func _take(data: Variant, first: int, count: int, capacity: int) -> Variant:
	var kept: Variant = data.slice(first, mini(first + count, capacity))
	if first + count > capacity:
		kept.append_array(data.slice(0, first + count - capacity))
	return kept


## Save an interpolation sample on either side of the cut. This node is
## owned by the reel and never records. The action's time stays absolute.
func cut(begin: float, end: float) -> ReplayTape:
	if _count < 2 or end <= begin or end < starts_at():
		return null
	var clip := ReplayTape.new()
	clip.now = minf(end, now)
	clip._arena = _arena
	clip.fighters = fighters
	clip._bones = _bones.duplicate()
	var first: int = _around(begin)[0]
	var last: int = _around(end)[1]
	var slots := posmod(last - first, MOST) + 1
	clip._count = slots
	clip._times = _take(_times, first, slots, MOST)
	var start := first * fighters.size()
	var length := slots * fighters.size()
	var capacity := MOST * fighters.size()
	clip._places = _take(_places, start, length, capacity)
	clip._hips = _take(_hips, start, length, capacity)
	clip._chests = _take(_chests, start, length, capacity)
	clip._middles = _take(_middles, start, length, capacity)
	clip._seen = _take(_seen, start, length, capacity)
	clip._turns = _take(_turns, start * TURNS, length * TURNS, capacity * TURNS)
	for face in _faces:
		clip._faces.append(face.cut(first, slots, _take))
	for track in tracks:
		if not is_instance_valid(track.node):
			continue
		var kept := track.cut(begin, end)
		clip.tracks.append(kept)
		if track == _ball:
			clip._ball = kept
	for paint in paints:
		if is_instance_valid(paint.mesh):
			clip.paints.append(paint.cut(begin, end))
	# Earlier events remember which animals already had stars. Spark
	# arguments are immutable, names and poses never point to a fighter.
	for event in events:
		if event[0] <= end:
			clip.events.append(event)
	for spark in sparks:
		if spark[0] >= begin and spark[0] <= end:
			clip.sparks.append(spark)
	return clip


# ---- Reading it back --------------------------------------------------------------------

## The frame before a moment, the one after it, and how far between them it is.
func _around(at: float) -> Array:
	var low := 0
	var high := _count - 1
	while low < high:
		var middle := (low + high + 1) / 2
		if _times[(_first + middle) % MOST] <= at:
			low = middle
		else:
			high = middle - 1
	var a := (_first + low) % MOST
	var b := (_first + mini(low + 1, _count - 1)) % MOST
	var gap := _times[b] - _times[a]
	return [a, b, clampf((at - _times[a]) / gap, 0.0, 1.0) if gap > 0.00001 else 0.0]


func is_seen(seat: int, at: float) -> bool:
	if _count < 1:
		return false
	if seat == BALL:
		return _ball != null
	if seat < 0 or seat >= fighters.size():
		return false
	return _seen[_around(at)[0] * fighters.size() + seat] == 1


## Middle of an animal's chest.
func middle(seat: int, at: float) -> Vector3:
	if seat == BALL:
		return _ball.spot_at(at).origin
	var pair := _around(at)
	return _middles[pair[0] * fighters.size() + seat].lerp(_middles[pair[1] * fighters.size() + seat], pair[2])


## Put an animal's skin the way it was.
func show_animal(seat: int, at: float) -> void:
	var pair := _around(at)
	var one: int = pair[0] * fighters.size() + seat
	var two: int = pair[1] * fighters.size() + seat
	var share: float = pair[2]
	var skin := fighters[seat].skin
	skin.visible = _seen[one] == 1
	if not skin.visible:
		return
	# Never blend between two places somebody was teleported between.
	if _seen[two] == 0 or _middles[one].distance_squared_to(_middles[two]) > 4.0:
		two = one
	var skeleton := skin.skeleton
	var bones := _bones[seat]
	skin.global_transform = _places[one].interpolate_with(_places[two], share)
	skeleton.set_bone_pose_position(bones[HIPS], _hips[one].lerp(_hips[two], share))
	skeleton.set_bone_pose_position(bones[CHEST], _chests[one].lerp(_chests[two], share))
	for turn in TURNS:
		skeleton.set_bone_pose_rotation(bones[turn], _turns[one * TURNS + turn].slerp(_turns[two * TURNS + turn], share))
	_faces[seat].show(pair[0], pair[0] if two == one else pair[1], share)
