class_name ClosetCard
extends Control
## One player's closet: three rows of clothes. Up and down pick a row, left and right flip
## through what they own, and the animal beside it wears it straight away.

signal changed

const SIZE := Vector2(424, 436)
const ROW := 98.0
const ICONS := {&"head": "hat", &"face": "face", &"back": "cape"}

var seat := 0
var row := 0

var _sound: Sound
var _device: Device
var _open := false
var _clock := 0.0
var _shake := 0.0
# Which way the last flip went, and how far it still has to slide.
var _slide: Array[float] = [0.0, 0.0, 0.0]


func _init(whose: int, sound: Sound) -> void:
	seat = whose
	_sound = sound
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func is_open() -> bool:
	return _open


## The row being changed, or nothing while the closet is shut.
func slot() -> StringName:
	return Wardrobe.SLOTS[row] if _open else &""


func open(device: Device) -> void:
	_device = device
	_open = true
	_clock = 0.0
	row = 0
	# Straight to the row with something new in it.
	for index in Wardrobe.SLOTS.size():
		if Closet.open_in(Wardrobe.SLOTS[index]).any(Closet.is_fresh):
			row = index
			break
	show()
	_sound.ui("ok", 0.6, 1.1)
	changed.emit()


func shut() -> void:
	if not _open:
		return
	_open = false
	hide()
	Settings.write()
	changed.emit()


func nudge() -> void:
	_shake = 1.0


func press(action: StringName) -> void:
	match action:
		&"up", &"down":
			row = posmod(row + (1 if action == &"down" else -1), Wardrobe.SLOTS.size())
			_sound.ui("move", 0.45, 1.0 if seat == 0 else 1.2)
			changed.emit()
		&"left", &"right":
			_flip(1 if action == &"right" else -1)
		&"alt":
			Closet.surprise(seat)
			_slide.fill(1.0)
			_sound.ui("toggle", 0.6)
			changed.emit()
		&"ok", &"back", &"more", &"pause":
			_sound.ui("ok" if action == &"ok" else "back", 0.6)
			shut()


func _flip(way: int) -> void:
	var here := Wardrobe.SLOTS[row]
	var choice: Array[StringName] = [&""]
	choice.append_array(Closet.open_in(here))
	var at := choice.find(Closet.outfit(seat).get(here, &""))
	var next := choice[posmod(at + way, choice.size())]
	Closet.put(seat, here, next)
	_slide[row] = float(way)
	_sound.ui("move", 0.5, 0.94 if way < 0 else 1.06)
	changed.emit()


func _process(delta: float) -> void:
	if not _open:
		return
	var step := Tempo.real(delta)
	_clock += step
	_shake = move_toward(_shake, 0.0, step * 3.0)
	for index in _slide.size():
		_slide[index] = Look.damp(_slide[index], 0.0, 16.0, step)
	queue_redraw()


func _draw() -> void:
	var colour := Look.PEOPLE[seat]
	var t := Look.ease_back(clampf(_clock / 0.24, 0.0, 1.0))
	# It grows out of the animal it belongs to.
	var root := Vector2(-30.0 if seat == 0 else SIZE.x + 30.0, SIZE.y * 0.5)
	draw_set_transform(root * (1.0 - t) + Vector2(sin(_shake * 26.0) * 10.0 * _shake, 0), 0.0, Vector2.ONE * maxf(t, 0.01))
	_card(colour)
	for index in Wardrobe.SLOTS.size():
		_row(index, Rect2(20, 48 + index * ROW, SIZE.x - 40, ROW - 10), colour)
	var left := Closet.still_wrapped().size()
	var more := Closet.adventures_left()
	var words := "You have everything!"
	if more and left:
		words = "%d match gifts   •   %d Adventure %s" % [left, more, "sets" if more != 1 else "set"]
	elif more:
		words = "%d more %s in Adventure" % [more, "sets" if more != 1 else "set"]
	elif left:
		words = "%d more gifts from party games" % left
	var letters := 19
	var wide := Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var x := (SIZE.x - wide - 32.0) * 0.5
	draw_texture_rect(Icons.get_icon("gift" if left else "star", Look.MUTED), Rect2(x, 343, 26, 26), false)
	draw_string(Look.strong, Vector2(x + 34, 364), words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Look.MUTED)
	_buttons()


