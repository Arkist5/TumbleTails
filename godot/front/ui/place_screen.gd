class_name PlaceScreen
extends Screen
## What to play and where. The chosen arena fills the screen; two rows of cards, Start, and the match
## options one press away. Whoever holds a controller may steer.

signal start(setup: MatchSetup)

const LEFT := 90.0
const FADE := 0.45
## A surprise and the tour show every place in turn.
const TURN := 2.6
const OPTIONS := Vector2(640, 702)

var animals: Array[int] = [0]

var _modes := ModeStrip.new()
var _places := LevelStrip.new()
var _go: Chunky
var _more: Chunky
var _sheet := Control.new()
var _view_badge := Control.new()
var _rows: Dictionary[String, MiniStepper] = {}
var _done: Chunky
var _page: Array[Control] = []
var _card: Array[Control] = []
var _open := false
var _slide := 0.0
var _now: Texture2D
var _was: Texture2D
var _shown := 9.0
var _blend := 1.0
var _blend_for := FADE
var _previous_age := 0.0
var _wanted := ""
var _loading := ""
var _turn := 0
var _turn_clock := 0.0


func _ready() -> void:
	_view_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_view_badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_view_badge.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not _open:
			_view_badge.accept_event()
			_rows.camera.step(1))
	add_child(_view_badge)
	for strip: Stepper in [_modes, _places]:
		add_child(strip)
	_go = Chunky.new("Start!", Chunky.Style.GOLD, Vector2(400, 112), "play", 56)
	_go.pressed.connect(_start)
	_more = Chunky.new("Options", Chunky.Style.TEAL, Vector2(300, 88), "gear", 38)
	_more.pressed.connect(_show_options.bind(true))
	_done = Chunky.new("Done", Chunky.Style.GOLD, Vector2(260, 82), "check", 38)
	_done.pressed.connect(_show_options.bind(false))
	for button: Chunky in [_go, _more, _done]:
		add_child(button)
	_modes.changed.connect(func(_value: int) -> void:
		Settings.lineup.mode = String(_modes.choice())
		_after_change()
		_places.show_places(_modes.choice())
		_places.show_choice(Settings.lineup.arena)
		if _fixed_arena() and current() == _places:
			focus(0, false)
		_say_place(false)
		sound.announcer.hush()
		sound.announcer.say("mode_" + String(_modes.choice()), 2, 0.35))
	_places.changed.connect(func(_value: int) -> void:
		if (Modes.named(_modes.choice()).arenas as Array).is_empty():
			Settings.lineup.arena = _places.choice()
		_after_change()
		_say_place())
	# The options lie on a sheet of their own, over the cards.
	_sheet.z_index = 1
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.draw.connect(func() -> void:
		var all := Rect2(Vector2.ZERO, _sheet.size)
		# Everything behind it steps back.
		_sheet.draw_rect(Rect2(-_sheet.position, size), Color(Look.DEEP, 0.55 * clampf(_slide, 0.0, 1.0)))
		_sheet.draw_style_box(Look.box(Color(Look.DEEP, 0.18), 40, 0), Rect2(Vector2(0, 20), all.size).grow(6))
		_sheet.draw_style_box(Look.box(Look.INK, 36, 0), Rect2(Vector2(0, 9), all.size))
		_sheet.draw_style_box(Look.box(Look.CREAM, 36, 6), all)
		var words := "Match options"
		var wide := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
		_sheet.draw_string(Look.title, Vector2((all.size.x - wide) * 0.5, 73), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Look.INK))
	add_child(_sheet)
	_option("bots", "Bots", ["0", "1", "2", "3", "4", "5", "6", "7"], func(value: int) -> void: Settings.lineup.bots = value)
	_option("skill", "Skill", Look.LEVELS, func(value: int) -> void: Settings.lineup.level = value)
	_option("sides", "Sides", ["Free-for-all", "Team up"], func(value: int) -> void: Settings.lineup.teams = value == 1)
	_option("wins", "Wins", ["1", "2", "3", "4", "5"], func(value: int) -> void: Settings.lineup.wins = value + 1)
	_option("toys", "Toys", ["Off", "On"], func(value: int) -> void: Settings.lineup.toys = value == 1)
	_option("camera", "Camera", ["Follows you", "Shared"], func(value: int) -> void: Settings.lineup.camera = value)
	_page = [_modes, _places, _go, _more]
	for stop: Control in _card + ([_done] as Array[Control]):
		stop.z_index = 2
	for stop: Control in _page + _card + ([_done] as Array[Control]):
		stop.mouse_entered.connect(point.bind(stop))


func _option(key: String, title: String, names: Array[String], change: Callable) -> void:
	var row := MiniStepper.new(title, names)
	row.changed.connect(func(value: int) -> void:
		change.call(value)
		_after_change())
	_rows[key] = row
	_card.append(row)
	add_child(row)


