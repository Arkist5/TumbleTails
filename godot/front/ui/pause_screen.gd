class_name PauseScreen
extends Screen
## Time out. The person who paused steers it, and their controls are written beside it.

const WIDE := 500.0
## The other one may still be hammering kick. For this long only whoever paused is heard.
const DEAF := 0.8

var who: Device
var game: Match
var plan_open := false
var returning := false
var _map := CastlePlan.new()

var _camera: Chunky


func _ready() -> void:
	for entry: Array in [
		["Resume", Chunky.Style.GOLD, "play", &"resume", 104, 50],
		["Start over", Chunky.Style.TEAL, "again", &"restart", 88, 40],
		["Settings", Chunky.Style.CREAM, "gear", &"settings", 88, 40],
		["Camera", Chunky.Style.CREAM, "eye", &"camera", 88, 40],
		["New animals", Chunky.Style.CREAM, "paw", &"lineup", 88, 40],
		["Home", Chunky.Style.CREAM, "home", &"home", 88, 40],
	]:
		var button := Chunky.new(entry[0], entry[1], Vector2(WIDE, entry[4]), entry[2], entry[5])
		button.pressed.connect(func() -> void:
			sound.ui("ok", 0.6)
			leave.emit(&"chart" if entry[3] == &"lineup" and game and game.mode is Expedition else entry[3]))
		add_stop(button)
		if entry[3] == &"camera":
			_camera = button


func open() -> void:
	var journey := is_instance_valid(game) and game.mode is Expedition
	if not returning:
		at = 0
		plan_open = journey
	returning = false
	var chooser := stops[4] as Chunky
	chooser.text = "Chapter map" if journey else "New animals"
	chooser.icon = "compass" if journey else "paw"
	# Only where people have a camera to set.
	_camera.visible = MovesCard.camera
	super()


func press(action: StringName, device: Device) -> void:
	if clock < DEAF and who and device != who and action in [&"ok", &"back", &"pause", &"more", &"alt"]:
		return
	if action == &"alt":
		sound.ui("ok",.52)
		leave.emit(&"guide")
		return
	if action == &"more" and _has_map():
		_flip()
		return
	super(action, device)


func _has_map() -> bool:
	return is_instance_valid(game) and (game.mode is Expedition or game.mode is CastleMode and (game.mode as CastleMode).storm != null)


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _has_map() and _other().has_point(make_input_local(event).position):
		get_viewport().set_input_as_handled()
		_flip()
	elif _book().has_point(make_input_local(event).position):
		get_viewport().set_input_as_handled()
		press(&"alt",who)


func _book() -> Rect2:
	return Rect2(size.x-397,size.y-98,319,76)


func _flip() -> void:
	plan_open = not plan_open
	sound.ui("toggle", 0.58, 1.06 if plan_open else 0.95)
	queue_redraw()


func back(_device: Device) -> void:
	sound.ui("back", 0.6)
	leave.emit(&"resume")


func _process(delta: float) -> void:
	super(delta)
	var card := _card()
	var y := card.position.y + 128
	for index in stops.size():
		if not stops[index].visible:
			continue
		stops[index].position = Vector2(card.position.x + 50, y)
		y += stops[index].size.y + 18
	queue_redraw()


func _card() -> Rect2:
	var tall := 800.0 if _camera.visible else 694.0
	var t := Look.ease_back(clampf(clock / 0.26, 0.0, 1.0))
	var left := size.x * 0.5 - (772.0 if _has_map() else 640.0)
	return Rect2(Vector2(left, (size.y - tall) * 0.5 + (1.0 - t) * 240.0), Vector2(WIDE + 100, tall))


func _other() -> Rect2:
	var left := _card()
	var height := 800.0 if plan_open else left.size.y
	return Rect2(left.end.x + 44, left.get_center().y - height * 0.5, 900.0 if _has_map() else 596.0, height)


func _draw() -> void:
	var card := _card()
	draw_card(card)
	draw_centred(Look.title, Vector2(card.get_center().x, card.position.y + 68), "Time out!", 68)
	var device := who if who else players.latest
	var seat := players.seat_of(device)
	var hints := [[&"back", "Back to the fight"]]
	var chapter := is_instance_valid(game) and game.mode is Expedition
	var title := "Objectives" if chapter else "Map & rules"
	if _has_map():
		hints.append([&"more", "Controls" if plan_open else title])
	if plan_open and _has_map():
		if chapter:
			TravelNotes.draw(self, _other(), device, game.mode as Expedition)
		else:
			_map.draw(self, _other(), device, game.mode as CastleMode)
	else:
		MovesCard.draw(self, _other(), device, "Player %d" % (seat + 1) if seat >= 0 else "Buttons", Look.PEOPLE[seat] if seat >= 0 else Look.INK)
		if _has_map():
			var label := Vector2(_other().end.x - 141, _other().position.y + 47)
			draw_style_box(Look.box(Look.SUN_TOP, 22, 3), Rect2(label - Vector2(111, 26), Vector2(222, 52)))
			Glyphs.draw_for(self, label - Vector2(78, 0), device, &"more", 36)
			draw_centred(Look.title, label + Vector2(19, 0), title, 27)
	hint_bar(hints)
	var book := _book()
	draw_style_box(Look.box(Look.TEAL_TOP,32,5),book)
	Glyphs.draw_for(self,book.get_center()-Vector2(108,1),device,&"alt",45)
	draw_centred(Look.title,book.get_center()+Vector2(30,0),"How to play",34)
