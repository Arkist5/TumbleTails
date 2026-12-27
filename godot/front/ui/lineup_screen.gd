class_name LineupScreen
extends Screen
## Pick animals on one shared grid, each person with their own cursor, and dress them up in the
## closet. What to play and where comes next, on PlaceScreen.

signal chosen(animals: Array[int])
## Tells the 3D stage which animals to show: [animal, ready, outfit, slot being chosen] per seat.
signal shown(picks: Array)

const COLUMNS := 6
const CELL := Vector2(150, 132)
const GAP := 14.0
const PANEL := Vector2(1130, 366)
## Beside player 1's animal; player 2's is the mirror of it.
const CLOSET := Vector2(446, 158)

enum Step { EMPTY, PICKING, READY }

class Pick:
	var step := Step.EMPTY
	var cell := 0
	var bump := 0.0
	var shake := 0.0
	var closet: ClosetCard

var picks: Array[Pick] = [Pick.new(), Pick.new()]
var adventure := false
var _go: Chunky
var _panel := Vector2.ZERO


func _ready() -> void:
	_go = Chunky.new("Next", Chunky.Style.GOLD, Vector2(360, 112), "play", 56)
	_go.pressed.connect(_next)
	add_child(_go)
	for seat in 2:
		var card := ClosetCard.new(seat, sound)
		card.changed.connect(_tell)
		picks[seat].closet = card
		add_child(card)
	players.lost.connect(_on_lost)


func close() -> void:
	for pick in picks:
		pick.closet.shut()
	super()


func open() -> void:
	super()
	_go.text = "Map" if adventure else "Next"
	_go.icon = "compass" if adventure else "play"
	for seat in 2:
		if players.seats[seat] and not players.seats[seat].connected:
			players.sit(seat, null)
	# Only player 2 is left after a fight: they go on as player 1.
	if players.seats[0] == null and players.seats[1]:
		players.sit(0, players.seats[1])
		players.sit(1, null)
	for seat in 2:
		var here := players.seats[seat] != null
		picks[seat].step = Step.PICKING if here else Step.EMPTY
		picks[seat].cell = clampi(Settings.lineup.animals[seat], 0, Roster.ANIMALS.size() - 1)
	if picks[0].cell == picks[1].cell:
		picks[1].cell = (picks[0].cell + 1) % Roster.ANIMALS.size()
	_tell()


## Their place is free again, for them or for another controller.
func _on_lost(seat: int) -> void:
	if not visible:
		return
	picks[seat].closet.shut()
	picks[seat].step = Step.EMPTY
	players.sit(seat, null)
	sound.ui("back", 0.6)
	_tell()


func press(action: StringName, device: Device) -> void:
	var seat := players.seat_of(device)
	if seat < 0:
		if action == &"ok":
			_join(device)
		elif action in [&"back", &"pause"] and players.count() == 0:
			back(device)
		return
	var pick := picks[seat]
	if pick.closet.is_open():
		pick.closet.press(action)
		return
	match action:
		&"up", &"down", &"left", &"right":
			if pick.step == Step.PICKING:
				_move_cursor(seat, action)
		&"ok":
			if pick.step == Step.PICKING:
				_lock(seat)
			else:
				_try_next()
		&"alt":
			if pick.step == Step.PICKING:
				_surprise(seat)
		&"more":
			pick.closet.open(device)
		&"pause":
			if pick.step == Step.READY:
				_try_next()
			else:
				back(device)
		&"back":
			back(device)


func back(device: Device) -> void:
	var seat := players.seat_of(device)
	sound.ui("back", 0.6)
	if seat >= 0 and picks[seat].step == Step.READY:
		picks[seat].step = Step.PICKING
		_tell()
	elif seat == 1:
		picks[1].step = Step.EMPTY
		players.sit(1, null)
		_tell()
	else:
		leave.emit(&"home")