func _after_change() -> void:
	_settle()
	Settings.write()
	sound.ui("toggle", 0.5)


func open() -> void:
	_modes.show_choice(Settings.lineup.mode)
	_places.show_places(_modes.choice())
	_places.show_choice(Settings.lineup.arena)
	_rows.skill.value = Settings.lineup.level
	_rows.wins.value = Settings.lineup.wins - 1
	_rows.toys.value = 1 if Settings.lineup.toys else 0
	_rows.camera.value = Settings.lineup.camera
	_settle()
	_open = false
	_slide = 0.0
	stops = _page
	at = 2
	_was = null
	_now = null
	_wanted = ""
	_shown = 9.0
	_say_place(false)
	super()


func _fixed_arena() -> bool:
	return not (Modes.named(_modes.choice()).arenas as Array).is_empty()


## Not every mode has a say in who is with whom, and there is room for eight.
func _settle() -> void:
	var sides: String = Modes.named(_modes.choice()).sides
	var people := animals.size()
	var least := 1 if people < 2 or sides in ["any", "teams"] and Settings.lineup.teams else 0
	Settings.lineup.bots = clampi(Settings.lineup.bots, least, 8 - people)
	# Browsing past the castle or boss mustn't rewrite the party size.
	var limits := MatchSetup.bot_limits(_modes.choice(), people, Settings.lineup.teams)
	_rows.bots.minimum = limits.x
	_rows.bots.title = "Friends" if sides == "together" else "Bots"
	_rows.bots.names.assign(["0","1","2","3","4","5","6","7"].slice(0, limits.y + 1))
	_rows.bots.value = clampi(Settings.lineup.bots, limits.x, limits.y)
	_rows.camera.names.assign(["Split screen" if people == 2 else "Follow", "Shared"])
	_places.mouse_filter = Control.MOUSE_FILTER_IGNORE if _fixed_arena() else Control.MOUSE_FILTER_STOP
	_rows.sides.names.assign(["P1 against P2", "Same team"] if sides == "teams" and people > 1 else ["Free-for-all", "Team up"])
	_rows.sides.value = 1 if Settings.lineup.teams else 0
	# Against a boss it is one long fight with up to four friends. A party has its own lengths.
	_rows.wins.visible = sides != "together" and sides != "party"
	_rows.toys.visible = sides == "party" or Modes.has_toys(_modes.choice())
	_rows.sides.visible = sides == "any" or sides == "teams" and people > 1


func press(action: StringName, device: Device) -> void:
	if not _open:
		if action in [&"prev", &"next"]:
			_modes.step(-1 if action == &"prev" else 1)
			return
		if action == &"more":
			_rows.camera.step(1)
			return
		if action == &"alt":
			_show_options(true)
			return
		if action == &"pause":
			_go.click()
			return
		# The rows run the width of the screen, so up and down simply go through them.
		if action == &"up" and current() == _more or action == &"left" and current() == _more:
			focus(2 if action == &"left" else (0 if _fixed_arena() else 1))
			return
	elif action == &"alt" or action == &"pause":
		_show_options(false)
		return
	super(action, device)


func _move(way: StringName) -> void:
	if _open:
		if way in [&"up", &"down"]:
			var next := at
			for turn in stops.size():
				next = posmod(next + (1 if way == &"down" else -1), stops.size())
				if stops[next].visible:
					break
			focus(next)
		return
	match way:
		&"up":
			focus(0 if _fixed_arena() else maxi(mini(at, 2) - 1, 0))
		&"down":
			if at < 2:
				focus(2 if _fixed_arena() else at + 1)
		&"right":
			focus(3 if at == 2 else at)


func back(_device: Device) -> void:
	sound.ui("back", 0.6)
	if _open:
		_show_options(false)
	else:
		leave.emit(&"lineup")


func _show_options(yes: bool) -> void:
	_open = yes
	for stop in stops:
		stop.set(&"focused", false)
	stops = _card + ([_done] as Array[Control]) if yes else _page
	sound.ui("ok" if yes else "back", 0.5)
	focus(0 if yes else 2, false)


func _start() -> void:
	sound.ui("ok", 0.8, 1.2)
	start.emit(MatchSetup.from_lineup(animals))


func _say_place(aloud := true) -> void:
	_turn_clock = 0.0
	_picture(_places.cards[_places.value])
	if aloud:
		var card := _places.cards[_places.value]
		sound.announcer.hush()
		sound.announcer.say(Announcer.venue(card.title), 2, 0.35)


