class_name ChartScreen
extends Screen
## Five islands threaded on a stitched route. Everyone can inspect every
## landmark. Win a port to play the next one and try its harder route.

signal depart(plan: MatchSetup)

const FRAME := Vector2(1860, 1080)
const CARD := Rect2(1152, 60, 666, 902)
const HARD := Rect2(48, 682, 267, 64)
const CAMERA := Rect2(331, 682, 287, 64)
const PHOTO := Rect2(66,209,348,71)

var passport: Passport
var crew: Array[int] = []
var chapter := 0
var hard := false
var studio: PortLights

var _cloth := ColorRect.new()
var _go := Chunky.new("Set off!", Chunky.Style.GOLD, Vector2(510, 108), "play", 45)
var _focus: Array[float] = []
var _slide := 0.0
var _blocked := 0.0
var _locked_hard := false
var _camera_note := 0.0
var _offset := Vector2.ZERO
var _paper := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cloth.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.show_behind_parent = true
	var material := ShaderMaterial.new()
	material.shader = load("res://adventure/chart/map_cloth.gdshader")
	_cloth.material = material
	add_child(_cloth)
	_go.pressed.connect(_start)
	add_child(_go)
	_focus.resize(Trail.STOPS.size())


func open() -> void:
	super()
	studio = PortLights.new()
	add_child(studio)
	_focus.fill(0.0)
	_focus[chapter] = 1.0
	_slide = 0.0
	_camera_note = 0.0
	_blocked = 0.0
	_choose(chapter, false)


func close() -> void:
	super()
	if studio:
		studio.queue_free()
		studio = null


func _choose(i: int, heard := true) -> void:
	chapter = posmod(i, Trail.STOPS.size())
	if not passport.cleared(chapter):
		hard = false
	_blocked = 0.0
	_go.disabled = not passport.unlocked(chapter)
	_go.focused = not _go.disabled
	_go.icon = "lock" if _go.disabled else "play"
	_go.text = "Beat chapter %d first" % chapter if _go.disabled else ("Go Hard!" if hard else ("Play again" if passport.cleared(chapter) else "Set off!"))
	if heard:
		_slide = 1.0
		sound.ui("paper", 0.48, 0.95 + 0.046 * chapter)


func _locked(wanted_hard: bool) -> void:
	_blocked = 1.0
	_locked_hard = wanted_hard
	_go.nudge()
	sound.ui("back", 0.46)


func _start() -> void:
	if clock < 0.33:
		return
	if not passport.unlocked(chapter, hard):
		_locked(false)
		return
	if not _installed():
		_locked(false)
		return
	# A sleeping controller should take the crew to the sign-in page.
	for seat in crew.size():
		if not players.seats[seat] or not players.seats[seat].connected:
			back(null)
			return
	if crew.is_empty():
		back(null)
		return
	sound.ui("ok", 0.72)
	depart.emit(Trail.setup(chapter, hard, crew))


func back(_device: Device) -> void:
	sound.ui("back", 0.54)
	leave.emit(&"crew")


func press(action: StringName, device: Device) -> void:
	match action:
		&"left", &"prev", &"down":
			_choose(chapter - 1)
		&"right", &"next", &"up":
			_choose(chapter + 1)
		&"ok":
			_go.click()
		&"back", &"pause":
			back(device)
		&"more":
			Settings.lineup.camera = 1 - int(Settings.lineup.camera)
			_camera_note = clock + 3.65
			Settings.write()
			sound.ui("toggle", 0.54)
		&"alt":
			if not passport.cleared(chapter):
				_locked(true)
				return
			hard = not hard
			_choose(chapter, false)
			sound.ui("toggle", 0.64, 0.84 if hard else 1.14)


