class_name StickerSpot
extends Control
## One place in the sticker book: the sticker, or the outline of the one that is missing.

signal pressed

const SIZE := Vector2(196, 204)

var entry: Dictionary
var got := false
## Counts up from a negative wait: a new sticker is pressed onto the page as it passes 0.
var landing := 99.0
var focused := false
var disabled := false

var _picture: Texture2D
var _tilt := 0.0
var _size_now := 1.0
var _size_speed := 0.0
var _time := 0.0


func _init(what: Dictionary, order: int) -> void:
	entry = what
	_picture = StickerBook.picture(what.id)
	# Nobody sticks them in quite straight.
	_tilt = deg_to_rad([-4.0, 3.0, -1.5, 5.0, -3.0, 2.0, 4.0, -5.0][order % 8])
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func click() -> void:
	_size_speed -= 2.0
	pressed.emit()


func nudge() -> void:
	_size_speed += 2.2


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		click()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var step := minf(Tempo.real(delta), 0.05)
	_time += step
	landing += step
	_size_speed += (((1.14 if focused else 1.0) - _size_now) * 380.0 - _size_speed * 20.0) * step
	_size_now += _size_speed * step
	z_index = 1 if focused else 0
	queue_redraw()


func _draw() -> void:
	var middle := size * 0.5
	var side := 182.0
	if focused:
		var beat := 4.0 + 2.0 * sin(_time * 5.0)
		draw_style_box(Look.box(Color(Look.SUN, 0.5), 36, 5, Look.SUN_LIP), Rect2(Vector2.ZERO, size).grow(beat))
	var wobble := sin(_time * 2.6) * 0.03 if focused else 0.0
	var fall := clampf(landing / 0.28, 0.0, 1.0)
	if not got or fall < 1.0:
		# The missing one: its outline, faint, and the dashes to cut along.
		draw_set_transform(middle, _tilt, Vector2.ONE)
		draw_texture_rect(_picture, Rect2(-Vector2.ONE * side * 0.47, Vector2.ONE * side * 0.94), false, Color(0.08, 0.16, 0.32, 0.17))
		for dash in 28:
			var from := TAU * dash / 28.0
			draw_arc(Vector2.ZERO, side * 0.5, from, from + 0.12, 4, Color(Look.MUTED, 0.45), 3.5, true)
		if not got:
			draw_set_transform(middle, 0.0, Vector2.ONE)
			var wide := Look.title.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x
			draw_string(Look.title, Vector2(-wide * 0.5, 27), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 74, Color(Look.MUTED, 0.65))
	if got and landing > 0.0:
		var big := _size_now * lerpf(2.1, 1.0, fall * fall)
		draw_set_transform(middle + Vector2(5, 8) * big, _tilt + wobble, Vector2.ONE * big)
		draw_texture_rect(_picture, Rect2(-Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(0.06, 0.12, 0.27, 0.22 * fall))
		draw_set_transform(middle, _tilt + wobble, Vector2.ONE * big)
		draw_texture_rect(_picture, Rect2(-Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(1, 1, 1, clampf(landing * 9.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)
