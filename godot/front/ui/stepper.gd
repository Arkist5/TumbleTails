class_name Stepper
extends Control
## One settings row: a name, and a value you step left and right.

signal changed(value: int)

var title := ""
var names: Array[String] = []
var value := 0
var minimum := 0
var focused := false
## Volume rows show ten pips instead of words.
var pips := false
var wrap := false

var _glow := 0.0
var _bump := 0.0
var _side := 0


func _init(what := "", options: Array[String] = [], start := 0, wide := 760.0) -> void:
	title = what
	names = options
	value = start
	pips = options.is_empty()
	custom_minimum_size = Vector2(wide, 66)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP


func top() -> int:
	return 10 if pips else names.size() - 1


func step(way: int) -> void:
	var next := value + way
	if wrap or not pips and names.size() <= 2:
		next = posmod(next, top() + 1)
	next = clampi(next, minimum, top())
	_side = way
	_bump = 1.0
	if next != value:
		value = next
		changed.emit(value)
	queue_redraw()


func click() -> void:
	step(1)


func nudge() -> void:
	_bump = 0.4


## Both strips always have a selection. Point at the row that will move,
## including when its card is already yellow.
func pointer(card: Rect2, scale_: float = 1.) -> void:
	var tip := Vector2(card.get_center().x, card.position.y - 3.)
	var span := Vector2(22., 21.) * scale_
	var points := PackedVector2Array([tip - span, tip + Vector2(span.x, -span.y), tip])
	draw_colored_polygon(points, Look.SUN)
	points.append(points[0])
	draw_polyline(points, Look.INK, 5. * scale_, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		step(-1 if event.position.x < size.x * 0.73 else 1)


func _process(delta: float) -> void:
	var real := Tempo.real(delta)
	_glow = move_toward(_glow, 1.0 if focused else 0.0, real * 9.0)
	_bump = move_toward(_bump, 0.0, real * 6.0)
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var row := Rect2(Vector2.ZERO, size)
	if _glow > 0.0:
		draw_style_box(Look.box(Color(Look.SUN, _glow), 22, 4, Color(Look.INK, _glow)), row.grow(2))
	draw_string(Look.strong, Vector2(24, size.y * 0.5 + 10), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Look.INK)
	var box := Rect2(size.x * 0.48, 8, size.x * 0.5, size.y - 16)
	draw_style_box(Look.box(Look.FOAM, 20, 4), box)
	var middle := box.get_center()
	for way in [-1, 1]:
		var push: float = 6.0 * _bump * way if _side == way else 0.0
		var open: bool = wrap or (value > 0 if way < 0 else value < top()) or names.size() == 2
		var arrow := Icons.get_icon("left" if way < 0 else "right", Look.INK if open else Color("b9c6d6"))
		draw_texture_rect(arrow, Rect2(middle.x + way * (box.size.x * 0.5 - 28) - 16 + push, middle.y - 16, 32, 32), false)
	if pips:
		var gap := (box.size.x - 120.0) / 10.0
		for index in 10:
			var on := index < value
			var tall := 14.0 + 1.6 * index
			draw_style_box(Look.box(Look.TEAL if on else Color("dbe5ea"), 5, 0), Rect2(box.position.x + 62 + index * gap, middle.y - tall * 0.5, gap - 6, tall))
	else:
		var words := names[value]
		var wide := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string(Look.title, Vector2(middle.x - wide * 0.5, middle.y + 10), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Look.INK)
