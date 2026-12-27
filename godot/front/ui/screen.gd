class_name Screen
extends Control
## A menu page. It knows its focusable parts and moves the highlight between them by looking at
## where they are, so any layout works with a stick, keys or the mouse.

signal leave(to: StringName)

## How much being off to the side counts, and how close two are to be a tie that the first one wins.
const SIDEWAYS := 0.25
const NEARLY := 12.0

var stops: Array[Control] = []
var at := 0
var sound: Sound
var players: Players
var clock := 0.0

var _in := 0.0
var _homes: Dictionary[Control, Vector2] = {}
## Where the mouse was when it last chose something, or when this page opened.
var _pointer := Vector2.INF


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_update_activity)


## Layout, animation and all the buttons on an unopened page can rest.
## Active menus still run over a paused game.
func _enter_tree() -> void:
	_update_activity()


func _update_activity() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS if visible or _pending_work() else Node.PROCESS_MODE_DISABLED


## Two pages sometimes need to collect a picture after we leave.
func _pending_work() -> bool:
	return false


## Called every time the page is shown.
func open() -> void:
	show()
	_in = 0.0
	clock = 0.0
	_pointer = get_viewport().get_mouse_position()
	focus(at, false)


func close() -> void:
	hide()


func press(action: StringName, device: Device) -> void:
	match action:
		&"up", &"down", &"left", &"right":
			var here := current()
			if here is Stepper and action in [&"left", &"right"]:
				(here as Stepper).step(-1 if action == &"left" else 1)
				sound.ui("move", 0.5, 0.95 if action == &"left" else 1.08)
			else:
				_move(action)
		&"ok":
			if current():
				current().call(&"click")
		&"back", &"pause":
			back(device)


func back(_device: Device) -> void:
	pass


func current() -> Control:
	return stops[at] if at < stops.size() else null


func add_stop(stop: Control, parent: Node = self) -> Control:
	parent.add_child(stop)
	stops.append(stop)
	stop.mouse_entered.connect(point.bind(stop))
	return stop


## The pointer is over this one. Pages slide in under a mouse that lies still, and that must not
## take the choice away from somebody with a controller.
func point(stop: Control) -> void:
	var now := get_viewport().get_mouse_position()
	if now.distance_to(_pointer) < 3.0:
		return
	_pointer = now
	if stops.has(stop) and stops.find(stop) != at:
		focus(stops.find(stop))


func focus(index: int, heard := true) -> void:
	at = clampi(index, 0, maxi(0, stops.size() - 1))
	for number in stops.size():
		stops[number].set(&"focused", number == at)
	if heard and current():
		current().call(&"nudge")
		sound.ui("move", 0.42, Mixer.vary(25.0))


func _move(way: StringName) -> void:
	var here := current()
	if here == null:
		return
	var aim: Vector2 = {&"up": Vector2.UP, &"down": Vector2.DOWN, &"left": Vector2.LEFT, &"right": Vector2.RIGHT}[way]
	var from := _place_of(here)
	var best := -1
	var least := INF
	for index in stops.size():
		var stop := stops[index]
		if index == at or not stop.is_visible_in_tree() or stop.get(&"disabled") == true:
			continue
		var to := _place_of(stop)
		var step := to.get_center() - from.get_center()
		var along := step.dot(aim)
		if along < 8.0:
			continue
		# Two small buttons under a wide one are both straight below it, and beat anything off to a side.
		var side := absf(step.dot(aim.orthogonal()))
		var reach := (from.size + to.size).dot(aim.orthogonal().abs()) * 0.5
		var cost := along + side * SIDEWAYS + (0.0 if side < reach else 600.0 + (side - reach) * 2.0)
		if cost < least - NEARLY:
			least = cost
			best = index
	if best >= 0:
		focus(best)
	else:
		here.call(&"nudge")


## Where a stop is, or will be once it has slid in: a quick thumb is faster than the page.
func _place_of(stop: Control) -> Rect2:
	var rect := stop.get_global_rect()
	if _homes.has(stop):
		rect.position += _homes[stop] - stop.position
	return rect


func _process(delta: float) -> void:
	var step := Tempo.real(delta)
	clock += step
	_in = minf(1.0, _in + step * 4.5)


## Slides a part in from a side as the page opens, each a little after the last.
func enter(part: Control, home: Vector2, from: Vector2, order := 0) -> void:
	var t := clampf((clock - order * 0.045) / 0.34, 0.0, 1.0)
	_homes[part] = home
	part.position = home + from * (1.0 - Look.ease_back(t))
	part.modulate.a = clampf(t * 3.0, 0.0, 1.0)


func hint_bar(entries: Array) -> void:
	# [[button, words], ...] along the bottom, for the device used last.
	var device := players.latest
	var x := 70.0
	var y := size.y - 56.0
	for entry: Array in entries:
		var buttons: Array = entry[0] if entry[0] is Array else [entry[0]]
		for button: StringName in buttons:
			var wide := Glyphs.width(device.cap(button), 44.0)
			Glyphs.draw_for(self, Vector2(x + wide * 0.5, y), device, button, 44.0)
			x += wide + 8.0
		x += 4.0
		_shadowed(Look.strong, Vector2(x, y + 10), entry[1], 28)
		x += Look.strong.get_string_size(entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 40.0


func _shadowed(font: Font, where: Vector2, words: String, letters: int, colour := Color.WHITE) -> void:
	draw_string_outline(font, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 9, Color(Look.DEEP, 0.85))
	draw_string(font, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, colour)


func draw_card(rect: Rect2, fill := Look.CREAM) -> void:
	draw_style_box(Look.box(Color(Look.DEEP, 0.18), 40, 0), Rect2(rect.position + Vector2(0, 20), rect.size).grow(6))
	draw_style_box(Look.box(Look.INK, 36, 0), Rect2(rect.position + Vector2(0, 9), rect.size))
	draw_style_box(Look.box(fill, 36, 6), rect)


func draw_centred(font: Font, middle: Vector2, words: String, letters: int, colour := Look.INK, outline := 0, edge := Look.INK) -> void:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var where := middle + Vector2(-wide * 0.5, letters * 0.35)
	if outline:
		draw_string_outline(font, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, outline, edge)
	draw_string(font, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, colour)
