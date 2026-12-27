class_name CallOut
extends Control
## One comic word on a jagged burst. Used rarely, so it still means something.
## Drawn flat over the picture so its colours stay loud in any light.

const LIFE := 0.78
const SPIKES := 22
const LETTERS := 92
## Animals and their name tags take up about this much room round their middle.
const BODY := Vector2(75, 105)

var _word := ""
var _colour := Color.WHITE
var _where := Vector3.ZERO
var _age := 0.0
var _tilt := randf_range(-0.2, 0.2)
var _size := 1.0
var _aside := Vector2.INF
var _bodies: Array[Vector3] = []
var _names: Array[Rect2] = []
var _pane: Pane


func _init(word: String, colour: Color, size_of: float, where: Vector3, bodies: Array[Vector3] = [], names: Array[Rect2] = []) -> void:
	_word = word
	_colour = colour
	_size = size_of
	_where = where
	_bodies = bodies
	_names = names
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_age += delta
	_where += Vector3.UP * delta * 0.7
	if _age > LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var view := Pane.eye(self, _where)
	if view == null or view.is_position_behind(_where):
		return
	_pane = null
	for pane in Pane.now:
		if pane.camera == view:
			_pane = pane
	if _pane and not _pane.can_see(_where):
		return
	var room := _pane.area(get_viewport_rect().size) if _pane else Rect2(Vector2.ZERO, get_viewport_rect().size)
	var wide := Look.title.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
	var half := Vector2(wide * 0.5 + 74.0, 104.0)
	var hit := _spot(view, _where)
	if _aside == Vector2.INF:
		_aside = _find_room(hit, half * _size, view, room)
	var at := _inside(hit + _aside, half * _size, room)
	var pop := Look.ease_back(clampf(_age / 0.16, 0.0, 1.0)) * (1.0 - smoothstep(LIFE - 0.14, LIFE, _age))
	draw_set_transform(at, _tilt, Vector2.ONE * maxf(0.001, pop * _size))
	_burst(half, 9.0, Look.INK)
	_burst(half, 0.0, _colour)
	var base := Vector2(-wide * 0.5, LETTERS * 0.35)
	draw_string_outline(Look.title, base, _word, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, 26, Look.INK)
	draw_string(Look.title, base, _word, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, Color.WHITE)


## Beside the hit, where it covers the two of them least. It stays on that side.
func _find_room(hit: Vector2, half: Vector2, view: Camera3D, room: Rect2) -> Vector2:
	var bodies: Array[Vector2] = []
	for body in _bodies:
		bodies.append(_spot(view, body))
	var best := Vector2.ZERO
	var least := INF
	for way: Vector2 in [Vector2(0, -1), Vector2(0.8, -0.8), Vector2(-0.8, -0.8), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
		var aside := way * (half + BODY + Vector2(40, 20))
		var at := _inside(hit + aside, half, room)
		var cost := 0.0 if way.y < 0.0 else 0.15
		for body in bodies:
			var over := (half + BODY - (body - at).abs()).max(Vector2.ZERO) / BODY
			cost += minf(over.x, 1.0) * minf(over.y, 1.0)
		for name in _names:
			var covered := name.intersection(Rect2(at - half * 0.85, half * 1.7))
			cost += 0.6 * covered.get_area() / maxf(1.0, name.get_area())
		if cost < least - 0.01:
			least = cost
			best = aside
	return best


func _inside(at: Vector2, half: Vector2, room: Rect2) -> Vector2:
	return at.clamp(room.position + half + Vector2(20, 130), room.end - half - Vector2(20, 20))


func _spot(view: Camera3D, point: Vector3) -> Vector2:
	return _pane.place(point, get_viewport_rect().size) if _pane else view.unproject_position(point)


func _burst(half: Vector2, extra: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for index in SPIKES:
		var turn := index * TAU / SPIKES
		var far := (1.0 if index % 2 == 0 else 0.76) * (1.0 + 0.1 * sin(index * 2.3))
		var at := Vector2(sin(turn), cos(turn)) * half * far
		points.append(at + at.normalized() * extra)
	draw_colored_polygon(points, colour)