func _card(colour: Color) -> void:
	draw_style_box(Look.box(Color(Look.DEEP, 0.18), 40, 0), Rect2(0, 20, SIZE.x, SIZE.y).grow(6))
	draw_style_box(Look.box(Look.INK, 36, 0), Rect2(0, 9, SIZE.x, SIZE.y))
	# A corner that points at the animal.
	var side := 1.0 if seat == 0 else -1.0
	var edge := 0.0 if seat == 0 else SIZE.x
	var middle := SIZE.y * 0.45
	draw_colored_polygon(PackedVector2Array([Vector2(edge + side * 10, middle - 30), Vector2(edge - side * 34, middle), Vector2(edge + side * 10, middle + 30)]), Look.INK)
	draw_style_box(Look.box(Look.CREAM, 36, 6), Rect2(Vector2.ZERO, SIZE))
	draw_colored_polygon(PackedVector2Array([Vector2(edge + side * 14, middle - 21), Vector2(edge - side * 23, middle), Vector2(edge + side * 14, middle + 21)]), Look.CREAM)
	draw_style_box(Look.box(colour, 18, 5), Rect2(SIZE.x * 0.5 - 92, -26, 184, 52))
	_centred(Look.title, Vector2(SIZE.x * 0.5, 0), "Closet", 31, Color.WHITE)


func _row(index: int, rect: Rect2, colour: Color) -> void:
	var here := Wardrobe.SLOTS[index]
	var on: StringName = Closet.outfit(seat).get(here, &"")
	var chosen := index == row
	if chosen:
		draw_style_box(Look.box(colour.lerp(Color.WHITE, 0.80), 24, 5, colour), rect)
	var badge := Vector2(rect.position.x + 42, rect.get_center().y)
	draw_circle(badge, 28, colour if chosen else Look.MUTED.lerp(Color.WHITE, 0.45), true, -1, true)
	draw_texture_rect(Icons.get_icon(ICONS[here], Color.WHITE), Rect2(badge - Vector2(19, 19), Vector2(38, 38)), false)
	var middle := rect.position.x + 84 + (rect.size.x - 84 - 12) * 0.5
	var y := rect.position.y
	_centred(Look.strong, Vector2(middle, y + 19), Wardrobe.SLOT_NAMES[here], 20, Look.MUTED)
	var words := Wardrobe.title(on)
	var letters := 30
	while letters > 20 and Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > 208.0:
		letters -= 1
	var slide := _slide[index]
	_centred(Look.title, Vector2(middle + slide * 46.0, y + 44), words, letters, Color(Look.INK if on else Look.MUTED, 1.0 - absf(slide) * 0.8))
	# One dot for bare, and one for each piece they own. New ones are gold.
	var choice: Array[StringName] = [&""]
	choice.append_array(Closet.open_in(here))
	var gap := minf(16.0, 210.0 / choice.size())
	for number in choice.size():
		var dot := Vector2(middle + (number - (choice.size() - 1) * 0.5) * gap, y + 71)
		var fresh := Closet.is_fresh(choice[number])
		if choice[number] == on:
			draw_circle(dot, 6.5, colour if chosen else Look.INK, true, -1, true)
		elif fresh:
			draw_circle(dot, 6.0 + sin(_clock * 6.0), Look.SUN_LIP, true, -1, true)
		else:
			draw_circle(dot, 4.0, Color(Look.INK, 0.28), true, -1, true)
	if chosen:
		var push := 3.0 * sin(_clock * 5.0)
		for way: float in [-1.0, 1.0]:
			var arrow := Vector2(middle + way * (128.0 + push + maxf(0.0, slide * way) * 12.0), y + 44)
			draw_texture_rect(Icons.get_icon("left" if way < 0 else "right", colour), Rect2(arrow - Vector2(17, 17), Vector2(34, 34)), false)


## What this player's own buttons do here: the bar below only speaks to whoever pressed last.
func _buttons() -> void:
	var x := 0.0
	var parts := [[&"ok", "Done"], [&"punch", "Surprise me"]]
	for part: Array in parts:
		x += Glyphs.width(_device.cap(part[0]), 38.0) + 10.0 + Look.strong.get_string_size(part[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 26.0
	x = (SIZE.x - x + 26.0) * 0.5
	for part: Array in parts:
		var wide := Glyphs.width(_device.cap(part[0]), 38.0)
		Glyphs.draw_for(self, Vector2(x + wide * 0.5, SIZE.y - 36), _device, part[0], 38.0)
		draw_string(Look.strong, Vector2(x + wide + 10, SIZE.y - 27), part[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Look.INK)
		x += wide + 36.0 + Look.strong.get_string_size(part[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x


func _centred(font: Font, middle: Vector2, words: String, letters: int, colour: Color) -> void:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	draw_string(font, middle + Vector2(-wide * 0.5, letters * 0.35), words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, colour)
