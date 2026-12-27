class_name ReelTicket
extends Control
## A shortcut on the podium. It stays out of the focus order so the
## three familiar ways out are always in the same place.

signal open

var players: Players
var count := 0
var _over := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size = Vector2(385, 70)
	mouse_entered.connect(func() -> void: _over = true)
	mouse_exited.connect(func() -> void: _over = false)
	hide()


func offer(number: int) -> void:
	count = number
	visible = count > 0
	_over = false


func _process(_delta: float) -> void:
	if visible:
		position = Vector2(330, get_viewport_rect().size.y - 91)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		open.emit()


func _draw() -> void:
	var plate := Rect2(Vector2.ZERO, size)
	draw_style_box(Look.box(Look.INK, 26, 4, Look.CREAM if _over else Look.SUN_TOP), plate)
	for x: float in [16.0, size.x - 16]:
		for y: float in [21.0, 35.0, 49.0]:
			draw_circle(Vector2(x, y), 4.0, Look.SUN_TOP, true, -1, true)
	Glyphs.draw_for(self, Vector2(60, 34), players.latest, &"more", 44)
	draw_string(Look.title, Vector2(96, 47), "Blooper reel", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Look.CREAM)
	draw_circle(Vector2(size.x - 57, 35), 22, Look.SUN, true, -1, true)
	draw_string(Look.title, Vector2(size.x - 65, 45), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Look.INK)
