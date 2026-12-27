class_name MotionClip
extends RefCounted
## A hand-keyed move. Each control has its own curve through only the keys that mention it, so parts can
## lead and drag. Curves are baked once to a table and shared by every animal.
##
## Keys are [seconds, {control: Vector3, ...}]. Sided controls end in A (the lead side) or B; a clip is
## written with the animal's left as the lead and mirrored when played on the right.

const RATE := 120.0
const NAMES := {
	hip = MotionRig.HIP, pelvis = MotionRig.PELVIS, torso = MotionRig.TORSO, head = MotionRig.HEAD,
	armA = MotionRig.ARM_L, armB = MotionRig.ARM_R, handA = MotionRig.HAND_L, handB = MotionRig.HAND_R,
	legA = MotionRig.LEG_L, legB = MotionRig.LEG_R, footA = MotionRig.FOOT_L, footB = MotionRig.FOOT_R,
	stepA = MotionRig.STEP_L, stepB = MotionRig.STEP_R, mix = MotionRig.MIX,
}
const SWAP: Array[int] = [
	MotionRig.HIP, MotionRig.PELVIS, MotionRig.TORSO, MotionRig.HEAD, MotionRig.ARM_R, MotionRig.ARM_L,
	MotionRig.HAND_R, MotionRig.HAND_L, MotionRig.LEG_R, MotionRig.LEG_L, MotionRig.FOOT_R, MotionRig.FOOT_L,
	MotionRig.STEP_R, MotionRig.STEP_L, MotionRig.MIX,
]

var length := 0.0
var loops := false
## Planted-foot steps to take: [seconds, lead foot?, duration].
var steps: Array = []
## Handing back to the ordinary pose: higher is quicker.
var settle := 13.0
## Taking over: how quickly the old pose is forgotten.
var attack := 30.0
## Ends as soon as the animal moves.
var soft := false
## Legs keep walking under it while on the move.
var walks := true
## Move to go straight into at the end, swapping sides unless `same_side`.
var again := &""
var same_side := true
## The face that goes with it: [seconds, mood] in order. Empty leaves it to MotionWits.
var faces: Array = []
## Things that come off the animal: [seconds, kind] for MotionCrumbs.
var cues: Array = []
## Extra life for the tail and the ears while it plays.
var wag := 0.0
var perk := 0.0

var _used := PackedInt32Array()
var _table := PackedVector3Array()
var _frames := 0


static func make(keys: Array, options := {}) -> MotionClip:
	var clip := MotionClip.new()
	for option: String in options:
		clip.set(option, options[option])
	keys = keys.duplicate()
	keys.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	clip.length = options.get("length", keys[-1][0])
	clip._bake(keys)
	return clip


func face_at(t: float) -> StringName:
	if loops:
		t = fposmod(t, length)
	var face: StringName = faces[0][1]
	for entry: Array in faces:
		if t >= entry[0]:
			face = entry[1]
	return face


func uses(control: int) -> bool:
	return _used.has(control)


func _bake(keys: Array) -> void:
	var tracks := {}
	for key: Array in keys:
		for control: String in key[1]:
			assert(NAMES.has(control), "unknown control " + control)
			tracks.get_or_add(NAMES[control], []).append([float(key[0]), key[1][control]])
	_used = PackedInt32Array(tracks.keys())
	_frames = maxi(1, ceili(length * RATE))
	_table.resize(_used.size() * (_frames + 1))
	for column in _used.size():
		var track: Array = tracks[_used[column]]
		if loops:
			track.append([track[0][0] + length, track[0][1]])
		var slopes := _slopes(track)
		var at := 0
		for row in _frames + 1:
			var t := minf(row / RATE, length)
			if loops and t < track[0][0]:
				t += length
			if t < track[at][0]:
				at = 0
			while at < track.size() - 1 and t > track[at + 1][0]:
				at += 1
			_table[row * _used.size() + column] = _curve(track, slopes, at, t)


static func _curve(track: Array, slopes: Array, at: int, t: float) -> Vector3:
	if at >= track.size() - 1:
		return track[-1][1]
	var gap: float = track[at + 1][0] - track[at][0]
	var u := clampf((t - track[at][0]) / gap, 0.0, 1.0)
	var v := 1.0 - u
	return (track[at][1] * ((1.0 + 2.0 * u) * v * v) + slopes[at] * (gap * u * v * v)
			+ track[at + 1][1] * (u * u * (3.0 - 2.0 * u)) - slopes[at + 1] * (gap * u * u * v))


## Smooth through the middle of a movement, flat at its extremes, never past a key.
func _slopes(track: Array) -> Array:
	var out := []
	var last := track.size() - 1
	for i in track.size():
		var before := i - 1
		var after := i + 1
		if loops and last > 0:
			before = last - 1 if i == 0 else before
			after = 1 if i == last else after
		if before < 0 or after > last:
			out.append(Vector3.ZERO)
			continue
		var gap_in: float = track[i][0] - track[i - 1][0] if i > 0 else track[last][0] - track[last - 1][0]
		var gap_out: float = track[i + 1][0] - track[i][0] if i < last else track[1][0] - track[0][0]
		var rise_in: Vector3 = (track[i][1] - track[before][1]) / gap_in
		var rise_out: Vector3 = (track[after][1] - track[i][1]) / gap_out
		var slope := Vector3.ZERO
		for axis in 3:
			if rise_in[axis] * rise_out[axis] > 0.0:
				var w1 := 2.0 * gap_out + gap_in
				var w2 := gap_out + 2.0 * gap_in
				slope[axis] = (w1 + w2) / (w1 / rise_in[axis] + w2 / rise_out[axis])
		out.append(slope)
	return out


## Writes this clip's controls over `into` at `t` seconds. `side` 1 leads with the left.
func sample(t: float, side: int, into: PackedVector3Array) -> void:
	var row := t * RATE
	if loops:
		row = fposmod(row, length * RATE)
	row = clampf(row, 0.0, _frames - 0.001)
	var floor_row := int(row)
	var blend := row - floor_row
	var count := _used.size()
	var a := floor_row * count
	for column in count:
		var control := _used[column]
		var value := _table[a + column].lerp(_table[a + count + column], blend)
		if side < 0:
			if control == MotionRig.HIP:
				value.x = -value.x
			elif control <= MotionRig.HEAD:
				value.y = -value.y
				value.z = -value.z
			elif control == MotionRig.MIX:
				value = Vector3(value.x, value.z, value.y)
			control = SWAP[control]
		into[control] = value
