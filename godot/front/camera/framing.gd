class_name Framing
## The maths of fitting points in view for a camera with a fixed angle.


## Where to put a camera with this basis so every point fits, with `pad` metres round each and
## `border` (x, top, bottom) of the half-screen kept clear. A positive
## `aside` takes room from the right margin and gives it to the left one.
static func fit(points: PackedVector3Array, pads: PackedFloat32Array, view: Basis, fov: float, aspect: float, border: Vector3, least: float, aside := 0.0) -> Vector3:
	var high := tan(deg_to_rad(fov) * 0.5)
	var wide := high * aspect * (1.0 - border.x)
	var shift := high * aspect * aside
	var up := high * (1.0 - border.y)
	var down := high * (1.0 - border.z)
	var right := -INF
	var left := INF
	var top := -INF
	var bottom := INF
	var nearest := INF
	var inverse := view.inverse()
	for index in points.size():
		# z grows away from the camera here.
		var p := inverse * points[index]
		var depth := -p.z
		var pad := pads[index]
		right = maxf(right, p.x + pad - depth * (wide + shift))
		left = minf(left, p.x - pad + depth * (wide - shift))
		top = maxf(top, p.y + pad - depth * up)
		bottom = minf(bottom, p.y - pad + depth * down)
		nearest = minf(nearest, depth)
	# Pull back until both the widest pair and the tallest pair fit, then centre each way.
	var back_x := (left - right) / (2.0 * wide)
	var back_y := (bottom - top) / (up + down)
	var back := minf(minf(back_x, back_y), nearest - least)
	var x := (right + left) * 0.5 + back * shift
	var y := (top + bottom + back * (up - down)) * 0.5
	return view * Vector3(x, y, -back)


## Smallest correction when a sudden launch takes somebody through the
## border faster than the tracking spring can react. Keep the current lens,
## shift sideways first and back out only if no lateral shift can fit both.
static func contain(eye: Vector3, points: PackedVector3Array, view: Basis, fov: float,
		aspect: float, padding: float, border: Vector3) -> Vector3:
	if points.is_empty():
		return eye
	var inverse := view.inverse()
	var tangent := tan(deg_to_rad(fov) * .5)
	var wide := tangent * aspect * (1.0 - border.x)
	var up := tangent * (1.0 - border.y)
	var down := tangent * (1.0 - border.z)
	var lo := Vector2(-INF,-INF)
	var hi := Vector2(INF,INF)
	for at in points:
		var p := inverse * (at - eye)
		lo.x = maxf(lo.x, p.x + padding + wide * p.z)
		lo.y = maxf(lo.y, p.y + padding + up * p.z)
		hi.x = minf(hi.x, p.x - padding - wide * p.z)
		hi.y = minf(hi.y, p.y - padding - down * p.z)
	var back := maxf(0., maxf((lo.x - hi.x) / (2. * wide), (lo.y - hi.y) / (up + down)))
	var shift := Vector3(clampf(0.,lo.x - back * wide,hi.x + back * wide),
			clampf(0.,lo.y - back * up,hi.y + back * down),back)
	return eye + view * shift
