class_name CameraDials
extends Control
## Sets the follow camera while the fight goes on. Up and down pick a row, left and right change it, and a mouse
## can drag. What it says is kept with the other settings when it closes.

const WIDE := 520.0
const HEAD := 96.0
const ROW := 84.0
const FOOT := 128.0
const EDGE := 36.0

var players: Players
var sound: Sound
var at := 0

var _names: Array = Settings.DIALS.keys()
var _come := 0.0
var _drag := -1
var _hold := Vector2i.ZERO
var _wait := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func open() -> void:
	_come = 0.0
	_hold = Vector2i.ZERO
	show()


func close() -> void:
	if not visible:
		return
	hide()
	_drag = -1
	_hold = Vector2i.ZERO
	Settings.write()


func is_open() -> bool:
	return visible


func _process(delta: float) -> void:
	if not visible or get_tree().paused:
		return
	var step := Tempo.real(delta)
	_come = minf(_come + step / 0.25, 1.0)
	if _hold != Vector2i.ZERO:
		_wait -= step
		if _wait <= 0.0:
			_wait = 0.07 if _hold.x else 0.16
			_nudge(_hold)
	queue_redraw()


## Before Players hears of it, or the D-pad would wave at everybody.
func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	var way := Vector2i.ZERO
	if event is InputEventJoypadButton:
		way = {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}.get(event.button_index, Vector2i.ZERO)
	elif event is InputEventKey and _arrows_are_free():
		way = {KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT}.get(event.physical_keycode if event.physical_keycode else event.keycode, Vector2i.ZERO)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = -1
		if event.pressed:
			_press(make_input_local(event).position)
		return
	elif event is InputEventMouseMotion and _drag >= 0:
		_slide(make_input_local(event).position.x)
		return
	if way == Vector2i.ZERO:
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	if event.is_pressed():
		_hold = way
		_wait = 0.35
		_nudge(way)
	elif way == _hold:
		_hold = Vector2i.ZERO


func _arrows_are_free() -> bool:
	return players.seat_of(players.halves[1]) < 0


func _nudge(way: Vector2i) -> void:
	if way.y:
		at = posmod(at + way.y, _names.size())
		sound.ui("move", 0.3)
	else:
		var dial: Array = Settings.DIALS[_names[at]]
		_put(at, Settings.follow[_names[at]] + way.x * dial[3])


func _put(row: int, value: float) -> void:
	var dial: Array = Settings.DIALS[_names[row]]
	var to := clampf(snappedf(value, dial[3]), dial[1], dial[2])
	if to != Settings.follow[_names[row]]:
		Settings.follow[_names[row]] = to
		sound.ui("move", 0.25)


func start_values() -> void:
	for name: String in _names:
		Settings.follow[name] = Settings.DIALS[name][4]


func _press(point: Vector2) -> void:
	if _button(0).has_point(point):
		start_values()
		sound.ui("ok", 0.5)
		return
	if _button(1).has_point(point):
		sound.ui("ok", 0.5)
		close()
		return
	for row in _names.size():
		if _row(row).has_point(point):
			at = row
			_drag = row
			_slide(point.x)
			return


func _slide(x: float) -> void:
	var line := _line(_drag)
	var dial: Array = Settings.DIALS[_names[_drag]]
	_put(_drag, lerpf(dial[1], dial[2], clampf((x - line.position.x) / line.size.x, 0.0, 1.0)))


# ---- Where everything is ----------------------------------------------------------------

func card() -> Rect2:
	var tall := HEAD + ROW * _names.size() + FOOT
	return Rect2(size.x - (WIDE + 40.0) * Look.ease_back(_come), (size.y - tall) * 0.5, WIDE, tall)


func _row(row: int) -> Rect2:
	var all := card()
	return Rect2(all.position + Vector2(12, HEAD + ROW * row), Vector2(WIDE - 24, ROW))


func _line(row: int) -> Rect2:
	var place := _row(row)
	return Rect2(place.position + Vector2(EDGE - 12, 58), Vector2(WIDE - EDGE * 2, 10))


func _button(which: int) -> Rect2:
	var all := card()
	var wide := (WIDE - EDGE * 2 - 16) * 0.5
	return Rect2(all.position.x + EDGE + (wide + 16) * which, all.end.y - 118, wide, 58)


func _draw() -> void:
	var all := card()
	draw_style_box(Look.box(Look.INK, 32, 0), Rect2(all.position + Vector2(0, 8), all.size))
	draw_style_box(Look.box(Look.CREAM, 32, 5), all)
	_write(Look.title, all.position + Vector2(EDGE, 64), "Camera", 46, Look.INK)
	for row in _names.size():
		var name: String = _names[row]
		var dial: Array = Settings.DIALS[name]
		var value: float = Settings.follow[name]
		var place := _row(row)
		if row == at:
			draw_style_box(Look.box(Color(Look.SUN, 0.45), 20, 0), place)
		_write(Look.strong, place.position + Vector2(EDGE - 12, 40), dial[0], 30, Look.INK)
		var number := (String.num(value, 1) if dial[3] < 1.0 else str(int(value))) + str(dial[5])
		if name == "swing" and value == 0.0:
			number = "Never"
		var long := Look.title.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		_write(Look.title, Vector2(place.end.x - EDGE + 12 - long, place.position.y + 41), number, 32, Look.INK)
		var line := _line(row)
		var share := inverse_lerp(dial[1], dial[2], value)
		draw_style_box(Look.box(Color(Look.INK, 0.22), 5, 0), line)
		draw_style_box(Look.box(Look.TEAL, 5, 0), Rect2(line.position, Vector2(line.size.x * share, line.size.y)))
		var knob := line.position + Vector2(line.size.x * share, line.size.y * 0.5)
		draw_circle(knob, 14.0, Look.INK, true, -1.0, true)
		draw_circle(knob, 10.0, Look.SUN if row == at else Look.CREAM, true, -1.0, true)
	for which in 2:
		var slab := _button(which)
		draw_style_box(Look.box(Look.SUN if which else Color("d5e3ea"), 20, 4), slab)
		var words: String = ["Start values", "Save"][which]
		var long := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		_write(Look.title, Vector2(slab.get_center().x - long * 0.5, slab.get_center().y + 11), words, 30, Look.INK)
	var pad := players.latest.is_pad()
	var tip := "D-pad to change, View button to save" if pad else ("Arrows to change, C to save" if _arrows_are_free() else "Drag to change, C to save")
	var wide := Look.strong.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	_write(Look.strong, Vector2(all.get_center().x - wide * 0.5, all.end.y - 22), tip, 23, Color(Look.INK, 0.8))


func _write(font: Font, where: Vector2, text: String, letters: int, colour: Color) -> void:
	draw_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, colour)
