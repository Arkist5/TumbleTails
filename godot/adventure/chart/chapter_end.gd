class_name ChapterEnd
extends Screen
## Win and lose with your crew. A co-op clear has a single first-place
## platform. Both controllers can try the earned clothes independently.

const WIDE := 706.0
const TALL := 824.0

var trip: Expedition
var stage: Stage
var passport: Passport
var next := 0

var _map := Chunky.new("Chapter map", Chunky.Style.GOLD, Vector2(WIDE - 100, 111), "compass", 47)
var _again := Chunky.new("Retry", Chunky.Style.TEAL, Vector2(333, 80), "again", 33)
var _home := Chunky.new("Home", Chunky.Style.CREAM, Vector2(243, 80), "home", 33)
var _last := -1
var _wearing: Array[bool] = []
var _preview: Array[bool] = []
var _before: Array[Dictionary] = []
var _gift := false
var _owned := false
var _box := Rect2()


func _ready() -> void:
	add_stop(_map)
	add_stop(_again)
	add_stop(_home)
	_map.pressed.connect(_choose.bind(&"chart"))
	_again.pressed.connect(_choose.bind(&"rematch"))
	_home.pressed.connect(_choose.bind(&"home"))


func fill(finished: Expedition) -> void:
	trip = finished
	next = trip.chapter
	if trip.report.get("first", false):
		next = passport.next_stop()
	_map.text = "Next chapter" if next != trip.chapter else "Chapter map"
	_again.text = "Play again" if trip.success else "Retry"
	_map.style = Chunky.Style.GOLD if trip.success else Chunky.Style.TEAL
	_again.style = Chunky.Style.TEAL if trip.success else Chunky.Style.GOLD
	_owned = passport.cleared(trip.chapter) and (trip.stop.pieces as Array).all(Closet.is_open)
	_gift = trip.report.get("gift", false)
	var order: Array[int] = []
	var outfits: Array[Dictionary] = []
	_wearing.clear()
	_preview.clear()
	_before.clear()
	for member in trip.team:
		var outfit := Closet.outfit(member.seat).duplicate()
		_before.append(outfit.duplicate())
		_wearing.append(_owned and outfit == costume(outfit))
		_preview.append(_gift and not _wearing.back())
		order.append(member.animal)
		outfits.append(costume(outfit) if _gift else outfit)
	if trip.success and trip.chapter == Trail.PARTY and not trip.report.is_empty():
		stage.show_birthday(order, outfits, passport.perfect(), sound)
	else:
		stage.show_podium(order, outfits, not trip.success, true, order.size() == 2)
		if trip.success and trip.stop.id == &"globe":
			stage.welcome(SnowDay.new())


func costume(before: Dictionary) -> Dictionary:
	var outfit := before.duplicate()
	for piece: StringName in trip.stop.pieces:
		if Wardrobe.has(piece):
			outfit[Wardrobe.PIECES[piece].slot] = piece
	return outfit


func _choose(to: StringName) -> void:
	if clock < 0.44:
		return
	sound.ui("ok", 0.68)
	leave.emit(to)


func open() -> void:
	at = 0 if trip.success else 1
	_last = -1
	super()


func close() -> void:
	super()
	stage.clear_birthday()
	trip = null
	_before.clear()


func back(_device: Device) -> void:
	_choose(&"chart")


func press(action: StringName, device: Device) -> void:
	if action in [&"next", &"guard"] and stage.feast:
		_wish(players.seat_of(device))
	elif action == &"alt" and _owned and trip.success:
		_change(players.seat_of(device))
	else:
		super(action, device)


func _wish(seat: int) -> void:
	if clock >= 0.78 and stage.feast:
		stage.feast.wish(seat)


func _change(seat: int) -> void:
	if seat < 0 or seat >= _wearing.size() or clock < 0.44:
		return
	var before := _before[seat]
	var full_set := before == costume(before)
	_preview[seat] = false
	_wearing[seat] = not _wearing[seat]
	for piece: StringName in trip.stop.pieces:
		var slot: StringName = Wardrobe.PIECES[piece].slot
		var was: StringName = before.get(slot, &"")
		# Undo a try-on back to the exact mix of clothes from the fight.
		# Only a player who arrived in the full set wants it taken off.
		Closet.put(seat, slot, piece if _wearing[seat] else (&"" if full_set else was))
	Settings.write()
	stage.change_on_step(seat, Closet.outfit(seat))
	sound.ui("toggle", 0.64, 1.2 if _wearing[seat] else 0.92)