func _gui_input(event: InputEvent) -> void:
	if not visible or clock < 0.33 or not event is InputEventMouseButton or not event.pressed:
		return
	var p := (event as InputEventMouseButton).position
	if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_choose(chapter + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		back(null)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var pen := p - _paper
		if passport.cleared(Trail.PARTY) and (PHOTO.has_point(p-_offset) or Rect2(637,332,205,114).has_point(p-_offset)):
			leave.emit(&"postcard")
		elif HARD.has_point(pen):
			press(&"alt", players.latest)
		elif CAMERA.has_point(pen):
			press(&"more", players.latest)
		elif pen.distance_to(Vector2(69, 55)) < 40:
			_choose(chapter - 1)
		elif pen.distance_to(Vector2(CARD.size.x - 69, 55)) < 40:
			_choose(chapter + 1)
		else:
			for i in SeaChart.PORTS.size():
				if Rect2(SeaChart.PORTS[i] + _offset - Vector2(144, 114), Vector2(288, 265)).has_point(p):
					_choose(i)
					break
	accept_event()


func _process(delta: float) -> void:
	if not visible or not studio:
		return
	super(delta)
	var step := Tempo.real(delta)
	studio.advance(step, chapter)
	_slide = move_toward(_slide, 0.0, 4.4 * step)
	_blocked = move_toward(_blocked, 0.0, 0.46 * step)
	for i in _focus.size():
		_focus[i] = move_toward(_focus[i], 1.0 if i == chapter else 0.0, 5.2 * step)
	_offset = (size - FRAME) * 0.5 + Vector2(0, 30)
	var spring := 1.0 - Look.ease_back(clampf(clock / 0.43, 0.0, 1.0))
	var shake := sin(37 * _blocked) * 13 * maxf(0.0, 4.0 * _blocked - 3.0)
	_paper = _offset + CARD.position + Vector2(294 * spring + 35 * _slide * _slide + shake, 0)
	_go.position = _paper + Vector2((CARD.size.x - _go.size.x) * 0.5, 770)
	(_cloth.material as ShaderMaterial).set_shader_parameter(&"pixels", size)
	queue_redraw()


func _draw() -> void:
	if not visible or not studio:
		return
	SeaChart.ocean(self, _offset, clock)
	SeaChart.route(self, passport.clears(), clock)
	if passport.unlocked(Trail.PARTY):
		SeaChart.invitation(self,_offset,clock,passport.cleared(Trail.PARTY))
	for i in Trail.STOPS.size():
		_island(i)
	draw_set_transform(_offset)
	_header()
	draw_set_transform(_paper)
	_card()
	draw_set_transform(Vector2.ZERO)
	hint_bar([[&"ok", "Depart"], [&"punch", "Difficulty"], [&"more", "Camera"], [&"back", "Change crew"]])
	var note := passport.note()
	if note:
		_shadowed(Look.strong, Vector2(size.x - 631, size.y - 46), note, 26, Look.SUN)
	elif clock < _camera_note:
		var tip := "Fixed angle from above" if Settings.lineup.camera else "Turn to look around"
		if crew.size() == 2:
			tip = "Splits when you move far apart" if Settings.lineup.camera else "Each of you controls a camera"
		var span := Look.strong.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,31).x
		_shadowed(Look.strong, Vector2(size.x - span - 68, size.y - 45), tip, 31, Look.SUN)
	else:
		var x := size.x - 288.0
		for entry: Array in [["left", 0], ["right", 45]]:
			ChapterPaper.icon(self, Vector2(x + entry[1], size.y - 55), entry[0], Look.CREAM, 34)
		_shadowed(Look.strong, Vector2(x + 87, size.y - 45), "Chapter", 29)


func _island(i: int) -> void:
	var chosen := i == chapter
	var k := _focus[i]
	var show := passport.unlocked(i)
	var centre: Vector2 = SeaChart.PORTS[i] + _offset
	var rise := Look.ease_back(clampf((clock - 0.05 * i) / 0.42, 0.0, 1.0))
	var scale := 0.84 + 0.16 * rise
	var lift := sin(clock * 1.8 + i * 2.27) * 4.6 + 21.0 * k - (1.0 - rise) * 65
	var s := (254.0 + 48.0 * k) * scale
	var mid := centre - Vector2(0, lift)
	SeaChart.harbour(self, centre, s * 0.41, k, show, clock)
	draw_set_transform(Vector2.ZERO)
	var tint := Color.WHITE if show else Color("98b2c4").lerp(Color("e4eeff"), k)
	studio.stamp(self, i, Rect2(mid - Vector2.ONE * s * 0.5, Vector2.ONE * s), tint)
	if chosen:
		for n in 3:
			var phase := (clock * 2.3 + n * 0.72)
			var pos := mid + Vector2([-0.45, 0.44, 0.39][n], [-0.21, -0.06, -0.32][n]) * s
			SeaChart.glint(self, pos, Color.WHITE, 10.5 + 5.1 * sin(phase))
	SeaChart.label(self, centre + Vector2(0, 108), i, passport, chosen)


func _installed() -> bool:
	var stop: Dictionary = Trail.STOPS[chapter]
	return ResourceLoader.exists(stop.scene) and ResourceLoader.exists(stop.rules)


