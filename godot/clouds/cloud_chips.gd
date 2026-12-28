class_name CloudChips
## What a person on a cloud sees of their own: their tag, the three things to throw with the button for each
## and how long until the next, and for the first few seconds what this is all about.

const NAMES := {fish = "Fish", peel = "Peel", bomb = "Bomb"}
const COLOURS := {fish = Color("38a5ff"), peel = Color("ffc927"), bomb = Color("a04be0")}
const APART := 92.0
const ROUND := 35.0
const HINT := 4.5
const BIG := 47.0
const BIG_NAMES := {duck = "Giant duck!", storm = "Fish storm!", party = "Bomb party!"}
const BIG_ICONS := {duck = "duck", storm = "fish", party = "bomb"}
const BIG_COLOURS := {duck = Color("ff9d1f"), storm = Color("1f8fff"), party = Color("d8404f")}

const CLAW := Color("ff7ac0")

## Seconds since each became ready, for the pop. Keyed by seat and kind.
static var _ready_for := {}
static var _popped := {}


## Reserve the four throw prompts before drawing the fighters' names.
## On split screens the other rider has a different camera and dock.
static func docks(hud: Hud, club: CloudClub, seat: int) -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for rider: CloudRider in club.riders.values():
		if rider.me.is_bot or not rider.is_up() or rider.age < 0.35:
			continue
		if seat >= 0 and Pane.now.size() > 1 and rider.pane_seat() != seat:
			continue
		var under := hud.project(rider.global_position - rider.global_basis.y * 0.62)
		var spots := buttons(hud.area(), under, signf(rider.place.x))
		for index in spots.size():
			var big := index == 3
			var half := Vector2(58, 81) if big else Vector2(44, 58)
			areas.append(Rect2(spots[index] + Vector2(0, 18) - half, half * 2))
		if rider.claw:
			areas.append(Rect2(claw_spot(hud.area(), spots) + Vector2(-58, -58), Vector2(116, 150)))
	return areas


static func draw(hud: Hud, club: CloudClub, delta: float, seat := -1) -> void:
	for rider: CloudRider in club.riders.values():
		if seat >= 0 and Pane.now.size() > 1 and rider.pane_seat() != seat:
			continue
		if not rider.is_up() or hud.camera.is_position_behind(rider.global_position):
			continue
		if rider.me.is_bot:
			_name(hud, rider)
		else:
			_person(hud, rider, delta)


static func _name(hud: Hud, rider: CloudRider) -> void:
	var at := hud.project(rider.global_position - rider.global_basis.y * 0.62)
	var room := hud.area().grow(-12)
	if not room.has_point(at):
		return
	var name := hud.game.name_of(rider.me)
	var wide := Look.title.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 20.0
	at.x = clampf(at.x, room.position.x + wide * 0.5, room.end.x - wide * 0.5)
	var plate := Rect2(at - Vector2(wide * 0.5, 13), Vector2(wide, 26))
	hud.draw_style_box(Look.box(Color(Look.of(rider.me).darkened(0.25 if rider.me.team < 0 else 0.06), 0.75 if rider.me.team < 0 else 0.9), 10, 2.0, Color(Look.INK, 0.8)), plate)
	hud.words(Look.title, plate.get_center(), name, 19, Color(1, 1, 1, 0.92))