func _input(event: InputEvent) -> void:
	if not visible or not trip or not _owned or not trip.success or not event is InputEventMouseButton:
		return
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Use the position at the press, even if the pointer moves
		# before this frame gets a chance to draw.
		var here: Vector2 = make_input_local(event).position
		if stage.feast and _wish_spot().has_point(here):
			get_viewport().set_input_as_handled()
			_wish(0)
			return
		var p := here - _box.position
		for n in trip.team.size():
			if _wear_spot(n).has_point(p):
				get_viewport().set_input_as_handled()
				_change(n)
				return


func _process(delta: float) -> void:
	if not visible or not trip:
		return
	super(delta)
	var t := Look.ease_back(clampf((clock - 0.14) / 0.34, 0.0, 1.0))
	_box = Rect2(size.x - WIDE - 86 + (1.0 - t) * 880, (size.y - TALL) * 0.5, WIDE, TALL)
	_map.position = _box.position + Vector2(50, TALL - 240)
	_again.position = _box.position + Vector2(50, TALL - 113)
	_home.position = _box.position + Vector2(WIDE - 293, TALL - 113)
	if trip.success and _last < 2 and clock >= 0.65 + (_last + 1) * 0.19:
		_last += 1
		if trip.medal_bits & (1 << _last):
			sound.ui("stamp", 0.52, [1.0, 1.189, 1.498][_last])
	queue_redraw()


func _draw() -> void:
	if not trip:
		return
	_heading()
	draw_card(_box)
	draw_set_transform(_box.position)
	var banner := Rect2(24, 22, WIDE - 48, 70)
	draw_style_box(Look.box(Color(trip.stop.hue).lerp(Look.CREAM, 0.39), 25, 0), banner)
	ChapterPaper.fit(self, banner.get_center(), trip.stop.title, WIDE - 98, 44)
	var has_credit := trip.success and not trip.report.is_empty()
	var line := "Stars earned" if has_credit else ("Bot finish" if trip.success else "Clear to earn stars")
	ChapterPaper.left(self, Vector2(51, 137), line, 369, 32, Look.INK, Look.title)
	var level := "Hard" if trip.hard else "Normal"
	var place := "Chapter %d   •   %s" % [trip.chapter + 1, level]
	ChapterPaper.fit(self, Vector2(WIDE - 177, 138), place, 248, 25, ChapterPaper.PENCIL, Look.strong)
	ChapterPaper.stitch(self, Vector2(47, 171), WIDE - 94)
	var saved: int = passport.pages[trip.chapter].stars
	for n in 3:
		var flag := 1 << n
		var got := has_credit and n <= _last and (trip.medal_bits & flag) != 0
		var kept := not got and not (int(trip.report.get("new_stars", 0)) & flag) and (saved & flag) != 0
		var fresh := got and (int(trip.report.new_stars) & flag) != 0
		var detail := "New!" if fresh else ("Kept" if kept else trip.progress_words[n])
		var lift := 0.35 * sin(PI * clampf((clock - 0.65 - n * 0.19) / 0.22, 0, 1)) if got else 0.0
		ChapterPaper.task(self, Vector2(55, 215 + n * 64), 600, trip.stop.stars[n], got or kept, detail, fresh, 1.07 + lift)
	ChapterPaper.stitch(self, Vector2(47, 390), WIDE - 94)
	if trip.success and _owned:
		_costume()
	else:
		var why := trip.advice
		if trip.success:
			why = "Clear the chapter with a player on the team to save a record." if not has_credit else trip.stop.reward + " unlocked"
		ChapterPaper.wrap(self, Rect2(55, 410, WIDE - 110, 131), why, 33, ChapterPaper.PENCIL)
	draw_set_transform(Vector2.ZERO)
	hint_bar([[&"ok", "Choose"]])
	if passport.note():
		_shadowed(Look.strong, Vector2(size.x - 621, size.y - 49), passport.note(), 26, Look.SUN)