func _header() -> void:
	var anchor := Vector2(270, 63)
	draw_centred(Look.title, anchor + Vector2(0, 9), "Adventure", 96, Look.INK, 23)
	draw_centred(Look.title, anchor, "Adventure", 96, Look.CREAM, 18)
	var plate := Rect2(59, 126, 358, 55)
	draw_style_box(Look.box(Color(Look.DEEP, 0.80), 28, 0), plate)
	ChapterPaper.icon(self, Vector2(96, 153), "star", Look.SUN, 36)
	draw_centred(Look.title, Vector2(174, 154), "%d / %d" % [passport.stars(), Trail.STOPS.size() * 3], 32, Look.CREAM)
	draw_line(Vector2(232, 137), Vector2(232, 168), Color(Color.WHITE, 0.38), 3)
	ChapterPaper.icon(self, Vector2(266, 153), "hard", Color("ff8072"), 36)
	draw_centred(Look.title, Vector2(344, 154), "%d / %d" % [passport.clears(true), Trail.STOPS.size()], 32, Look.CREAM)
	if passport.cleared(Trail.PARTY):
		draw_style_box(Look.box(Look.DEEP,34,0),Rect2(PHOTO.position+Vector2.DOWN*6.,PHOTO.size))
		draw_style_box(Look.box(Look.SUN,34,5),PHOTO)
		Glyphs.draw_key(self,Vector2(135,244),"View" if players.latest.is_pad() else "C",40)
		draw_centred(Look.title,Vector2(280,244),"Party photos",34)


func _card() -> void:
	var item: Dictionary = Trail.STOPS[chapter]
	var w := CARD.size.x
	var x := w * 0.5
	var colour := Color(item.hue)
	draw_card(Rect2(Vector2.ZERO, CARD.size))
	var top := Rect2(21, 21, w - 42, 70)
	draw_style_box(Look.box(colour.lerp(Look.FOAM, 0.38), 23, 0), top)
	ChapterPaper.icon(self, Vector2(69, 55), "left", Look.INK, 44)
	ChapterPaper.icon(self, Vector2(w - 69, 55), "right", Look.INK, 44)
	draw_centred(Look.title, Vector2(x, 54), "CHAPTER   %02d  /  %02d" % [chapter + 1, Trail.STOPS.size()], 31)
	ChapterPaper.fit(self, Vector2(x, 143), item.title, w - 62, 57)
	var hook: String = ("Hard   •   " + item.twist) if hard else item.story
	if not passport.unlocked(chapter):
		hook = item.get("teaser",item.story)
	ChapterPaper.wrap(self, Rect2(45, 182, w - 90, 72), hook, 27, ChapterPaper.TOMATO if hard else ChapterPaper.PENCIL, Look.strong if hard else Look.body)
	var job: String = item.job
	if _blocked > 0.0:
		job = "Clear this chapter on Normal to unlock Hard." if _locked_hard else "Clear chapter %d to set off for %s." % [chapter, item.short]
		if not _locked_hard and passport.unlocked(chapter) and not _installed():
			job = "This copy is missing the chapter files."
	ChapterPaper.wrap(self, Rect2(39, 257, w - 78, 80), job, 31, ChapterPaper.TOMATO if _blocked > 0.0 else Look.INK)
	ChapterPaper.stitch(self, Vector2(41, 350), w - 82)
	ChapterPaper.left(self, Vector2(49, 383), "OPTIONAL STARS", 342, 25, ChapterPaper.PENCIL)
	var seconds := Trail.duration(chapter, hard, crew.size())
	ChapterPaper.icon(self, Vector2(w - 151, 383), "time", ChapterPaper.PENCIL, 28)
	draw_centred(Look.strong, Vector2(w - 91, 383), "%d:%02d" % [seconds / 60, seconds % 60], 26, ChapterPaper.PENCIL)
	for n in 3:
		ChapterPaper.task(self, Vector2(50, 431 + n * 49), 578, item.stars[n], bool(int(passport.pages[chapter].stars) & (1 << n)))
	var got := passport.cleared(chapter)
	var gift := Rect2(42, 571, w - 84, 58)
	draw_style_box(Look.box(colour.lerp(Look.CREAM, 0.71), 21, 0), gift)
	ChapterPaper.icon(self, Vector2(81, 599), "check" if got else "gift", ChapterPaper.MINT if got else Look.INK, 36)
	ChapterPaper.left(self, Vector2(116, 600), ("In closet   •   " if got else "Win   •   ") + item.reward, w - 170, 28, Look.INK, Look.title)
	if not crew.is_empty():
		var value := passport.best(chapter, hard, crew.size())
		var line := "Solo" if crew.size() == 1 else "Co-op"
		line += "   •   " + ("Hard" if hard else "Normal")
		line += (" best   " + Trail.result_text(chapter, value)) if value else "   •   No record yet"
		ChapterPaper.fit(self, Vector2(x, 654), line, w - 80, 25, ChapterPaper.PENCIL, Look.strong)
	ChapterPaper.pill(self, HARD, &"punch", "Hard" if hard else "Normal", hard)
	var view := "Shared" if Settings.lineup.camera else ("Split" if crew.size() == 2 else "Follow")
	ChapterPaper.pill(self, CAMERA, &"more", view, false)