func everyone_ready() -> bool:
	return picks[0].step == Step.READY and picks[1].step != Step.PICKING and not picks[0].closet.is_open() and not picks[1].closet.is_open()


func _join(device: Device) -> void:
	var seat := 0 if players.seats[0] == null else 1
	if players.seats[seat] != null:
		return
	players.sit(seat, device)
	picks[seat].step = Step.PICKING
	picks[seat].bump = 1.0
	if picks[seat].cell == picks[1 - seat].cell:
		picks[seat].cell = (picks[seat].cell + 1) % Roster.ANIMALS.size()
	sound.ui("ok", 0.7, 1.12)
	_tell()


func _move_cursor(seat: int, action: StringName) -> void:
	var pick := picks[seat]
	var count := Roster.ANIMALS.size()
	var rows := ceili(float(count) / COLUMNS)
	var column := pick.cell % COLUMNS
	var row := pick.cell / COLUMNS
	var moved := 0
	# Step over the animal the other person is holding.
	while moved < COLUMNS and (moved == 0 or _taken(seat, row * COLUMNS + column)):
		match action:
			&"left":
				column = posmod(column - 1, COLUMNS)
			&"right":
				column = posmod(column + 1, COLUMNS)
			&"up":
				row = posmod(row - 1, rows)
			&"down":
				row = posmod(row + 1, rows)
		moved += 1
		if moved > 1 and action in [&"up", &"down"]:
			column = posmod(column + 1, COLUMNS)
	pick.cell = row * COLUMNS + column
	pick.bump = 1.0
	sound.ui("move", 0.45, 1.0 if seat == 0 else 1.2)
	_tell()


func _taken(seat: int, cell: int) -> bool:
	var other := picks[1 - seat]
	return other.step != Step.EMPTY and other.cell == cell


func _surprise(seat: int) -> void:
	var cell := randi() % Roster.ANIMALS.size()
	while _taken(seat, cell) or cell == picks[seat].cell:
		cell = randi() % Roster.ANIMALS.size()
	picks[seat].cell = cell
	picks[seat].bump = 1.0
	sound.ui("toggle", 0.6)
	_tell()


func _lock(seat: int) -> void:
	if _taken(seat, picks[seat].cell):
		picks[seat].shake = 1.0
		sound.ui("back", 0.5)
		return
	picks[seat].step = Step.READY
	picks[seat].bump = 1.0
	sound.ui("ok", 0.6)
	sound.hello(picks[seat].cell)
	Settings.lineup.animals[seat] = picks[seat].cell
	Settings.write()
	_tell()


func _try_next() -> void:
	if everyone_ready():
		_go.click()
	else:
		sound.ui("back", 0.4)
		for pick in picks:
			if pick.closet.is_open():
				pick.closet.nudge()
			elif pick.step == Step.PICKING:
				pick.shake = 1.0


func _next() -> void:
	if not everyone_ready():
		return
	sound.ui("ok", 0.7, 1.1)
	var animals: Array[int] = []
	for seat in 2:
		if picks[seat].step == Step.READY:
			animals.append(picks[seat].cell)
	chosen.emit(animals)


func _tell() -> void:
	var both := []
	for seat in 2:
		var pick := picks[seat]
		both.append([pick.cell if pick.step != Step.EMPTY else -1, pick.step == Step.READY, Closet.outfit(seat), pick.closet.slot()])
	shown.emit(both)


func _process(delta: float) -> void:
	super(delta)
	var step := Tempo.real(delta)
	for pick in picks:
		pick.bump = move_toward(pick.bump, 0.0, step * 5.0)
		pick.shake = move_toward(pick.shake, 0.0, step * 3.0)
	# The two stands stay the same distance apart on an ultrawide
	# display. The clothes and nameplates must follow those stands.
	var offset := (size - Vector2(1920, 1080)) * 0.5
	for seat in 2:
		picks[seat].closet.position = offset + Vector2(CLOSET.x if seat == 0 else 1920 - CLOSET.x - ClosetCard.SIZE.x, CLOSET.y)
	var t := Look.ease_back(clampf(clock / 0.36, 0.0, 1.0))
	_panel = Vector2((size.x - PANEL.x) * 0.5, size.y - PANEL.y - 84.0 + (1.0 - t) * 600.0)
	_go.visible = everyone_ready()
	_go.focused = _go.visible
	if _go.visible:
		_go.position = Vector2((size.x - _go.size.x) * 0.5, _panel.y - 132.0 + sin(clock * 4.0) * 3.0)
	queue_redraw()