func _heading() -> void:
	var words := trip.headline()
	var scale_now := minf(1.0, 1024.0 / maxf(1.0, Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 105).x))
	var x := (size.x - WIDE - 86) * 0.5
	draw_set_transform(Vector2(x, 110), -0.035, Vector2.ONE * maxf(0.01, scale_now * Look.ease_back(clampf(clock / 0.38, 0.0, 1.0))))
	draw_centred(Look.title, Vector2(0, 10), words, 105, Look.INK, 33)
	draw_centred(Look.title, Vector2.ZERO, words, 105, Look.SUN if trip.success else Look.CREAM, 28)
	draw_set_transform(Vector2.ZERO)
	var second := "You can do it!"
	if trip.success:
		var title := "Co-op" if trip.team.size() == 2 else "Solo"
		if trip.report.get("record", false):
			title += " record!"
		elif trip.report.get("substitute", false):
			title = "With a bot"
		second = title + "   •   " + Trail.result_text(trip.chapter, trip.value)
	elif trip.falls:
		second = "%d tumble%s   •   Give it another go" % [trip.falls, "" if trip.falls == 1 else "s"]
	draw_centred(Look.title, Vector2(x, 208), second, 43, Color.WHITE, 16)
	if stage.feast:
		_invite()


func _wish_spot() -> Rect2:
	return Rect2(size.x * .5 - 336, size.y - 257, 454, 108)


func _invite() -> void:
	var box := _wish_spot()
	var center := box.get_center()
	var party := stage.feast
	var ready := party.ready_to_blow()
	var note := "We saved you a seat, Bobbin!" if not party.wishes else "The birthday party is back on!"
	if party.gold:
		note = "All 15 stars and 5 Hard clears!"
	var t := Look.ease_back(clampf((clock - .72)/.38, .0, 1.))
	if t <= .0:
		return
	draw_set_transform(center, -.025, Vector2.ONE*t)
	var rect := Rect2(-box.size*.5,box.size)
	draw_style_box(Look.box(Look.INK, 32, 0), Rect2(rect.position+Vector2(0,7),rect.size))
	draw_style_box(Look.box(Look.SUN if party.gold else Look.CREAM, 32, 6),rect)
	ChapterPaper.fit(self,Vector2(0,-26),note,425,27,Look.INK,Look.strong)
	if ready:
		Glyphs.draw_for(self,Vector2(-140,17),players.latest,&"guard",44)
		var label := "Another wish!" if party.wishes else "Make a wish!"
		draw_centred(Look.title,Vector2(36,15),label,41,ChapterPaper.TOMATO)
	else:
		var words := "Happy birthday!" if party.since < 1.17 else "Surprise!"
		draw_centred(Look.title,Vector2(0,15),words,43,ChapterPaper.TOMATO)
	draw_set_transform(Vector2.ZERO)


func _wear_spot(seat: int) -> Rect2:
	var c := WIDE * 0.5
	if trip.team.size() > 1:
		c += -151 if seat == 0 else 151
	return Rect2(c - 140, 484, 280, 60)


func _costume() -> void:
	var gift := ("New outfit   •   " if _gift else "In the closet   •   ") + String(trip.stop.reward)
	ChapterPaper.icon(self, Vector2(83, 439), "gift", ChapterPaper.MINT, 48)
	ChapterPaper.fit(self, Vector2(WIDE * 0.5 + 23, 439), gift, WIDE - 155, 35)
	for n in trip.team.size():
		var device := players.seats[n]
		if not device:
			continue
		var box := _wear_spot(n)
		var tint := Color("b1f0d5") if _wearing[n] else Color("dcebee")
		draw_style_box(Look.box(tint, 29, 3, ChapterPaper.MINT if _wearing[n] else ChapterPaper.PENCIL), box)
		Glyphs.draw_for(self, box.position + Vector2(35, 30), device, &"punch", 39)
		var action := "Keep on" if _preview[n] else ("Take off" if _wearing[n] else "Wear set")
		var label := "P%d   %s" % [n + 1, action]
		draw_centred(Look.title, box.get_center() + Vector2(19, -1), label, 29)
