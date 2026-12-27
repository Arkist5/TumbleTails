class_name MotionEaseOff
extends RefCounted
## Inertialised transitions. When the wanted controls jump, the difference (and the speed the animal was
## moving at) is kept and bled away, so nothing ever pops and momentum carries into the next move.

## Loose parts settle later than the hips, which gives every hand-over a little overlap.
const DRAG: Array[float] = [1.1, 1.1, 1.0, 0.85, 0.9, 0.9, 0.75, 0.75, 1.0, 1.0, 0.9, 0.9, 1.0, 1.0, 1.0]

var out := PackedVector3Array()
## The controls one step before `out`, and how long that step was: together, how fast each is moving.
var _out_was := PackedVector3Array()
var _out_dt := 1.0
var _off := PackedVector3Array()
var _off_speed := PackedVector3Array()
## Speed at the last hand-over and what was wanted a tick ago. The new source only shows its own speed one
## tick later; until that is taken off, a hand-over during a fast move would count its speed twice.
var _carried := PackedVector3Array()
var _want_was := PackedVector3Array()
var _owed := false
var _rate := 0.0
var _wanted_rate := 0.0
var _busy := false


func _init() -> void:
	for buffer: PackedVector3Array in [out, _out_was, _off, _off_speed, _carried, _want_was]:
		buffer.resize(MotionRig.COUNT)


func cut(to: PackedVector3Array) -> void:
	out = to.duplicate()
	_out_was = out.duplicate()
	_busy = false


## `jump` above 0 means the source of `want` changed this tick; it is the rate the difference fades at.
func step(want: PackedVector3Array, dt: float, jump: float) -> void:
	if jump > 0.0:
		_rate = jump
		_wanted_rate = jump
		_busy = true
		_owed = true
		for i in MotionRig.COUNT:
			var gap := out[i] - want[i]
			var speed := (out[i] - _out_was[i]) / _out_dt
			if i == MotionRig.PELVIS or i == MotionRig.ARM_L or i == MotionRig.ARM_R:
				gap.x = wrapf(gap.x, -180.0, 180.0)
				gap.y = wrapf(gap.y, -180.0, 180.0)
			_off[i] = gap
			# Whole turns dropped above are not movement.
			out[i] = want[i] + gap
			_carried[i] = speed
			_off_speed[i] = _capped(i, speed)
		# A fully twisted charge interrupted by a swing can put the old
		# wrist more than a metre from the new pose. Give just the largest
		# changes a gentler start. The incoming clip keeps its own clock.
		if _rate > 36.0:
			var body := _off[MotionRig.PELVIS].length() + _off[MotionRig.TORSO].length()
			var arm := maxf(_off[MotionRig.ARM_L].length(), _off[MotionRig.ARM_R].length())
			var arc := body + arm * 0.65 + _off[MotionRig.HIP].length() * 90.0
			_rate = clampf(8200.0 / maxf(arc, 1.0), 34.0, _rate)
	elif _owed:
		_owed = false
		for i in MotionRig.COUNT:
			_off_speed[i] += _capped(i, _carried[i] - (want[i] - _want_was[i]) / dt) - _capped(i, _carried[i])
	_want_was = want.duplicate()
	_out_was = out
	_out_dt = dt
	out = want.duplicate()
	if not _busy:
		return
	var left := 0.0
	for i in MotionRig.COUNT:
		var w := _rate * DRAG[i]
		var fade := exp(-w * dt)
		var push := _off_speed[i] + _off[i] * w
		_off[i] = (_off[i] + push * dt) * fade
		_off_speed[i] = (_off_speed[i] - push * (w * dt)) * fade
		left = maxf(left, _off[i].length_squared())
		out[i] += _off[i]
	_busy = left > 1e-5
	# Be back up to the intended rate before the paw moves forward.
	_rate = move_toward(_rate, _wanted_rate, dt * 650.0)


func _capped(i: int, speed: Vector3) -> Vector3:
	return speed.limit_length(3.0 if i == MotionRig.HIP else 520.0)
