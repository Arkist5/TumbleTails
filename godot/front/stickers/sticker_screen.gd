class_name StickerScreen
extends Screen
## The sticker book, open on the table: twelve places on each page, and what each one is for below.

const PAGE := Vector2(850, 706)
const COLUMNS := 4
const ON_PAGE := 12
const SPREAD := ON_PAGE * 2
## Seconds for a page to go over.
const TURN := 0.42

var book: StickerBook

var _spots: Array[StickerSpot] = []
var _slap := 0
## Which pair of pages lies open, and which way the last page went over.
var _open := 0
var _turned := 1.0
var _way := 1
var _tags: Array[Chunky] = []
var _leaf: Control


func open() -> void:
	if _spots.is_empty():
		for entry in StickerBook.in_book():
			var spot := StickerSpot.new(entry, _spots.size())
			spot.pressed.connect(func() -> void: sound.ui("ok" if spot.got else "move", 0.5))
			_spots.append(spot)
			add_stop(spot)
		for side: int in [-1, 1]:
			# For the mouse. Everybody else walks over the edge of the page.
			var tag := Chunky.new("", Chunky.Style.GOLD, Vector2(92, 92), "left" if side < 0 else "right", 40)
			tag.pressed.connect(func() -> void: _turn(side, _open * SPREAD + (0 if side < 0 else SPREAD)))
			add_child(tag)
			_tags.append(tag)
		_leaf = Control.new()
		_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_leaf.z_index = 2
		_leaf.draw.connect(func() -> void: _draw_turning(_corner()))
		add_child(_leaf)
	_slap = 0
	var first := -1
	for index in _spots.size():
		var spot := _spots[index]
		spot.got = book.earned.has(spot.entry.id)
		spot.landing = 99.0
		if book.fresh.has(spot.entry.id):
			spot.landing = -0.55 - 0.3 * _slap
			_slap += 1
			first = index if first < 0 else first
	at = first if first >= 0 else clampi(at, 0, _spots.size() - 1)
	_open = at / SPREAD
	_turned = 1.0
	_show_spread()
	super()
	book.seen()


func back(_device: Device) -> void:
	sound.ui("back", 0.6)
	leave.emit(&"home")


func _spreads() -> int:
	return ceili(_spots.size() / float(SPREAD))


func _show_spread() -> void:
	for index in _spots.size():
		_spots[index].visible = index / SPREAD == _open


func press(action: StringName, device: Device) -> void:
	var column := at % ON_PAGE % COLUMNS
	var row := at % ON_PAGE / COLUMNS
	var right := at % SPREAD >= ON_PAGE
	if action == &"right" and right and column == COLUMNS - 1 and _open < _spreads() - 1:
		_turn(1, (_open + 1) * SPREAD + row * COLUMNS)
	elif action == &"left" and not right and column == 0 and _open > 0:
		_turn(-1, (_open - 1) * SPREAD + ON_PAGE + row * COLUMNS + COLUMNS - 1)
	else:
		super(action, device)


func _turn(way: int, to: int) -> void:
	if _open + way < 0 or _open + way >= _spreads():
		return
	_open += way
	_way = way
	_turned = 0.0
	_show_spread()
	focus(mini(to, _spots.size() - 1), false)
	sound.ui("sticker_slap", 0.4, 0.8 if way > 0 else 0.7)


func _corner() -> Vector2:
	var t := Look.ease_back(clampf(clock / 0.34, 0.0, 1.0))
	return Vector2(size.x * 0.5 - PAGE.x, 116.0 + (1.0 - t) * 700.0)


func _process(delta: float) -> void:
	super(delta)
	if _spots.is_empty():
		return
	var step := Tempo.real(delta)
	var corner := _corner()
	_turned = minf(1.0, _turned + step / TURN)
	for side in 2:
		var tag := _tags[side]
		tag.visible = _open > 0 if side == 0 else _open < _spreads() - 1
		tag.position = Vector2(corner.x - 104 if side == 0 else corner.x + PAGE.x * 2 + 12, corner.y + PAGE.y * 0.5 - 46)
	for index in _spots.size():
		var side := index % SPREAD / ON_PAGE
		var place := index % ON_PAGE
		var gap := (PAGE - Vector2(StickerSpot.SIZE.x * COLUMNS, StickerSpot.SIZE.y * 3)) / Vector2(COLUMNS + 1, 4)
		var spot := _spots[index]
		spot.position = corner + Vector2(side * PAGE.x, 0) + gap + Vector2(place % COLUMNS, place / COLUMNS) * (StickerSpot.SIZE + gap)
		# While the page goes over, what is on it goes with it.
		var over := _turned * 2.0 - 1.0
		var shown := side == (0 if _way < 0 else 1) or over > 0.0
		spot.modulate.a = 1.0 if shown else 0.0
		if spot.visible and spot.landing < 0.28 and spot.landing + step >= 0.28:
			sound.ui("sticker_slap", 0.8, Mixer.vary(40.0))
	queue_redraw()
	_leaf.queue_redraw()


