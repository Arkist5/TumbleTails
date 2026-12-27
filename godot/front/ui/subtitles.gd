extends Control
## One shared subtitle for the take that actually reached the loudspeaker.
## A queued or expired line never gets a turn on screen. Grumblegear has
## his own speech bubble, attached to the puppet.

var lines: Dictionary
var words := ""
var box := Rect2()
var _hud: Hud
var _menus: Callable
var _left := 0.
var _next := ""
var _in := 0.
var _plate := Look.box(Color(Look.DEEP, .946), 21, 2, Color("ffffff80"))


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func listen(voice: Announcer, hud: Hud, menus: Callable) -> void:
	_hud = hud
	_menus = menus
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://front/sound/lines.json"))
	voice.spoken.connect(_line)
	voice.silenced.connect(clear)


func clear() -> void:
	words = ""
	_hud.subtitled = ""
	_next = ""
	_left = 0.
	hide()


func _line(take: String, seconds: float) -> void:
	clear()
	if not Settings.values.subtitles or not lines.has(take):
		return
	# Three, two, one and Go already fill the middle of the picture.
	if _hud.visible and _hud.game:
		if take in ["3", "2", "1", "go"]:
			return
		if take.begins_with("map_") and String(lines[take]).trim_suffix("!") == _hud.game.arena.title:
			return
	words = lines[take]
	if take == "title_christmas":
		# There are two phrases with a breath between them. Splitting
		# here keeps both controls at the foot of the home screen free.
		_in = 2.92
		_next = words.get_slice("\n", 1)
		words = words.get_slice("\n", 0)
	# Fast calls can still be read. The next line always takes over.
	_left = maxf(seconds + .27, clampf(.65 + .047 * words.length(), 1.33, 3.2))
	_hud.subtitled = words
	show()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	var step := Tempo.real(delta)
	_left -= step
	if not _next.is_empty():
		_in -= step
		if _in <= 0.:
			words = _next
			_hud.subtitled = words
			_next = ""
	# Use one copy of a mirrored hint through the whole announcement.
	if _hud.visible and _hud.game and _hud.game.mode is Expedition:
		var trip := _hud.game.mode as Expedition
		if trip.on_clock() and not get_tree().paused and trip.instant == words:
			_left = maxf(_left, trip.instant_left)
	if _left <= 0. or not Settings.values.subtitles:
		clear()
		return
	queue_redraw()


func _middle(width: float) -> Vector2:
	var page: Screen = _menus.call()
	var x := size.x * .5
	var y := size.y - 71.
	if page is PlaceScreen or page is SettingsScreen:
		x = maxf(x, 681. + width * .5)
	elif page is ReelScreen:
		y -= 99.
	elif page and not page is HomeScreen:
		# Line-up buttons, unlocked outfits, the party standings, etc.
		y -= 102.
	elif _hud.visible and _hud.game:
		y = _hud.subtitle_y()
	return Vector2(minf(x, size.x - width * .5 - 60.), y)


func _draw() -> void:
	if not words:
		return
	var letters := 46 if Settings.values.subtitles == 2 else 35
	var wide := Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var room := size.x - 264.
	if wide > room:
		letters = floori(letters * room / wide)
		wide = Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var span := Vector2(wide + letters + 64., letters + 29.)
	var middle := _middle(span.x).round()
	box = Rect2((middle - span * .5).round(), span)
	draw_style_box(_plate, box)
	draw_texture_rect(Icons.get_icon("sound", Look.SUN), Rect2(box.position.x + 20., middle.y - letters * .5, letters, letters), false)
	draw_string(Look.strong, Vector2(box.end.x - wide - 27., middle.y + letters * .34), words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)