func _draw() -> void:
	draw_centred(Look.title, Vector2(size.x * 0.5, 78), "Choose your crew" if adventure else "Choose your animals", 72, Color.WHITE, 20)
	if adventure and not picks[0].closet.is_open() and not picks[1].closet.is_open():
		var badge := Vector2(size.x * 0.5, 155)
		draw_style_box(Look.box(Look.SUN, 25, 5), Rect2(badge - Vector2(201, 27), Vector2(402, 54)))
		draw_centred(Look.title, badge, "Adventure   •   Solo or co-op", 30)
	draw_card(Rect2(_panel, PANEL))
	var origin := _panel + Vector2((PANEL.x - COLUMNS * CELL.x - (COLUMNS - 1) * GAP) * 0.5, 34)
	for animal in Roster.ANIMALS.size():
		_draw_cell(animal, origin + Vector2(animal % COLUMNS, animal / COLUMNS) * (CELL + Vector2(GAP, GAP)))
	for seat in 2:
		_draw_seat(seat)
	var hints := [[&"ok", "Pick"], [&"punch", "Surprise me"], [&"more", "Closet"], [&"back", "Back"]]
	if picks[0].step == Step.READY:
		hints = [[&"ok", _go.text if everyone_ready() else "Waiting"], [&"more", "Closet"], [&"back", "Change"]]
	var seat := players.seat_of(players.latest)
	if seat >= 0 and picks[seat].closet.is_open():
		hints = [[&"ok", "Done"], [&"punch", "Surprise me"]]
	hint_bar(hints)


func _draw_cell(animal: int, where: Vector2) -> void:
	var rect := Rect2(where, CELL)
	var held := -1
	for seat in 2:
		if picks[seat].step != Step.EMPTY and picks[seat].cell == animal:
			held = seat
	var fill := Color(Roster.ANIMALS[animal].coat).lerp(Color.WHITE, 0.62)
	if held >= 0:
		var pick := picks[held]
		var colour := Look.PEOPLE[held]
		rect.position.x += sin(pick.shake * 26.0) * 9.0 * pick.shake
		rect = rect.grow(1.0 + 5.0 * pick.bump + (1.5 * sin(clock * 5.0) if pick.step == Step.PICKING else 0.0))
		draw_style_box(Look.box(Look.INK, 40, 0), Rect2(rect.position + Vector2(0, 6), rect.size).grow(13))
		draw_style_box(Look.box(colour, 38, 4), rect.grow(12))
		fill = Color(Roster.ANIMALS[animal].coat).lerp(Color.WHITE, 0.4)
	draw_style_box(Look.box(fill, 26, 4), rect)
	var face := Vector2(118, 99)
	draw_texture_rect(Portraits.of(animal), Rect2(rect.get_center() - face * 0.5 - Vector2(0, 7), face), false)
	draw_centred(Look.title, Vector2(rect.get_center().x, rect.end.y - 17), Roster.ANIMALS[animal].name, 24)
	if held >= 0:
		var tag := Rect2(rect.position + Vector2(-14, -20), Vector2(62, 42))
		draw_style_box(Look.box(Look.PEOPLE[held], 16, 4), tag)
		draw_centred(Look.title, tag.get_center(), "P%d" % (held + 1), 27, Color.WHITE)
		if picks[held].step == Step.READY:
			var badge := rect.position + Vector2(rect.size.x - 12, 6)
			draw_circle(badge, 25, Look.INK, true, -1, true)
			draw_circle(badge, 21, Color("43c463"), true, -1, true)
			draw_texture_rect(Icons.get_icon("check", Color.WHITE), Rect2(badge - Vector2(15, 15), Vector2(30, 30)), false)


