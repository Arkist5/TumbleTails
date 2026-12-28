extends RefCounted
## A ring of the *drawn* expressions for one animal, including half-finished
## transitions. Replaying only the emotion names changed the timing of a wince,
## pointed eyes at the live fight and rolled fresh dice for every blink.

var _skin: AnimalSkin
var _moods: Array[StringName] = []
var _feelings: Array[StringName] = []
var _eyes := PackedVector4Array()
var _left := PackedVector4Array()
var _right := PackedVector4Array()
var _mouth := PackedVector4Array()
var _ears := PackedVector2Array()
var _soaked := PackedVector3Array()
var _shapes: Array[Dictionary] = []
var _weights := PackedFloat32Array()
var _live := 0
var _was_active := true
var _was_blink := 0.0
var _was_left := 0.0


func _init(skin: AnimalSkin, size: int) -> void:
	_skin = skin
	_live = size
	# The extra frame holds the expression at the moment we parked the match.
	_moods.resize(size + 1)
	_feelings.resize(size + 1)
	_eyes.resize(size + 1)
	_left.resize(size + 1)
	_right.resize(size + 1)
	_mouth.resize(size + 1)
	_ears.resize(size + 1)
	_soaked.resize(size + 1)
	_shapes.assign(skin._shapes.values())
	_weights.resize((size + 1) * _shapes.size())


func record(frame: int) -> void:
	var face := _skin._face
	_moods[frame] = _skin.mood
	_feelings[frame] = _skin.feeling
	# The phase jumps from 0 to 1. Interpolate closure instead to avoid a second blink.
	_eyes[frame] = Vector4(face.gaze.x, face.gaze.y, face.pupil, sin(_skin._blink * PI))
	_left[frame] = face.lids
	_right[frame] = face.right_lids
	_mouth[frame] = Vector4(face.open, face.teeth, face.wince, face.daze)
	_ears[frame] = Vector2(_skin._springs.perk, _skin._springs.wag)
	_soaked[frame] = Vector3(_skin._wet, _skin._dipped, _skin._snowy)
	var start := frame * _shapes.size()
	for i in _shapes.size():
		_weights[start + i] = _shapes[i].value


## A clip is contiguous, even if this strip wrapped. Keep a spare cell
## past its end so play and resume can run as often as the player likes.
func cut(first: int, count: int, take: Callable) -> RefCounted:
	var clip: RefCounted = get_script().new(_skin, 0)
	clip._live = count
	for key: String in ["_moods", "_feelings", "_eyes", "_left", "_right", "_mouth", "_ears", "_soaked", "_weights"]:
		var stride := _shapes.size() if key == "_weights" else 1
		var kept: Variant = take.call(get(key), first * stride, count * stride, _live * stride)
		kept.resize((count + 1) * stride)
		clip.set(key, kept)
	return clip


func park() -> void:
	record(_live)
	_was_active = _skin._springs.active
	_was_blink = _skin._blink
	_was_left = _skin._mood_left
	_skin._on_tape = true
	_skin._springs.active = true


func show(one: int, two: int, share: float) -> void:
	var face := _skin._face
	_skin.mood = _moods[one]
	_skin.feeling = _feelings[one]
	var eyes := _eyes[one].lerp(_eyes[two], share)
	face.gaze = Vector2(eyes.x, eyes.y)
	face.pupil = eyes.z
	_skin._blink = asin(clampf(eyes.w, 0.0, 1.0)) / PI
	face.lids = _left[one].lerp(_left[two], share)
	face.right_lids = _right[one].lerp(_right[two], share)
	var mouth := _mouth[one].lerp(_mouth[two], share)
	face.open = mouth.x
	face.teeth = mouth.y
	face.wince = mouth.z
	face.daze = mouth.w
	var ears := _ears[one].lerp(_ears[two], share)
	_skin._springs.perk = ears.x
	_skin._springs.wag = ears.y
	var soaked := _soaked[one].lerp(_soaked[two], share)
	if not is_equal_approx(soaked.y, _skin._dipped):
		_skin.set_dipped(soaked.y)
	if not is_equal_approx(soaked.x, _skin._wet):
		_skin.set_wet(soaked.x)
	if not is_equal_approx(soaked.z, _skin._snowy):
		_skin.set_snowy(soaked.z)
	var a := one * _shapes.size()
	var b := two * _shapes.size()
	for i in _shapes.size():
		var weight := lerpf(_weights[a + i], _weights[b + i], share)
		if not is_equal_approx(weight, _shapes[i].value):
			_skin._set_shape(_shapes[i], weight)
	_skin._paint_face()


func resume() -> void:
	if not is_instance_valid(_skin) or not _skin._on_tape:
		return
	show(_live, _live, 0.0)
	_skin._blink = _was_blink
	_skin._mood_left = _was_left
	_skin._springs.active = _was_active
	_skin._on_tape = false