static func _person(hud: Hud, rider: CloudRider, delta: float) -> void:
	var seat := rider.me.seat
	var device := hud.players.seats[seat] if hud.players and seat < hud.players.seats.size() else null
	var colour := Look.of(rider.me)
	var under := hud.project(rider.global_position - rider.global_basis.y * 0.62)
	var over := hud.project(rider.global_position + rider.global_basis.y * 2.0)
	var come := Look.ease_back(clampf((rider.age - 0.35) / 0.3, 0.0, 1.0))
	if come <= 0.0:
		return
	var area := hud.area()
	over.x = clampf(over.x, area.position.x + 45.0, area.end.x - 45.0)
	var tag := Rect2(over + Vector2(-34, -44), Vector2(68, 42))
	hud.draw_style_box(Look.box(colour, 15, 5), tag)
	hud.words(Look.title, tag.get_center(), "P%d" % (seat + 1), 29, Color.WHITE)
	if device == null or not device.connected:
		return
	var spots := buttons(area, under, signf(rider.place.x))
	for index in CloudTuning.KINDS.size():
		var kind := CloudTuning.KINDS[index]
		_chip(hud, rider, kind, spots[index], come, device, delta)
	_big(hud, rider, spots[3], come, device)
	if rider.claw:
		_claw(hud, rider, claw_spot(area, spots), device)
	if rider.splatted > 0.0:
		_words(hud, over, "Splatted! %d" % ceili(rider.splatted), Look.CORAL, 1.0)
	elif rider.claw:
		_words(hud, over, "Steer the claw!", CLAW, Look.ease_back(clampf(rider.claw_for / 0.3, 0.0, 1.0)) * (1.0 + 0.05 * sin(rider.claw_for * 9.0)))
	elif rider.incoming():
		_words(hud, over, "Hit it back!", Color("8fe8ff"), 1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.03))
	elif rider.charge >= rider.needs():
		_words(hud, over, BIG_NAMES[rider.big], Look.SUN, Look.ease_back(clampf(rider.ready_for / 0.3, 0.0, 1.0)) * (1.0 + 0.05 * sin(rider.ready_for * 9.0)))
	elif rider.age < HINT:
		var beat := come * (1.0 - smoothstep(HINT - 0.25, HINT, rider.age))
		_words(hud, over, "Get them!" if rider.thrown > 0 else "Aim and throw!", Look.SUN, beat * (1.0 + 0.04 * sin(rider.age * 9.0)))
	# Keep the sight visible even over a button or a fighter standing right on the ring.
	if not hud.is_behind(rider.aim) and rider.splatted <= 0.0:
		var aim := hud.project(rider.aim + Vector3.UP * 0.06)
		if area.grow(-12.0).has_point(aim):
			hud.draw_circle(aim, 7.0, Look.INK, true, -1, true)
			hud.draw_circle(aim, 4.0, Color.WHITE if rider._floor_there else Look.CORAL, true, -1, true)


## A long row would hide half a player's view. On a narrow screen keep a small
## square under their cloud, leaving room down the middle to see the next throw.
static func buttons(area: Rect2, under: Vector2, side: float) -> PackedVector2Array:
	var row := under + Vector2(0, 52)
	if Pane.now.size() > 1 or area.size.x < 1320.0:
		# The big one gets up to 37% larger when it first lights up. Leave the
		# trigger above it readable, including during that bounce.
		row.x = clampf(row.x, area.position.x + 147.0, area.end.x - 147.0)
		return PackedVector2Array([
			row + Vector2(-63, 0), row + Vector2(63, 0),
			row + Vector2(-63, 152), row + Vector2(63, 152),
		])
	var edge := APART + ROUND + 24.0
	row.x = clampf(row.x, area.position.x + edge, area.end.x - edge)
	return PackedVector2Array([row + Vector2.LEFT * APART, row, row + Vector2.RIGHT * APART, row + Vector2(-side * (APART * 2.0 + 24.0), -10.0)])


## Above the row, or beside the small square: whichever way the middle of the screen is.
static func claw_spot(area: Rect2, spots: PackedVector2Array) -> Vector2:
	if Pane.now.size() < 2 and area.size.x >= 1320.0:
		return spots[1] + Vector2(0, -APART - 26.0)
	var middle := (spots[0] + spots[1]) * 0.5
	return middle + Vector2(172.0 if middle.x < area.get_center().x else -172.0, 6.0)


## Three hits fill it. Then it jumps about until it is thrown.
static func _big(hud: Hud, rider: CloudRider, at: Vector2, come: float, device: Device) -> void:
	var needs := rider.needs()
	var full := rider.charge >= needs
	var key := "%dbig" % rider.me.seat
	if _ready_for.get(key, -1) != rider.charge:
		_ready_for[key] = rider.charge
		_popped[key] = Time.get_ticks_msec()
	var since := (Time.get_ticks_msec() - int(_popped.get(key, 0))) * 0.001
	var pop := 1.0 + 0.3 * maxf(0.0, sin(clampf(since / 0.3, 0.0, 1.0) * PI))
	if full and rider.splatted <= 0.0:
		pop += 0.07 * sin(rider.ready_for * 9.0)
	hud.draw_set_transform(at, 0.05 * sin(rider.ready_for * 13.0) if full else 0.0, Vector2.ONE * maxf(0.01, come * pop))
	hud.draw_circle(Vector2(0, 4), BIG + 5.0, Look.INK, true, -1, true)
	hud.draw_circle(Vector2.ZERO, BIG, Color("46557a"), true, -1, true)
	var part := TAU / needs
	for i in needs:
		hud.draw_arc(Vector2.ZERO, BIG - 6.0, -PI * 0.5 + i * part + 0.09, -PI * 0.5 + (i + 1) * part - 0.09, 14, Look.SUN if i < rider.charge else Color("2b3658"), 11.0, true)
	hud.draw_circle(Vector2.ZERO, BIG - 14.0, BIG_COLOURS[rider.big] if full else Color("37456c"), true, -1, true)
	var icon: String = BIG_ICONS[rider.big] if full else "star"
	hud.draw_texture_rect(Icons.get_icon(icon, Color.WHITE), Rect2(-25, -25, 50, 50), false, Color(1, 1, 1, 1.0 if full else 0.45))
	if full and rider.splatted <= 0.0:
		hud.draw_set_transform(at + Vector2(0, BIG + 16.0), 0.0, Vector2.ONE * maxf(0.01, come))
		Glyphs.draw_for(hud, Vector2.ZERO, device, CloudTuning.BIG_BUTTON, 44.0)
	hud.draw_set_transform(Vector2.ZERO)


