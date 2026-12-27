class_name ToyTrail
extends SwingTrail
## The swoosh behind a swung toy: a ribbon after any point, not only a paw.

const STEPS := 5

var _point := Callable()
var _wide := 0.2


func chase(point: Callable, seconds: float, colour: Color, wide: float) -> void:
	_point = point
	_left = seconds
	_colour = colour
	_wide = wide
	_points.clear()


func _process(delta: float) -> void:
	if is_free():
		return
	_clock += delta
	_left -= delta
	if _left > 0.0:
		var at: Vector3 = _point.call() if _point.is_valid() else Vector3.INF
		if at == Vector3.INF:
			_left = 0.0
		else:
			_points.append([at, _clock])
	while _points and _clock - _points[0][1] > LIFE:
		_points.pop_front()
	_ribbon()


## Smooth between the frames, bright along the middle, nothing at the edges.
func _ribbon() -> void:
	_mesh.clear_surfaces()
	var view := Pane.eye(self, _points[-1][0] if _points else global_position)
	if _points.size() < 3 or view == null:
		return
	var eye := view.global_position
	var line := PackedVector3Array()
	var fresh := PackedFloat32Array()
	for i in _points.size() - 1:
		var a: Vector3 = _points[maxi(i - 1, 0)][0]
		var b: Vector3 = _points[i][0]
		var c: Vector3 = _points[i + 1][0]
		var d: Vector3 = _points[mini(i + 2, _points.size() - 1)][0]
		for step in STEPS:
			var t := float(step) / STEPS
			line.append(b.cubic_interpolate(c, a, d, t))
			fresh.append(1.0 - (_clock - lerpf(_points[i][1], _points[i + 1][1], t)) / LIFE)
	for edge: float in [-1.0, 1.0]:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in line.size():
			var side := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).cross(eye - line[i]).normalized()
			var young := clampf(fresh[i], 0.0, 1.0)
			_mesh.surface_set_color(Color(_colour, 0.8 * young * young))
			_mesh.surface_add_vertex(line[i])
			_mesh.surface_set_color(Color(_colour, 0.0))
			_mesh.surface_add_vertex(line[i] + side * edge * _wide * (0.2 + 0.8 * young))
		_mesh.surface_end()
