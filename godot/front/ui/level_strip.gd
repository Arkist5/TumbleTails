class_name LevelStrip
extends Stepper
## The row of places to fight: a surprise, a tour with a new place every round, then every level.
## A mode with a place of its own shows just that.

const CARD := Vector2(186, 107)
const GAP := 16.0
const TALL := 142.0

## [id, title, line, colour, icon] of the cards that are not a level.
const EXTRAS := [
	["surprise", "Surprise me", "Somewhere different every match", "30dbd1", "help"],
	["tour", "Grand Tour", "A new place every round", "ff8b2f", "again"],
]

static var _pictures: Dictionary[String, Texture2D] = {}

## Each card: {id, title, line, hue, icon, picture}.
var cards: Array[Dictionary] = []


func _init() -> void:
	super("Arena")
	pips = false
	wrap = true
	show_places(&"stand")


func show_places(mode: StringName) -> void:
	cards.clear()
	var own: Array = Modes.named(mode).arenas
	var levels: Array[Dictionary] = []
	levels.assign(own if own else MatchSetup.ready_levels().map(func(index: int) -> Dictionary: return MatchSetup.LEVELS[index]))
	# One place is not much of a tour.
	if own.is_empty():
		for extra: Array in EXTRAS if levels.size() > 1 else EXTRAS.slice(0, 1):
			cards.append({id = extra[0], title = extra[1], line = extra[2], hue = extra[3], icon = extra[4], picture = null})
	for level in levels:
		cards.append({id = String(level.id), title = level.title, line = level.tip, hue = level.hue, icon = "star", picture = picture("res://front/ui/levels/%s.png" % level.id)})
	names.clear()
	for card in cards:
		names.append(card.title)
	value = clampi(value, 0, cards.size() - 1)
	custom_minimum_size = Vector2(cards.size() * (CARD.x + GAP) - GAP, TALL)
	size = custom_minimum_size


static func picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		_pictures[path] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[path]


func choice() -> String:
	return cards[value].id


func show_choice(id: String) -> void:
	value = 0
	for place in cards.size():
		if cards[place].id == id:
			value = place


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		for place in cards.size():
			if _card(place).has_point(event.position) and place != value:
				value = place
				_bump = 1.0
				changed.emit(value)


func _card(place: int) -> Rect2:
	return Rect2(Vector2(place * (CARD.x + GAP), 18), CARD)


func _draw() -> void:
	for place in cards.size():
		if place != value:
			_draw_card(place, _card(place), false)
	_draw_card(value, _card(value).grow(7.0 + 6.0 * _bump), true)
	if focused:
		pointer(_card(value).grow(14. + 6. * _bump))


func _draw_card(place: int, card: Rect2, chosen: bool) -> void:
	var entry := cards[place]
	draw_style_box(Look.box(Color(Look.DEEP, 0.45), 22, 0), Rect2(card.position + Vector2(0, 7), card.size))
	if chosen:
		draw_style_box(Look.box(Look.SUN if focused else Color.WHITE, 26, 4), card.grow(8))
	draw_style_box(Look.box(Color(entry.hue as String), 20, 0), card)
	if entry.picture:
		draw_texture_rect(entry.picture, card, false)
	else:
		var side := card.size.y * 0.6
		draw_texture_rect(Icons.get_icon(entry.icon, Color.WHITE), Rect2(card.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), false)
	var frame := Look.box(Color.TRANSPARENT, 20, 5)
	frame.draw_center = false
	draw_style_box(frame, card)
	if not chosen:
		draw_style_box(Look.box(Color(Look.DEEP, 0.28), 20, 0), card)