func _draw() -> void:
	var corner := _corner()
	var whole := Rect2(corner, Vector2(PAGE.x * 2, PAGE.y))
	draw_centred(Look.title, Vector2(size.x * 0.5, 62), "Sticker book", 66, Color.WHITE, 20)
	# The cover shows all round, then two pages that dip into the fold.
	draw_style_box(Look.box(Color(Look.DEEP, 0.2), 40, 0), Rect2(whole.position + Vector2(0, 26), whole.size).grow(22))
	draw_style_box(Look.box(Look.TEAL_LIP, 40, 6), whole.grow(20))
	for edge in 3:
		draw_style_box(Look.box(Color("e9dfc6").lerp(Look.CREAM, edge / 3.0), 22, 2, Color("cdbf9f")), whole.grow(8.0 - edge * 4.0))
	draw_style_box(Look.box(Look.CREAM, 20, 0), whole)
	var fold := corner.x + PAGE.x
	for band in 14:
		var dark := 0.16 * pow(1.0 - band / 14.0, 2.0)
		draw_rect(Rect2(fold - (band + 1) * 5.0, corner.y, 5.0, PAGE.y), Color(0.35, 0.25, 0.1, dark))
		draw_rect(Rect2(fold + band * 5.0, corner.y, 5.0, PAGE.y), Color(0.35, 0.25, 0.1, dark * 0.7))
	draw_line(Vector2(fold, corner.y), Vector2(fold, corner.y + PAGE.y), Color(0.35, 0.25, 0.1, 0.35), 2.0)
	draw_centred(Look.strong, Vector2(corner.x + PAGE.x * 0.5, corner.y + PAGE.y - 12), str(_open * 2 + 1), 22, Color(Look.MUTED, 0.8))
	draw_centred(Look.strong, Vector2(corner.x + PAGE.x * 1.5, corner.y + PAGE.y - 12), str(_open * 2 + 2), 22, Color(Look.MUTED, 0.8))
	var tag := Rect2(size.x - 330, 32, 200, 62)
	draw_style_box(Look.box(Look.SUN, 30, 5), tag)
	draw_texture_rect(Icons.get_icon("star", Look.INK), Rect2(tag.position + Vector2(20, 12), Vector2(36, 36)), false)
	draw_centred(Look.title, tag.get_center() + Vector2(20, -2), "%d/%d" % [_spots.filter(func(spot: StickerSpot) -> bool: return spot.got).size(), _spots.size()], 36)
	_label(corner.y + PAGE.y + 38.0)
	hint_bar([[&"back", "Back"]])


## The leaf going over: it folds up to the spine on one side and comes down on the other.
func _draw_turning(corner: Vector2) -> void:
	if _turned >= 1.0:
		return
	var angle := smoothstep(0.0, 1.0, _turned) * PI
	var reach := cos(angle) * PAGE.x * _way
	var lift := sin(angle) * 46.0
	var fold := Vector2(corner.x + PAGE.x, corner.y)
	var leaf := PackedVector2Array([fold, fold + Vector2(reach, -lift), fold + Vector2(reach, PAGE.y + lift), fold + Vector2(0, PAGE.y)])
	if absf(reach) > 2.0:
		_leaf.draw_colored_polygon(leaf, Look.CREAM.darkened(0.04 + 0.12 * sin(angle)))
		_leaf.draw_polyline(leaf, Color(0.35, 0.25, 0.1, 0.35), 2.5, true)


## What the one under the cursor is for.
func _label(top: float) -> void:
	var spot := current() as StickerSpot
	if spot == null:
		return
	var card := Rect2(size.x * 0.5 - 560, top, 1120, 122)
	draw_card(card, Look.FOAM)
	var ink := Look.INK if spot.got else Look.MUTED
	draw_centred(Look.title, card.position + Vector2(card.size.x * 0.5, 40), spot.entry.title, 46, ink)
	draw_centred(Look.strong, card.position + Vector2(card.size.x * 0.5, 87), _how(spot), 30, Look.MUTED)
	if spot.got:
		for side: float in [-1.0, 1.0]:
			var wide := Look.title.get_string_size(spot.entry.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
			draw_texture_rect(Icons.get_icon("star", Look.SUN_LIP), Rect2(card.get_center().x + side * (wide * 0.5 + 38) - 19, card.position.y + 21, 38, 38), false)


func _how(spot: StickerSpot) -> String:
	var far := book.progress(spot.entry.id)
	return spot.entry.how if far.is_empty() or spot.got else "%s   (%d of %d)" % [spot.entry.how, mini(far[0], far[1]), far[1]]
