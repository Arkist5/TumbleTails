class_name TrophyRoom
extends Screen
## Inspect each sculpture on a lit turntable. On the other page the two
## players can look through their recent duels and lifetime team record.

const PER_PAGE := 6
const CASE := Rect2(850, 160, 984, 798)
const CELL := Vector2(224, 221)
const RIVALS := ["Bot", "P1", "P2"]
const MONTHS := ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var honours: Honours
var rivalry := false
var page := 0
var studio: PrizeStand
var _art: Texture2D
var _new: Array[String] = []
var _tab := Chunky.new("Rivalry", Chunky.Style.TEAL, Vector2(292, 88), "bonk", 40)
var _home := Chunky.new("Home", Chunky.Style.CREAM, Vector2(224, 88), "back", 38)
var _next := Chunky.new("", Chunky.Style.GOLD, Vector2(92, 78), "right", 36)
var _prev := Chunky.new("", Chunky.Style.GOLD, Vector2(92, 78), "left", 36)
var _lining := ColorRect.new()
var _drag := false
var _distance := 0.0
var _point := Vector2.INF


func _ready() -> void:
	_lining.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lining.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lining.z_index = -1
	_lining.material = ShaderMaterial.new()
	_lining.material.shader = load("res://front/honours/felt.gdshader")
	add_child(_lining)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for button: Chunky in [_home, _tab, _prev, _next]:
		add_child(button)
		button.mouse_entered.connect(button.nudge)
	_home.pressed.connect(func() -> void: back(null))
	_tab.pressed.connect(_flip)
	_prev.pressed.connect(func() -> void: _turn_page(-1))
	_next.pressed.connect(func() -> void: _turn_page(1))


func open() -> void:
	var prior := at
	super()
	_new = honours.fresh.duplicate()
	_art = atlas()
	if not studio:
		studio = PrizeStand.new()
		add_child(studio)
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_drag = false
	_point = get_local_mouse_position()
	rivalry = false
	page = 0
	at = Honours.index_of(_new[0]) if _new else prior
	_display()
	honours.seen()
	_layout()


func close() -> void:
	_drag = false
	if studio:
		studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	super()


static func atlas() -> Texture2D:
	return load("res://front/honours/prizes.png")


static func cell(index: int) -> Rect2:
	return Rect2(index % 4 * 256, index / 4 * 256, 256, 256)


func back(_device: Device) -> void:
	sound.ui("back", 0.6)
	leave.emit(&"home")


func _display() -> void:
	_tab.text = "Collection" if rivalry else "Rivalry"
	_tab.icon = "trophy" if rivalry else "bonk"
	var id: String = Honours.PRIZES[at].id
	if rivalry:
		id = "double" if honours.played() == 0 and honours.together > 0 else "rivalry"
	studio.choose(id)


func _select(index: int) -> void:
	if at == index:
		return
	at = index
	_display()
	sound.ui("move", 0.43, 1.04 if honours.earned(Honours.PRIZES[at].id) else 0.96)


func _flip() -> void:
	_drag = false
	rivalry = not rivalry
	_point = get_local_mouse_position()
	_display()
	_layout()
	sound.ui("ok", 0.6)


func _pages() -> int:
	return maxi(1, ceili(honours.recent.size() / float(PER_PAGE)))


func _turn_page(side: int) -> void:
	var to := clampi(page + side, 0, _pages() - 1)
	if page != to:
		page = to
		_layout()
		sound.ui("move", 0.45)


func _spin() -> void:
	studio.spin()
	sound.mixer.play("whiff", 0.48, &"ui", Vector3.INF, 1.2)


func press(action: StringName, device: Device) -> void:
	if action in [&"back", &"pause"]:
		back(device)
	elif action == &"more":
		_flip()
	elif action == &"ok":
		_spin()
	elif rivalry:
		if action in [&"prev", &"left", &"up"]:
			_turn_page(-1)
		elif action in [&"next", &"right", &"down"]:
			_turn_page(1)
	else:
		match action:
			&"left": _select(at - 1 if at % 4 else at + 3)
			&"right": _select(at + 1 if at % 4 < 3 else at - 3)
			&"up": _select(posmod(at - 4, Honours.PRIZES.size()))
			&"down": _select(posmod(at + 4, Honours.PRIZES.size()))
			&"prev": _select(posmod(at - 1, Honours.PRIZES.size()))
			&"next": _select(posmod(at + 1, Honours.PRIZES.size()))