## The name plate under each person's animal on the stage.
func _draw_seat(seat: int) -> void:
	var pick := picks[seat]
	var middle := Vector2(size.x * .5 + (-745 if seat == 0 else 745), size.y - 236.0)
	if pick.step == Step.EMPTY:
		var plate := Rect2(middle - Vector2(168, 62), Vector2(336, 124))
		draw_style_box(Look.box(Color(Look.DEEP, 0.62), 34, 5, Color(1, 1, 1, 0.75)), plate)
		var pulse := 1.0 + 0.05 * sin(clock * 4.0)
		draw_centred(Look.title, middle + Vector2(0, -26), "Player %d" % (seat + 1), 36, Color.WHITE)
		var free := _free_device()
		var cap := free.cap(&"ok") if free else "A"
		var wide := Glyphs.width(cap, 42.0 * pulse)
		var words := Look.strong.get_string_size("to join", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		var x := middle.x - (wide + words + 12.0) * 0.5
		Glyphs.draw_for(self, Vector2(x + wide * 0.5, middle.y + 26), free, &"ok", 42.0 * pulse)
		draw_string(Look.strong, Vector2(x + wide + 12, middle.y + 36), "to join", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
		return
	var plate := Rect2(middle - Vector2(168, 62), Vector2(336, 124)).grow(6.0 * pick.bump)
	draw_card(plate)
	draw_style_box(Look.box(Look.PEOPLE[seat], 18, 5), Rect2(middle.x - 78, plate.position.y - 26, 156, 50))
	draw_centred(Look.title, Vector2(middle.x, plate.position.y - 2), "Player %d" % (seat + 1), 29, Color.WHITE)
	draw_centred(Look.title, middle + Vector2(0, 4), Roster.ANIMALS[pick.cell].name, 46)
	draw_centred(Look.strong, middle + Vector2(0, 40), "Dressing up" if pick.closet.is_open() else "Ready!" if pick.step == Step.READY else "Choosing", 25, Color("1d9b48") if pick.step == Step.READY else Look.MUTED)
	if not pick.closet.is_open():
		_draw_closet_button(players.seats[seat], Vector2(middle.x, plate.end.y + 24.0))


## Which button opens the closet, on this person's own controller, and whether something new is in it.
func _draw_closet_button(device: Device, middle: Vector2) -> void:
	var cap := Glyphs.width(device.cap(&"more"), 38.0)
	var words := Look.strong.get_string_size("Closet", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var wide := cap + words + 40.0
	var pill := Rect2(middle - Vector2(wide * 0.5, 25), Vector2(wide, 50))
	draw_style_box(Look.box(Look.DEEP, 25, 0), pill)
	Glyphs.draw_for(self, Vector2(pill.position.x + 12 + cap * 0.5, middle.y - 1), device, &"more", 38.0)
	draw_string(Look.strong, Vector2(pill.position.x + 22 + cap, middle.y + 9), "Closet", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
	if Closet.anything_fresh():
		draw_set_transform(Vector2(pill.end.x + 14, pill.position.y + 6), 0.12, Vector2.ONE * (1.0 + 0.06 * sin(clock * 5.0)))
		draw_style_box(Look.box(Look.SUN, 14, 4), Rect2(-38, -20, 76, 40))
		draw_centred(Look.title, Vector2.ZERO, "New!", 25)
		draw_set_transform(Vector2.ZERO)


## The device that would join next, for the right picture in "press to join".
func _free_device() -> Device:
	for pad: Device in players.pads.values():
		if pad.connected and players.seat_of(pad) < 0:
			return pad
	return players.halves[1] if players.seat_of(players.halves[0]) >= 0 else players.halves[0]