## Never decode all six 4K backgrounds to choose a single surprise.
## Show the small card straight away. There is at most one full-size job
## in flight, even when somebody holds the stick all the way across.
func _picture(card: Dictionary) -> void:
	if not card.picture:
		var levels := _places.cards.filter(func(c: Dictionary) -> bool: return c.picture != null)
		if levels.is_empty():
			return
		_turn = (_turn + 1) % levels.size()
		card = levels[_turn]
	var large := "res://front/ui/levels/full/%s.jpg" % card.id
	if _wanted == large:
		return
	_wanted = large
	_replace(card.picture, FADE)
	_shown = 0.0
	_request()


func _replace(picture: Texture2D, duration: float) -> void:
	_was = _now
	_previous_age = _shown
	_now = picture
	_blend_for = duration
	_blend = 0.0 if _was else 1.0


func _request() -> void:
	if _loading or not _wanted or DisplayServer.get_name() == "headless":
		return
	if ResourceLoader.exists(_wanted) and ResourceLoader.load_threaded_request(_wanted, "Texture2D") == OK:
		_loading = _wanted


func _collect() -> void:
	if not _loading or ResourceLoader.load_threaded_get_status(_loading) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var path := _loading
	_loading = ""
	var photo := ResourceLoader.load_threaded_get(path) as Texture2D
	if path != _wanted:
		_request()
	elif photo:
		# Keep a crossfade already in progress. Otherwise sharpen the
		# preview gently, without resetting the title or the camera.
		if _was:
			_now = photo
		else:
			_replace(photo, .15)


func close() -> void:
	super()
	_wanted = ""
	_was = null
	_now = null


func _exit_tree() -> void:
	if _loading:
		ResourceLoader.load_threaded_get(_loading)
		_loading = ""


func _pending_work() -> bool:
	return not _loading.is_empty()


func _process(delta: float) -> void:
	_collect()
	if not visible:
		_update_activity()
		return
	super(delta)
	var step := Tempo.real(delta)
	_shown += step
	_previous_age += step
	_blend = minf(1., _blend + step / _blend_for)
	if _blend >= 1.:
		_was = null
	_turn_clock += step
	if _turn_clock > TURN and not _places.cards[_places.value].picture:
		_turn_clock = 0.0
		_picture(_places.cards[_places.value])
	_slide = move_toward(_slide, 1.0 if _open else 0.0, step * 5.0)
	var bottom := size.y
	_view_badge.visible = not _open and _slide < .05
	_view_badge.size = Vector2(340, 78)
	_view_badge.position = Vector2(size.x - LEFT - _view_badge.size.x, 57.)
	enter(_modes, Vector2(LEFT, bottom - 540), Vector2(0, 300), 0)
	enter(_places, Vector2(LEFT, bottom - 392), Vector2(0, 300), 1)
	enter(_go, Vector2(LEFT, bottom - 236), Vector2(0, 300), 2)
	enter(_more, Vector2(LEFT + 440, bottom - 224), Vector2(0, 300), 3)
	var card := _options_card()
	_sheet.position = card.position
	_sheet.size = card.size
	_sheet.visible = _slide > 0.01
	if _sheet.visible:
		_sheet.queue_redraw()
	var y := card.position.y + 108.0
	for row: Control in _card:
		row.position = Vector2(card.position.x + 60, y)
		if row.visible:
			y += 72.0
	_done.position = Vector2(card.get_center().x - _done.size.x * 0.5, card.end.y - 108)
	queue_redraw()


func _options_card() -> Rect2:
	var t := Look.ease_back(_slide) if _open else _slide
	return Rect2(Vector2(size.x - (OPTIONS.x + 90.0) * t, (size.y - OPTIONS.y) * 0.5 - 60.0), OPTIONS)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.DEEP)
	if _was:
		_cover(_was, 1.0, _previous_age)
	if _now:
		_cover(_now, _blend, _shown)
	_shade()
	var card := _places.cards[_places.value]
	var mode: Dictionary = Modes.named(_modes.choice())
	var at_title := Vector2(LEFT, size.y - 646.)
	var name_: String = mode.title
	draw_string_outline(Look.title, at_title + Vector2(0, 9), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 116, 30, Look.INK)
	draw_string_outline(Look.title, at_title, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 116, 25, Look.INK)
	draw_string(Look.title, at_title, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 116, Color.WHITE)
	var line := _task(mode)
	if not _fixed_arena():
		var come := Look.ease_back(clampf((_shown + .12) / .34, 0., 1.)) if card.picture else 1.
		_venue(card, at_title + Vector2(-50. * (1.-come), -196.))
		line += "   " + card.line + "."
	else:
		_fixed_tip(mode, card)
	_shadowed(Look.strong, at_title + Vector2(4, 69), line, _letters(line, 38, size.x - 2. * LEFT), Look.SUN)
	if _view_badge.visible:
		_camera_button()
	# What Options would show, so nobody has to open it to check.
	var friends: bool = mode.sides == "together"
	var bots: int = _rows.bots.value
	var helper := "friend" if friends else "bot"
	var bits: PackedStringArray = ["1 %s" % helper if bots == 1 else "%d %ss" % [bots, helper], Look.LEVELS[Settings.lineup.level]]
	if _rows.sides.visible:
		bits.append(_rows.sides.names[_rows.sides.value])
	if _rows.wins.visible:
		bits.append("First to %d" % Settings.lineup.wins if Settings.lineup.wins > 1 else "One round")
	if _rows.toys.visible:
		bits.append("Toys on" if Settings.lineup.toys else "No toys")
	var summary := "   •   ".join(bits)
	_shadowed(Look.strong, Vector2(LEFT + 780, size.y - 168), summary, _letters(summary, 32, size.x - 780 - 2. * LEFT))
	if not _open:
		var verb: String = ["Next game", "Next arena", "Start", "Options"][at]
		var entries := [[&"ok", verb], [[&"prev", &"next"], "Game"], [&"alt", "Options"], [&"back", "Back"]]
		if at <= 1 and players.latest.is_pad():
			entries.insert(1, [&"pause", "Start"])
		hint_bar(entries)


