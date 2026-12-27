class_name ReelScreen
extends Screen
## Y opens the edit from a podium. It plays once in order, then rests
## on the last shot. Left or right always selects a complete moment.

var player: Replay
var cover: Wipe
var movie: ClipRecorder
## Tests can use an isolated folder. Players use their own Videos folder.
var destination := ""
var _status := ""
var _status_until := 0.0
var _movie_in := 0.0
var _positive := false
var _hold := 0.0
var _first := false
var _over := &""
var _buttons: Dictionary[StringName, Rect2] = {}


func _init() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP


func open() -> void:
	super()
	_over = &""
	_first = true
	_select(0, false)
	player.frozen = true


func _exit_tree() -> void:
	if movie:
		movie.cancel(false)
		movie = null


func close() -> void:
	if movie:
		movie.cancel(false)
		movie = null
	if player:
		player.close()
		player = null
	_buttons.clear()
	super()


func _select(index: int, hear := true) -> void:
	at = posmod(index, player.reel.clips.size())
	_hold = 0.0
	_status = ""
	_movie_in = 0.0
	player.play_cut(player.reel.clips[at])
	if player.cut.movie_path and not FileAccess.file_exists(player.cut.movie_path):
		player.cut.movie_path = ""
	if hear:
		sound.mixer.play("whiff", 0.36, &"ui", Vector3.INF, 0.87)
	queue_redraw()


func press(action: StringName, device: Device) -> void:
	if not player or cover.busy:
		return
	_first = false
	if movie:
		if action in [&"back", &"pause"]:
			back(device)
		return
	match action:
		&"alt": _save()
		&"back", &"pause": back(device)
		&"prev", &"left": _select(at - 1)
		&"next", &"right": _select(at + 1)
		&"more": _select(at)
		&"ok":
			if player.ended:
				_select(0 if at + 1 == player.reel.clips.size() else at + 1)
			else:
				player.frozen = not player.frozen
				sound.ui("move", 0.35, 0.8 if player.frozen else 1.1)


func _note(message: String, success := false) -> void:
	_status = message
	_positive = success
	_status_until = clock + 4.6
	_movie_in = clock + 0.7
	_over = &""
	_buttons.clear()
	queue_redraw()


func _save() -> void:
	if clock < _movie_in or movie or not player or not player.cut:
		return
	var clip := player.cut
	if clip.movie_path and FileAccess.file_exists(clip.movie_path):
		if OS.shell_show_in_file_manager(clip.movie_path) != OK:
			_note("Saved in " + clip.movie_path.get_base_dir(), true)
		return
	clip.movie_path = ""
	movie = ClipRecorder.new()
	if not movie.start(player, destination if destination else ClipFile.directory()):
		_note(movie.why)
		movie = null
		return
	sound.ui("ok", 0.4)
	_over = &""
	_buttons.clear()
	queue_redraw()


func _finish_movie() -> void:
	if movie.name:
		player.cut.movie_path = movie.name
		var folder := movie.name.get_base_dir()
		_note("Saved in %s / %s" % [folder.get_base_dir().get_file(), folder.get_file()], true)
		sound.ui("sticker", 0.5)
	else:
		_note(movie.why)
		sound.ui("back", 0.45)
	movie = null


func back(_device: Device) -> void:
	if movie:
		movie.cancel()
		_finish_movie()
		return
	sound.ui("back", 0.58)
	leave.emit(&"reel_back")


func _process(delta: float) -> void:
	if not visible or not player:
		return
	super(delta)
	if movie:
		if movie.advance():
			_finish_movie()
		queue_redraw()
		return
	if not cover.busy:
		if _first:
			_first = false
			player.frozen = false
		if player.ended and not player.frozen and at + 1 < player.reel.clips.size():
			_hold += Tempo.real(delta)
			if _hold >= 0.45:
				_select(at + 1)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not player or not event is InputEventMouse:
		return
	var pos := (event as InputEventMouse).position
	_over = &""
	for key in _buttons:
		if _buttons[key].has_point(pos):
			_over = key
			break
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _over else Control.CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed:
		if movie and _over != &"back":
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			press(_over if _over else &"ok", null)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			press(&"prev" if event.button_index == MOUSE_BUTTON_WHEEL_UP else &"next", null)