func _gui_input(event: InputEvent) -> void:
	if not visible or not studio or not event is InputEventMouse:
		return
	var pos := (event as InputEventMouse).position
	var local := pos - _origin()
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if not rivalry:
					for index in Honours.PRIZES.size():
						if _box(index).has_point(local):
							if at == index:
								_spin()
							else:
								_select(index)
							return
				if _turntable().has_point(local):
					_drag = true
					_distance = 0
					_point = pos
			elif _drag:
				_drag = false
				if _distance < 5.0:
					_spin()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			press(&"prev" if event.button_index == MOUSE_BUTTON_WHEEL_UP else &"next", null)
	elif event is InputEventMouseMotion:
		if _drag:
			var travel := pos.x - _point.x
			_point = pos
			_distance += absf(travel)
			studio.drag(travel / 125.0)
		elif not rivalry and pos.distance_to(_point) >= 3.0:
			_point = pos
			for index in Honours.PRIZES.size():
				if _box(index).has_point(local):
					_select(index)
					break


func _origin() -> Vector2:
	return (size - Vector2(1920, 1080)) * 0.5


func _box(index: int) -> Rect2:
	return Rect2(CASE.position + Vector2(44, 91) + Vector2(index % 4, index / 4) * CELL, CELL)


func _turntable() -> Rect2:
	return Rect2(183, 107, 550, 550) if rivalry else Rect2(139, 110, 638, 638)


func _layout() -> void:
	(_lining.material as ShaderMaterial).set_shader_parameter(&"extent", size)
	_home.position = _origin() + Vector2(76, 40)
	_tab.position = _origin() + Vector2(CASE.end.x - _tab.size.x, 40)
	_next.position = _origin() + Vector2(CASE.end.x - 134, CASE.end.y - 106)
	_prev.position = _origin() + Vector2(CASE.position.x + 42, CASE.end.y - 106)
	_next.visible = rivalry and page + 1 < _pages()
	_prev.visible = rivalry and page > 0


func _process(delta: float) -> void:
	if not visible:
		return
	super(delta)
	if not studio:
		return
	studio.turn(minf(Tempo.real(delta), 0.05), players.latest.look.x)
	_layout()
	queue_redraw()


func _draw() -> void:
	if not studio:
		return
	draw_set_transform(_origin())
	draw_centred(Look.title, Vector2(960, 80), "Rivalry" if rivalry else "Trophy room", 84, Look.CREAM, 20, Look.DEEP)
	_showpiece()
	_case()
	if rivalry:
		_records()
	else:
		_prizes()
	draw_set_transform(Vector2.ZERO)
	var hints := [[&"ok", "Spin"], [&"more", "Collection" if rivalry else "Rivalry"], [&"back", "Home"]]
	hint_bar(hints)
	var caption := "Left and right for older matches" if rivalry and _pages() > 1 else ""
	if honours.file.read_only or honours.file.write_failed:
		caption = "Can’t save this record. Your previous file is safe."
	elif honours.file.recovered:
		caption = "Recovered your last good record."
	if caption:
		var width := Look.strong.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		_shadowed(Look.strong, Vector2(size.x - 86 - width, size.y - 45), caption, 28, Look.CREAM)