func _task(mode: Dictionary) -> String:
	match mode.id:
		&"stand": return "Knock everyone else off."
		&"tick": return "Hit or grab a rival to pass the bomb."
		&"crown": return "Wear the crown for 20 seconds."
		&"ball": return "Score in the other team’s goal. Anything goes."
		&"castle": return "Steal their king and carry him back to your cushion."
		&"boss": return "Team up to bring down Grumblegear."
		&"party": return "Collect the most stars in five games. The finale counts double!"
	return mode.line


func _letters(line: String, largest: int, limit: float) -> int:
	var width := Look.strong.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, largest).x
	return mini(largest, floori(limit * largest / maxf(1., width)))


func _venue(card: Dictionary, pos: Vector2) -> void:
	var words: String = card.title
	var wide := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var rect := Rect2(pos, Vector2(103. + wide, 70.))
	draw_style_box(Look.box(Color(Look.DEEP,.94), 25, 3, Look.CREAM), rect)
	var icon := "compass" if card.picture else String(card.icon)
	draw_texture_rect(Icons.get_icon(icon, Look.SUN), Rect2(pos + Vector2(18,13), Vector2(44,44)), false)
	draw_string(Look.title, pos + Vector2(74,48), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Look.CREAM)


func _fixed_tip(mode: Dictionary, card: Dictionary) -> void:
	var pos := _places.position + Vector2(236, 65)
	var title: String = "Five stops" if mode.id == &"party" else card.title
	var note: String = card.line + "."
	if mode.id == &"castle":
		note = "Feed your king cake to make him heavier. Punch through the wafer walls."
	elif mode.id == &"party":
		note = "Crown Rush, Tick-Tock Tail and Paw Ball, then Boss Bash and Last One Standing."
	_shadowed(Look.title, pos, title, 44)
	_shadowed(Look.strong, pos + Vector2(0, 46), note, 32, Look.CREAM)


func _camera_button() -> void:
	var button := Rect2(_view_badge.position, _view_badge.size)
	var name_: String = "Shared camera" if Settings.lineup.camera else ("Split screen" if animals.size() == 2 else "Follow camera")
	var tint := Look.SUN if _view_badge.get_global_rect().has_point(get_global_mouse_position()) else Look.CREAM
	draw_style_box(Look.box(Color(Look.DEEP, .9), 39, 4, tint), button)
	Glyphs.draw_for(self, button.position + Vector2(47., 38.), players.latest, &"more", 50.)
	draw_string(Look.title, button.position + Vector2(89., 50.), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, tint)


## Fills the screen with a picture, drifting closer all the while.
func _cover(picture: Texture2D, alpha: float, age: float) -> void:
	var zoom := 1.03 + 0.045 * (1.0 - exp(-age * 0.12))
	var has := picture.get_size()
	var big := has * maxf(size.x / has.x, size.y / has.y) * zoom
	draw_texture_rect(picture, Rect2((size - big) * Vector2(0.5, 0.35), big), false, Color(1, 1, 1, alpha))


func _shade() -> void:
	var dark := Color(Look.DEEP, 0.9)
	var none := Color(Look.DEEP, 0.0)
	var from := size.y * 0.24
	var half := Color(Look.DEEP, 0.5)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.6, 0), Vector2(size.x * 0.6, size.y), Vector2(0, size.y)]), PackedColorArray([half, none, none, half]))
	draw_polygon(PackedVector2Array([Vector2(0, from), Vector2(size.x, from), size, Vector2(0, size.y)]), PackedColorArray([none, none, dark, dark]))
