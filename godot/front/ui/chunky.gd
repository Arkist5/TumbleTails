class_name Chunky
extends Control
## The game's button: a fat rounded slab with a navy outline and a lip you can press down.

signal pressed

enum Style { CREAM, GOLD, TEAL, CORAL }

const FILL := {
	Style.CREAM: [Color("fffdf1"), Color("ffffff"), Color("d5e3ea")],
	Style.GOLD: [Look.SUN, Look.SUN_TOP, Look.SUN_LIP],
	Style.TEAL: [Look.TEAL, Look.TEAL_TOP, Look.TEAL_LIP],
	Style.CORAL: [Color("ff5f78"), Color("ff97a8"), Color("d92c48")],
}

var text := "":
	set(value):
		text = value
		queue_redraw()
var icon := ""
var style := Style.CREAM
var font_size := 40
var focused := false
var disabled := false
## A number in a red dot on the corner, for something new behind this button.
var badge := 0

var _glow := 0.0
var _push := 0.0
var _scale_now := 1.0
var _scale_speed := 0.0
var _time := 0.0
var _hover := false


func _init(words := "", look := Style.CREAM, size_wanted := Vector2(420, 92), picture := "", letters := 40) -> void:
	text = words
	style = look
	icon = picture
	font_size = letters
	custom_minimum_size = size_wanted
	size = size_wanted
	mouse_filter = Control.MOUSE_FILTER_STOP


## A firm squash, then the signal.
func click() -> void:
	_push = 1.0
	_scale_speed -= 2.4
	pressed.emit()


func nudge() -> void:
	_scale_speed += 1.6


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not disabled:
		accept_event()
		click()


func _process(delta: float) -> void:
	var step := minf(Tempo.real(delta), 0.05)
	_time += step
	var to := 1.055 if focused else 1.0
	_scale_speed += ((to - _scale_now) * 420.0 - _scale_speed * 24.0) * step
	_scale_now += _scale_speed * step
	_glow = move_toward(_glow, 1.0 if focused else 0.0, step * 9.0)
	_push = move_toward(_push, 0.0, step * 5.5)
	pivot_offset = size * 0.5
	scale = Vector2.ONE * _scale_now
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var colours: Array = FILL[style]
	var radius := minf(size.y * 0.42, 34.0)
	var deep := 9.0
	var down := Vector2(0, deep * 0.8 * _push)
	var rect := Rect2(Vector2.ZERO, size - Vector2(0, deep))
	if _glow > 0.0:
		var out := 9.0 + 2.0 * sin(_time * 5.0)
		var halo := Look.box(Color(1, 1, 1, _glow), radius + out, 0)
		draw_style_box(Look.box(Color(Look.INK, 0.35 * _glow), radius + out + 3, 0), Rect2(rect.position + down, rect.size + Vector2(0, deep) - down).grow(out + 3))
		draw_style_box(halo, Rect2(rect.position + down, rect.size + Vector2(0, deep) - down).grow(out))
	draw_style_box(Look.box(Look.INK, radius, 0), Rect2(rect.position + Vector2(0, deep), rect.size))
	rect.position += down
	draw_style_box(Look.box(colours[2], radius, 5), rect)
	var face := rect.grow(-5.0)
	face.size.y -= 9.0
	draw_style_box(Look.box(colours[1], radius - 5, 0), face)
	face.position.y += 5.0
	face.size.y -= 5.0
	draw_style_box(Look.box(colours[0], radius - 6, 0), face)
	_content(rect)
	if disabled:
		draw_style_box(Look.box(Color(1, 1, 1, 0.45), radius, 0), rect)
	if badge:
		var spot := Vector2(size.x - 14.0, 10.0 + 3.0 * sin(_time * 5.0))
		draw_circle(spot, 27, Look.INK, true, -1, true)
		draw_circle(spot, 22, Look.CORAL, true, -1, true)
		var wide := Look.title.get_string_size(str(badge), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		draw_string(Look.title, spot + Vector2(-wide * 0.5, 9.5), str(badge), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color.WHITE)


func _content(rect: Rect2) -> void:
	var ink := Color.WHITE if style == Style.CORAL else Look.INK
	var words := Look.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var picture := font_size * 1.05 if icon else 0.0
	var gap := 16.0 if icon and text else 0.0
	var x := rect.position.x + (rect.size.x - words.x - picture - gap) * 0.5
	var middle := rect.position.y + rect.size.y * 0.5 - 3.0
	if icon:
		draw_texture_rect(Icons.get_icon(icon, ink), Rect2(x, middle - picture * 0.5, picture, picture), false)
	draw_string(Look.title, Vector2(x + picture + gap, middle + font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