func _draw() -> void:
	if not player or not player.cut:
		return
	_buttons.clear()
	if movie:
		_draw_recording()
		return
	var clip := player.cut
	var total := player.reel.clips.size()
	draw_rect(Rect2(0, 0, size.x, 90), Look.DEEP)
	draw_rect(Rect2(0, size.y - 96, size.x, 96), Look.DEEP)
	var y := size.y - 97
	var space := (size.x + 4) / total
	for i in total:
		var progress := player.fraction() if i == at else (1.0 if i < at else 0.0)
		draw_rect(Rect2(i * space, y - 5, space - 4, 8), Color("36527b"))
		draw_rect(Rect2(i * space, y - 5, (space - 4) * progress, 8), Look.SUN)
	# Keep the picture clear. Credits sit in the top letterbox.
	var plate := Rect2(36, 16, 292, 58)
	draw_style_box(Look.box(Look.SUN, 20, 0), plate)
	draw_centred(Look.title, plate.get_center() - Vector2(0, 1), "BLOOPER REEL", 36)
	draw_centred(Look.title, Vector2(size.x * 0.5, 44), clip.moment.caption, 49, Look.CREAM)
	if clip.star:
		var face := Vector2(size.x - 305, 45)
		var animal := clip.tape.fighters[clip.moment.credit].animal
		draw_texture_rect(Portraits.of(animal), Rect2(face - Vector2(36, 30), Vector2(72, 60)), false)
		draw_centred(Look.title, face + Vector2(120, -1), clip.star, 35, Look.CREAM)
		var colour := Look.MUTED if clip.badge == "Bot" else Look.PEOPLE[clip.moment.credit]
		draw_style_box(Look.box(colour, 16, 0), Rect2(size.x - 100, 24, 70, 42))
		draw_centred(Look.title, Vector2(size.x - 65, 44), clip.badge, 26, Color.WHITE, 6)
	var playing := "Resume" if player.frozen else "Pause"
	if player.ended:
		playing = "Play all" if at + 1 == total else "Next"
	var bottom := size.y - 46.0
	var x := _key(&"ok", &"ok", playing, 60, bottom)
	x = _key(&"more", &"more", "Again", x, bottom)
	x = _key(&"alt", &"punch", "Show folder" if clip.movie_path else "Save clip", x, bottom)
	_key(&"back", &"back", "Results", x, bottom)
	if _status and clock < _status_until:
		var ink := Look.SUN_TOP if _positive else Look.CREAM
		var message := _status if _status.length() < 80 else _status.left(27) + "..." + _status.right(48)
		var pixels := minf(size.x - 100, Look.strong.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 72)
		var tag := Rect2((size.x - pixels) * 0.5, y - 88, pixels, 64)
		draw_style_box(Look.box(Look.DEEP, 22, 3, Look.INK), tag)
		draw_centred(Look.strong, tag.get_center(), message, 30, ink)
	draw_centred(Look.title, Vector2(size.x - 221, bottom), "%d / %d" % [at + 1, total], 35, Look.SUN_TOP)
	if total > 1:
		_arrow(&"prev", "left", Vector2(size.x - 355, bottom))
		_arrow(&"next", "right", Vector2(size.x - 87, bottom))


func _draw_recording() -> void:
	var bar := float(ClipRecorder.BAR)
	var at_y := size.y - bar
	draw_rect(Rect2(0, 0, size.x, bar), ClipRecorder.SHADE)
	draw_rect(Rect2(0, at_y, size.x, bar), ClipRecorder.SHADE)
	draw_rect(Rect2(0, at_y, size.x * movie.progress(), 5), Look.SUN)
	var message := "Saving clip    %d%%" % floori(movie.progress() * 100.0)
	draw_centred(Look.title, Vector2(size.x * 0.5, at_y + 36), message, 34, Look.SUN_TOP)
	_key(&"back", &"back", "Cancel", size.x - 220, at_y + 36)


func _key(id: StringName, glyph: StringName, text: String, x: float, y: float) -> float:
	var cap := players.latest.cap(glyph)
	var width := Glyphs.width(cap, 44)
	var wide := width + 14 + Look.strong.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	_buttons[id] = Rect2(x - 15, y - 33, wide + 30, 66)
	if _over == id:
		draw_style_box(Look.box(Color("304e7d"), 22, 0), _buttons[id])
	Glyphs.draw_for(self, Vector2(x + width * 0.5, y - 1), players.latest, glyph, 44)
	draw_string(Look.strong, Vector2(x + width + 14, y + 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Look.CREAM)
	return x + wide + 52


func _arrow(id: StringName, icon: String, spot: Vector2) -> void:
	_buttons[id] = Rect2(spot - Vector2(62, 33), Vector2(124, 66))
	draw_style_box(Look.box(Look.SUN_TOP if _over == id else Look.INK, 24, 3, Color("48678c")), _buttons[id])
	draw_texture_rect(Icons.get_icon(icon, Look.INK if _over == id else Look.CREAM), Rect2(spot - Vector2(19, 19), Vector2(38, 38)), false)