## Only while it is this rider's turn: the button that drops the claw.
static func _claw(hud: Hud, rider: CloudRider, at: Vector2, device: Device) -> void:
	var pop := Look.ease_back(clampf(rider.claw_for / 0.3, 0.0, 1.0)) * (1.0 + 0.06 * sin(rider.claw_for * 8.0))
	hud.draw_set_transform(at, 0.0, Vector2.ONE * maxf(0.01, pop))
	hud.draw_circle(Vector2(0, 4), BIG + 5.0, Look.INK, true, -1, true)
	hud.draw_circle(Vector2.ZERO, BIG, CLAW.darkened(0.12), true, -1, true)
	hud.draw_arc(Vector2.ZERO, BIG - 6.0, -PI * 0.5, TAU * clampf(1.0 - rider.claw_for / ClawMachine.TURN, 0.0, 1.0) - PI * 0.5, 40, Look.SUN, 9.0, true)
	hud.draw_texture_rect(Icons.get_icon("claw", Color.WHITE), Rect2(-29, -29, 58, 58), false)
	hud.draw_set_transform(at + Vector2(0, BIG + 12.0), 0.0, Vector2.ONE * maxf(0.01, pop))
	Glyphs.draw_for(hud, Vector2.ZERO, device, CloudTuning.CLAW_BUTTON, 44.0)
	hud.draw_set_transform(Vector2.ZERO)


static func _words(hud: Hud, over: Vector2, words: String, colour: Color, big: float) -> void:
	var area := hud.area()
	var wide := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x * 0.5 * maxf(1.0, big) + 26.0
	var at := Vector2(clampf(over.x, area.position.x + wide, area.end.x - wide), over.y - 76)
	hud.draw_set_transform(at, 0.0, Vector2.ONE * maxf(0.01, big))
	hud.outlined(Look.title, Vector2.ZERO, words, 40, colour, 16)
	hud.draw_set_transform(Vector2.ZERO)


static func _chip(hud: Hud, rider: CloudRider, kind: StringName, at: Vector2, come: float, device: Device, delta: float) -> void:
	var key := "%d%s" % [rider.me.seat, kind]
	var left := rider.rest[kind] / rider.longest[kind]
	var usable := left <= 0.0 and rider.splatted <= 0.0 and rider.club.room_for(kind)
	_ready_for[key] = _ready_for.get(key, 1.0) + delta if usable else 0.0
	var pop: float = 1.0 + 0.28 * maxf(0.0, sin(clampf(_ready_for[key] / 0.26, 0.0, 1.0) * PI)) if usable else 0.9
	hud.draw_set_transform(at, 0.0, Vector2.ONE * maxf(0.01, come * pop))
	hud.draw_circle(Vector2(0, 4), ROUND + 4.0, Look.INK, true, -1, true)
	hud.draw_circle(Vector2.ZERO, ROUND, (COLOURS[kind] as Color) if usable else Color("46557a"), true, -1, true)
	if left > 0.0:
		# Fills up like a clock.
		hud.draw_arc(Vector2.ZERO, ROUND * 0.5, -PI * 0.5, TAU * (1.0 - left) - PI * 0.5, 28, (COLOURS[kind] as Color).darkened(0.38), ROUND)
	hud.draw_texture_rect(Icons.get_icon(kind, Color.WHITE), Rect2(-24, -24, 48, 48), false, Color(1, 1, 1, 1.0 if usable else 0.55))
	hud.draw_set_transform(at + Vector2(0, ROUND + 14.0), 0.0, Vector2.ONE * maxf(0.01, come))
	Glyphs.draw_for(hud, Vector2.ZERO, device, CloudTuning.BUTTON[kind], 38.0)
	hud.draw_set_transform(Vector2.ZERO)
