class_name Tempo
extends Node
## The one owner of Engine.time_scale: hit-stop and slow motion, measured in real seconds.

const FREEZE := 0.04
## A jump straight from 4% to full speed lets a pinned fighter take a
## whole tick of accumulated contact impulses at 25 times the step size.
## Relax the pause in the same hit window, capping each increase against
## the last step Jolt really took (a draw need not contain a physics tick).
const STEP_UP := 2.8

# The scale this frame's delta was made with. Engine.time_scale may already hold the next one.
static var _applied := 1.0

var _freeze := 0.0
var _step_scale := 1.0
var _releasing := false
var _resume_frame := -1
var _menu_scale := 1.0
var _slow := 0.0
var _slow_length := 1.0
var _slow_scale := 1.0
var _rest := 0.0

## The replay runs time itself while this is not negative.
var held := -1.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100


func _exit_tree() -> void:
	_applied = 1.0
	Engine.time_scale = 1.0


## Real seconds in this frame, whatever the time scale is.
static func real(delta: float) -> float:
	return delta / maxf(_applied, 0.001)


func hit_stop(seconds: float) -> void:
	# Back-to-back freezes read as lag, not as weight.
	if not Settings.values.hitstop or _rest > 0.0 or _slow > 0.0:
		return
	_releasing = true
	_freeze = seconds
	_rest = seconds + 0.28


func slow_motion(scale: float, seconds: float) -> void:
	_slow_scale = scale
	_slow = seconds
	_slow_length = seconds


func is_slow() -> bool:
	return _slow > 0.0


func clear() -> void:
	_freeze = 0.0
	_releasing = false
	_step_scale = 1.0
	_slow = 0.0
	Engine.time_scale = 1.0


func _physics_process(delta: float) -> void:
	if not get_tree().paused and held < 0.0:
		_step_scale = delta * Engine.physics_ticks_per_second


## Menus run at full speed. Put the live step back before unpausing.
func resume() -> void:
	if _releasing and held < 0.0:
		# A resume arriving before _process still has a menu delta.
		# Treating it as 4% time would consume 25 frames of cooldown.
		_resume_frame = Engine.get_process_frames()
		_menu_scale = Engine.time_scale
		Engine.time_scale = minf(1., _step_scale)


static func impact_scale(remaining: float, frame: float) -> float:
	var quantum := maxf(frame, 1.0 / Engine.physics_ticks_per_second)
	var left := maxi(1, ceili(remaining / quantum - .0001))
	return maxf(FREEZE, pow(STEP_UP, -left))


func _process(delta: float) -> void:
	_applied = _menu_scale if _resume_frame == Engine.get_process_frames() else Engine.time_scale
	var step := real(delta)
	if get_tree().paused:
		Engine.time_scale = 1.0
		return
	if held >= 0.0:
		Engine.time_scale = held
		return
	_rest = maxf(0.0, _rest - step)
	var scale := 1.0
	if _slow > 0.0:
		_slow = maxf(0.0, _slow - step)
		# Ease out of it so the world speeds back up instead of snapping.
		var left := _slow / _slow_length
		scale = lerpf(1.0, _slow_scale, smoothstep(0.0, 0.35, left))
	if _freeze > 0.0:
		scale = minf(scale, impact_scale(_freeze, step))
		_freeze = maxf(0.0, _freeze - step)
	if _releasing:
		scale = minf(scale, maxf(FREEZE, _step_scale * STEP_UP))
		if scale >= 1.0:
			_releasing = false
	Engine.time_scale = scale
