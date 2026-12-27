class_name ModeStrip
extends Stepper
## The row of ways to play: a colour, a picture and a name each.

const CARD := Vector2(318, 104)
const GAP := 18.0

## As wide as the row may get.
const ROOM := 1740.0

var modes: Array[Dictionary] = []
var _scale := 1.0


func _init() -> void:
	super("Game")
	pips = false
	wrap = true
	modes = Modes.ready_modes()
	modes.push_front(Modes.PARTY)
	for mode in modes:
		names.append(mode.title)
	_scale = minf(1.0, ROOM / (modes.size() * (CARD.x + GAP) - GAP))
	custom_minimum_size = Vector2(modes.size() * (CARD.x + GAP) - GAP, CARD.y + 32) * Vector2(_scale, 1.0)
	size = custom_minimum_size


func choice() -> StringName:
	return modes[value].id


func show_choice(id: String) -> void:
	value = 1
	for place in modes.size():
		if String(modes[place].id) == id:
			value = place


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var origin := Vector2(0, (1.0 - _scale) * size.y * 0.5)
		for place in modes.size():
			if _card(place).has_point((event.position - origin) / _scale) and place != value:
				value = place
				_bump = 1.0
				changed.emit(value)


func _card(place: int) -> Rect2:
	return Rect2(Vector2(place * (CARD.x + GAP), 14), CARD)


func _draw() -> void:
	draw_set_transform(Vector2(0, (1.0 - _scale) * size.y * 0.5), 0.0, Vector2.ONE * _scale)
	for place in modes.size():
		_draw_card(place)
	if focused:
		pointer(_card(value).grow(12. + 5. * _bump), 1. / _scale)


func _draw_card(place: int) -> void:
	var mode := modes[place]
	var chosen := place == value
	var card := _card(place).grow(5.0 + 5.0 * _bump if chosen else 0.0)
	draw_style_box(Look.box(Color(Look.DEEP, 0.45), 28, 0), Rect2(card.position + Vector2(0, 8), card.size))
	if chosen:
		draw_style_box(Look.box(Look.SUN if focused else Color.WHITE, 34, 4), card.grow(8))
	var hue := Color(mode.hue as String)
	draw_style_box(Look.box(hue if chosen else hue.lerp(Look.DEEP, 0.42), 28, 5), card)
	var disc := Vector2(card.position.x + 56, card.get_center().y)
	draw_circle(disc, 36, Look.INK, true, -1, true)
	draw_circle(disc, 31, Look.CREAM if chosen else Color("b8c3d4"), true, -1, true)
	draw_texture_rect(Icons.get_icon(mode.icon), Rect2(disc - Vector2(22, 22), Vector2(44, 44)), false)
	# Two short lines read faster than one small one.
	var words: PackedStringArray = (mode.title as String).split(" ")
	var lines: PackedStringArray = [mode.title] if words.size() == 1 else ([words[0], " ".join(words.slice(1))] as PackedStringArray)
	if mode.id == &"stand":
		lines = PackedStringArray(["Last One", "Standing"])
	var ink := Color.WHITE if chosen else Color(1, 1, 1, 0.8)
	for line in lines.size():
		var at := Vector2(card.position.x + 105, card.get_center().y + 13 + (line - (lines.size() - 1) * 0.5) * 39.0)
		draw_string_outline(Look.title, at, lines[line], HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 10, Look.INK)
		draw_string(Look.title, at, lines[line], HORIZONTAL_ALIGNMENT_LEFT, -1, 38, ink)