func _showpiece() -> void:
	var stage := _turntable()
	var middle := stage.get_center()
	var prize: Dictionary = Honours.PRIZES[at]
	var yours := honours.earned(prize.id)
	# Glitter stays outside the silhouette, including in the rotation.
	for index in 19:
		var phase := index * 7.84 + clock * 1.9
		var pulse := pow(maxf(0, sin(phase)), 2)
		var gleam := Vector2.from_angle(index * TAU / 19.0 + 0.18)
		var at_star := middle + gleam * stage.size.x * (0.45 + 0.087 * cos(index * 7.5))
		var h := 2.0 + 9.0 * pulse
		var shine := Color(Look.SUN_TOP if index % 3 else Color.WHITE, 0.29 + 0.7 * pulse)
		var points := PackedVector2Array()
		for k in 8:
			points.append(at_star + Vector2.from_angle(k * TAU / 8) * (h if not k % 2 else h * 0.34))
		draw_colored_polygon(points, shine)
	draw_texture_rect(studio.get_texture(), stage, false)
	if rivalry:
		_together()
		return
	draw_centred(Look.title, Vector2(middle.x, 782), prize.title, 65, Look.SUN_TOP if yours else Look.CREAM, 15)
	var font_size := 32
	while Look.strong.get_string_size(prize.how, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 738.0:
		font_size -= 1
	draw_centred(Look.strong, Vector2(middle.x, 845), prize.how, font_size, Color.WHITE)
	var status := honours.progress(prize.id) if not yours else "Earned"
	var tag := Rect2(middle.x - 138, 892, 276, 62)
	draw_style_box(Look.box(Look.SUN if yours else Look.DEEP, 32, 3, Look.SUN_TOP if yours else Color("6888a9")), tag)
	var center := tag.get_center()
	var colour := Look.INK if yours else Color("d0e1fa")
	_icon("check" if yours else "lock", center + Vector2(-101, -1), 32.0, colour)
	draw_centred(Look.strong, center + Vector2(15, -1), status, 28, colour)


func _case() -> void:
	var shell := CASE
	draw_style_box(Look.box(Color("091631"), 56, 0), Rect2(shell.position + Vector2(0, 14), shell.size).grow(5))
	draw_style_box(Look.box(Color("ac652b"), 54, 6, Look.DEEP), shell.grow(4))
	draw_style_box(Look.box(Color("ffda84"), 50, 4, Color("fff3c9")), shell)
	draw_style_box(Look.box(Color("88532e"), 42, 3, Color("db913b")), shell.grow(-11))
	draw_style_box(Look.box(Color("152d53"), 37, 6, Color("0c1c39")), shell.grow(-21))
	for x in [shell.position.x + 34, shell.end.x - 34]:
		for y in [shell.position.y + 34, shell.end.y - 34]:
			draw_circle(Vector2(x, y), 11.0, Color("714326"), true, -1, true)
			draw_circle(Vector2(x, y - 2), 8.5, Color("f6b742"), true, -1, true)
			draw_circle(Vector2(x - 2, y - 5), 3.5, Color("fff6d9"), true, -1, true)


func _prizes() -> void:
	var n := honours.count()
	draw_centred(Look.title, CASE.position + Vector2(243, 60), "%d of %d earned" % [n, Honours.PRIZES.size()], 38, Look.CREAM)
	for i in Honours.PRIZES.size():
		var mark := Rect2(CASE.position + Vector2(450 + 39 * i, 52), Vector2(31, 18))
		draw_style_box(Look.box(Look.SUN if i < n else Color("36517b"), 8, 0), mark)
	for row in 3:
		var y := _box(row * 4).end.y - 12.0
		draw_rect(Rect2(CASE.position.x + 29, y - 8, CASE.size.x - 58, 19), Color("0c1e40"))
		draw_rect(Rect2(CASE.position.x + 29, y - 17, CASE.size.x - 58, 18), Color("654738"))
		draw_rect(Rect2(CASE.position.x + 29, y - 18, CASE.size.x - 58, 13), Color("be783b"))
		draw_rect(Rect2(CASE.position.x + 29, y - 19, CASE.size.x - 58, 6), Color("ffdf92"))
	for index in Honours.PRIZES.size():
		var prize: Dictionary = Honours.PRIZES[index]
		var spot := _box(index).grow(-10.0)
		spot.position.y -= 9.0
		var center := spot.get_center()
		var yours := honours.earned(prize.id)
		var selected := at == index
		var light := Color(prize.hue) if yours else Color("7ab1df")
		if selected:
			var glow := 3.0 + 2.2 * sin(clock * 4.2)
			draw_style_box(Look.box(Color(Look.SUN, 0.32), 40, 0), spot.grow(glow + 4.0))
			draw_style_box(Look.box(Color("29486a").lerp(light, 0.29), 35, 6, Look.SUN_TOP), spot)
		elif yours:
			draw_style_box(Look.box(Color(light, 0.09), 40, 0), spot.grow(-2))
		var square := 199.0 if selected else 181.0
		var region := Rect2(center - Vector2.ONE * square * 0.5 + Vector2(0, 6), Vector2.ONE * square)
		var tone := Color.WHITE if yours else Color(0.59, 0.74, 0.94, 0.7 if selected else 0.53)
		draw_texture_rect_region(_art, region, cell(index), tone)
		if not yours or prize.id in _new:
			var pin := spot.end - Vector2(30, 30)
			draw_circle(pin, 24.0, Look.DEEP, true, -1, true)
			draw_circle(pin, 20.0, Look.CORAL if yours else Color("335277"), true, -1, true)
			_icon("star" if yours else "lock", pin, 25, Look.CREAM)


func _icon(key: String, center: Vector2, side: float, color: Color) -> void:
	draw_texture_rect(Icons.get_icon(key, color), Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


func _together() -> void:
	draw_centred(Look.title, Vector2(458, 680), "Head to head", 52, Look.CREAM, 12)
	for i in 2:
		var side := Vector2(306 + i * 304, 753)
		var number: int = honours.p1 if i == 0 else honours.p2
		var width := maxf(236, 130 + str(number).length() * 29)
		var plate := Rect2(side - Vector2(width * 0.5, 40), Vector2(width, 80))
		draw_style_box(Look.box(Look.PEOPLE[i], 38, 5, Look.DEEP), plate)
		draw_centred(Look.title, Vector2(plate.position.x + 58, side.y - 2), "P%d" % (i + 1), 39, Color.WHITE, 8)
		draw_centred(Look.title, side + Vector2(37, -1), str(number), 56, Color.WHITE, 9)
	draw_centred(Look.title, Vector2(458, 754), "v", 46, Look.CREAM)
	var streak := "Play on opposite sides to start a streak."
	if honours.leader and honours.run >= 2:
		streak = "P%d has won %d in a row!" % [honours.leader, honours.run]
	elif honours.played():
		streak = RIVALS[honours.leader] + " won the last match." if honours.leader else "A bot won the last match."
	draw_centred(Look.strong, Vector2(458, 836), streak, 32, Look.SUN_TOP)
	var others := "Bots won %d of %d matches." % [honours.other, honours.played()]
	if honours.other == 0:
		others = "1 match played" if honours.played() == 1 else "%d matches played" % honours.played()
	if honours.played():
		draw_centred(Look.strong, Vector2(458, 879), others, 28, Color("bad1e4"))
	var both := "No team games yet"
	if honours.together:
		both = "Together    %d %s in %d" % [honours.joint, "win" if honours.joint == 1 else "wins", honours.together]
	draw_centred(Look.title, Vector2(458, 943), both, 39, Look.TEAL_TOP)


func _records() -> void:
	var center := CASE.get_center()
	draw_centred(Look.title, Vector2(center.x, CASE.position.y + 71), "Recent matches", 52, Look.CREAM)
	if not honours.recent:
		_icon("pad", center - Vector2(76, 86), 144, Look.PEOPLE[0])
		_icon("pad", center + Vector2(76, -86), 144, Look.PEOPLE[1])
		draw_centred(Look.title, center + Vector2(0, 45), "Ready for a grudge match?", 48, Look.SUN_TOP)
		draw_centred(Look.strong, center + Vector2(0, 116), "Play against each other to fill this page.", 34, Look.CREAM)
		draw_centred(Look.body, center + Vector2(0, 172), "When you team up, your wins count together.", 30, Color("cce3f7"))
		return
	for row in PER_PAGE:
		var index := page * PER_PAGE + row
		if index >= honours.recent.size():
			break
		var item := honours.recent[index]
		var mode := Modes.named(StringName(item.mode))
		var at_line := CASE.position + Vector2(52, 116 + row * 95)
		var rect := Rect2(at_line, Vector2(CASE.size.x - 104, 84))
		var y := rect.get_center().y
		var x := at_line.x
		var date := "%s %d" % [MONTHS[item.date / 100 % 100], item.date % 100]
		draw_style_box(Look.box(Color("203d65") if row % 2 == 0 else Color("1b355c"), 22, 0), rect)
		draw_centred(Look.strong, Vector2(x + 65, y), date, 26, Color("c3d8ed"))
		_icon(mode.icon, Vector2(x + 148, y), 38, Color(mode.hue))
		draw_string(Look.title, Vector2(x + 183, y + 10), mode.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Look.CREAM)
		for i in 2:
			var face := Vector2(x + 477 + 235 * i, y)
			draw_circle(face, 35, Look.PEOPLE[i], true, -1, true)
			draw_texture_rect(Portraits.of(item.a if i == 0 else item.b), Rect2(face - Vector2(32, 27), Vector2(64, 54)), false)
		draw_centred(Look.title, Vector2(x + 594, y), "%d – %d" % [item.left, item.right], 34, Color.WHITE)
		var side: int = item.win
		var tag := Rect2(x + 760, y - 25, 100, 50)
		draw_style_box(Look.box(Look.PEOPLE[side - 1] if side else Look.MUTED, 20, 3, Look.DEEP), tag)
		_icon("trophy", tag.get_center() - Vector2(25, 0), 28, Look.CREAM)
		draw_centred(Look.title, tag.get_center() + Vector2(15, -1), RIVALS[side], 26, Color.WHITE, 6)
	draw_centred(Look.strong, Vector2(center.x, CASE.end.y - 68), "%d – %d  of  %d" % [page * PER_PAGE + 1, mini((page + 1) * PER_PAGE, honours.recent.size()), honours.recent.size()], 32, Look.CREAM)
