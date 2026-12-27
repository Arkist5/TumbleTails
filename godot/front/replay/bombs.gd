class_name ReplayBombs
extends Node3D
## Keep the arc, tether and clock ticks after the real bomb is gone.
## Each clock has to turn to face the new lens, just as in live play.

var _paths: Dictionary[int, ReplayTape.Track] = {}
var _clocks: Dictionary[int, ReplayTape.Paint] = {}
var _stand_ins: Dictionary[int, TailBomb] = {}


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func forget() -> void:
	_paths.clear()
	_clocks.clear()
	clear()


func cut(begin: float, end: float) -> ReplayBombs:
	var clip := ReplayBombs.new()
	for id: int in _paths:
		var path := _paths[id]
		if path.times[0] <= end and path.times[-1] >= begin:
			clip._paths[id] = path.cut(begin, end)
			clip._clocks[id] = _clocks[id].cut(begin, end)
	return clip


## Every frame while the tape runs.
func watch(mode: Mode, now: float) -> void:
	if not mode is TickMode:
		return
	for bomb in (mode as TickMode).bombs:
		var id := bomb.get_instance_id()
		if not _paths.has(id):
			_paths[id] = ReplayTape.Track.new()
			_clocks[id] = ReplayTape.Paint.new()
		_paths[id].add(now, bomb._look.global_transform, true)
		_clocks[id].add(now, [bomb._hand.rotation.z, bomb._hammer.rotation.z, bomb._heat.albedo_color.a,
				bomb._string.visible, bomb._twine.get_shader_parameter(&"from_point"), bomb._speed])


func show_at(at: float, eye: Vector3) -> void:
	for id in _paths:
		var path := _paths[id]
		var there := at >= path.times[0] and at <= path.times[-1]
		if there and not _stand_ins.has(id):
			var clock := TailBomb.new()
			clock.process_mode = Node.PROCESS_MODE_DISABLED
			_stand_ins[id] = clock
			add_child(clock)
		if not _stand_ins.has(id):
			continue
		var copy := _stand_ins[id]
		copy.visible = there
		if not there:
			continue
		var state: Array = _clocks[id].value_at(at)
		var pose := path.spot_at(at)
		var away := pose.origin - eye
		if away.cross(Vector3.UP).length_squared() > 0.001:
			var lean := Basis(Vector3.BACK, clampf(-state[5].x * 0.05, -0.5, 0.5))
			pose.basis = (Basis.looking_at(away.normalized(), Vector3.UP) * lean).scaled(pose.basis.get_scale())
		copy._look.global_transform = pose
		copy._hand.rotation.z = state[0]
		copy._hammer.rotation.z = state[1]
		copy._heat.albedo_color.a = state[2]
		var tail: Vector3 = state[4] if state[4] is Vector3 else pose.origin
		var knot := pose * Vector3(0, -0.44, 0)
		copy._twine.set_shader_parameter(&"from_point", tail)
		copy._twine.set_shader_parameter(&"to_point", knot)
		copy._twine.set_shader_parameter(&"bend", tail.lerp(knot, 0.5) - state[5] * 0.05 + Vector3.UP * 0.1)
		copy._string.visible = state[3]


func clear() -> void:
	for id in _stand_ins:
		_stand_ins[id].hide()
		_stand_ins[id].queue_free()
	_stand_ins.clear()
