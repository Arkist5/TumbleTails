class_name SettingsScreen
extends Screen
## Sound and feel on the left, picture on the right. Every change is heard or seen at once.

const CARD := Vector2(1640, 862)
const FEEL := ["Off", "Gentle", "Full"]
const SAMPLE := "amb_rigging"

var from_pause := false
var _rows: Array[Dictionary] = []
var _done: Chunky
var _sample_until := 0.
var _columns := 0


func _ready() -> void:
	for entry: Array in [
		["Volume", "master"], ["Music", "music"], ["Effects", "effects"], ["Animal voices", "voices"],
		["Announcer", "announcer"], ["Background", "ambience"],
	]:
		_row(entry[0], [], entry[1], 0)
	_row("Subtitles", ["Off", "On", "Large"], "subtitles", 0)
	_columns = _rows.size()
	_row("Rumble", FEEL, "rumble", 1)
	_row("Screen shake", FEEL, "shake", 1)
	_row("Hit pause", ["Off", "On"], "hitstop", 1)
	_row("Picture", ["Auto", "Fast", "Good", "Best"], "quality", 1)
	_row("Full screen", ["Off", "On"], "fullscreen", 1)
	var limits: Array = Settings.FPS.map(func(limit: int) -> String: return "No limit" if limit == 0 else str(limit) + " fps")
	_row("Frame rate", limits, "fps", 1)
	_row("Move tips", ["Off", "On"], "tips", 1)
	_done = Chunky.new("Done", Chunky.Style.GOLD, Vector2(340, 92), "check", 42)
	_done.pressed.connect(func() -> void: back(null))
	add_stop(_done)


func _row(title: String, options: Array, key: String, column: int) -> void:
	var names: Array[String] = []
	names.assign(options)
	var row := Stepper.new(title, names, _shown(key), 750.0)
	row.changed.connect(func(value: int) -> void: _change(key, value))
	add_stop(row)
	_rows.append({row = row, key = key, column = column})


## Picture has one more choice than there are detail levels: Auto keeps the game at 60 by itself.
func _shown(key: String) -> int:
	if key == "quality":
		return 0 if Settings.values.auto else int(Settings.values.quality) + 1
	return int(Settings.values[key])


func open() -> void:
	at = 0
	super()
	for entry in _rows:
		entry.row.value = _shown(entry.key)


func close() -> void:
	_stop_sample()
	super()


func _stop_sample() -> void:
	if _sample_until > 0. and sound.ambience.track == SAMPLE:
		sound.ambience.play("")
	_sample_until = 0.


## Up and down walk both columns as one list. Left and right already belong to the steppers.
func _move(way: StringName) -> void:
	if way in [&"up", &"down"]:
		focus(posmod(at + (1 if way == &"down" else -1), stops.size()))


func press(action: StringName, device: Device) -> void:
	if action in [&"prev", &"next", &"guard"]:
		focus((at + _columns) % _rows.size() if at < _rows.size() else (0 if action == &"prev" else _columns))
	else:
		super(action, device)


func back(_device: Device) -> void:
	sound.ui("back", 0.6)
	leave.emit(&"pause" if from_pause else &"home")


func _change(key: String, value: int) -> void:
	if key == "quality":
		Settings.values.auto = value == 0
		value = value - 1 if value else 2
	Settings.put(key, value == 1 if Settings.DEFAULTS[key] is bool else value)
	match key:
		"effects":
			sound.mixer.play("kick", .59, &"impact")
		"voices":
			sound.hello(SoundBank.dice.randi_range(0, Roster.ANIMALS.size() - 1))
		"announcer":
			sound.announcer.say("title", 6)
		"ambience":
			# The menu has no environmental sound of its own. From pause
			# you already hear the actual room, including this chapter.
			if not from_pause and (not sound.ambience.track or _sample_until > 0.):
				sound.ambience.play(SAMPLE)
				_sample_until = clock + 3.45
		"subtitles":
			if value:
				sound.announcer.hush()
				sound.announcer.say("trip_pair", 6)
			else:
				sound.ui("toggle", .6)
		"rumble":
			for seat in 2:
				players.buzz(seat, 0.7, 0.6, 0.25)
			if players.latest.is_pad() and players.seat_of(players.latest) < 0:
				var scale := [0.0, 0.5, 1.0][value] as float
				Input.start_joy_vibration(players.latest.index, 0.7 * scale, 0.6 * scale, 0.25)
		"quality", "fullscreen", "fps":
			Settings.apply_picture(get_window())
		_:
			sound.ui("toggle", 0.6)


func _process(delta: float) -> void:
	super(delta)
	if _sample_until > 0. and clock >= _sample_until:
		_stop_sample()
	var card := _card()
	var lines := [0, 0]
	for entry in _rows:
		entry.row.position = card.position + Vector2(50 + entry.column * 790, 176 + lines[entry.column] * 78)
		lines[entry.column] += 1
	_done.position = Vector2(card.get_center().x - _done.size.x * 0.5, card.end.y - 124)
	queue_redraw()


func _card() -> Rect2:
	var t := Look.ease_back(clampf(clock / 0.3, 0.0, 1.0))
	return Rect2((size - CARD) * 0.5 + Vector2(0, -20 + (1.0 - t) * 260.0), CARD)


func _draw() -> void:
	var card := _card()
	draw_card(card)
	draw_centred(Look.title, Vector2(card.get_center().x, card.position.y + 62), "Settings", 62)
	for column in 2:
		var x := card.position.x + 74 + column * 790
		draw_texture_rect(Icons.get_icon("sound" if column == 0 else "screen", Look.TEAL_LIP), Rect2(x, card.position.y + 118, 40, 40), false)
		draw_string(Look.title, Vector2(x + 54, card.position.y + 151), "Sound" if column == 0 else "Feel and picture", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Look.TEAL_LIP)
	hint_bar([[&"back", "Back"], [&"guard", "Switch column"]])
