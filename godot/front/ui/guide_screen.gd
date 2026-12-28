class_name GuideScreen
extends Screen
## Open to the buttons from Home and to the current game from Time Out.
## The book can play its tiny silent films over an entirely paused fight.

const Book = preload("res://front/ui/guide/handbook.gd")
const Film = preload("res://front/ui/guide/lesson_film.gd")
const Paper = preload("res://front/ui/guide/guide_paper.gd")

var from_pause := false
var passport: Passport
var cover: Wipe
var tab := Book.Tab.CONTROLS
var topics: Array[int] = [0,0,0,0,0]
var film := Film.new()
var paper := Paper.new()
var visit := .0
var show_stars := false
var _last_cap := ""
var _last_point := Vector2.INF


func _ready() -> void:
	add_child(film)


func prepare(game: Match) -> void:
	show_stars = false
	topics.fill(0)
	tab = Book.Tab.CONTROLS
	if not game:
		return
	if game.mode is Expedition:
		tab = Book.Tab.TRIP
		topics[tab] = (game.mode as Expedition).chapter+1
	else:
		tab = Book.Tab.GAMES
		for i in Book.GAMES.size():
			if Book.GAMES[i][0]==game.setup.mode:
				topics[tab] = i
				break


func open() -> void:
	super()
	_last_point = Vector2.INF
	_update()


func close() -> void:
	film.choose(-1)
	paper.buttons.clear()
	super()


func lesson() -> int:
	return topics[tab] if tab==Book.Tab.MOVES else -1


func can_see_stars() -> bool:
	return tab==Book.Tab.TRIP and topics[tab]>0 and passport and passport.unlocked(topics[tab]-1)


func _update() -> void:
	visit = .0
	topics[tab] = mini(topics[tab],maxi(0,Book.topic_count(tab,passport)-1))
	var take := lesson()
	film.choose(take if take<Book.TECHNIQUES.size() else -1)
	queue_redraw()


func select(next: int, index := -1) -> void:
	var old := tab
	var before := topics[tab]
	tab = posmod(next,Book.TABS.size()) as Book.Tab
	if index>=0: topics[tab] = index
	if tab==old and topics[tab]==before:
		return
	if not can_see_stars():
		show_stars = false
	sound.ui("move",.52,1.04 if tab!=old else .96)
	_update()


func press(action: StringName, device: Device) -> void:
	if not visible or cover and cover.busy:
		return
	match action:
		&"back", &"pause": back(device)
		&"alt":
			if not from_pause:
				sound.ui("ok",.6)
				leave.emit(&"practice")
		&"left", &"prev": select(tab-1)
		&"right", &"next": select(tab+1)
		&"up", &"down":
			var count := Book.topic_count(tab,passport)
			if count: select(tab,posmod(topics[tab]+(1 if action==&"down" else -1),count))
		&"ok":
			if film.visible:
				film.toggle()
				sound.ui("move",.42,.8 if film.paused else 1.1)
			elif can_see_stars():
				show_stars = not show_stars
				sound.ui("toggle",.51,1.04 if show_stars else .93)
				queue_redraw()
			else:
				select(tab+1)


func back(_device: Device) -> void:
	sound.ui("back",.6)
	leave.emit(&"pause" if from_pause else &"home")


func _input(event: InputEvent) -> void:
	if not visible or cover and cover.busy or not event is InputEventMouseButton or not event.pressed:
		return
	var event_pos: Vector2 = make_input_local(event).position-_offset()
	var key: StringName = &""
	match event.button_index:
		MOUSE_BUTTON_RIGHT: key = &"back"
		MOUSE_BUTTON_WHEEL_UP: key = &"up" if tab and event_pos.y>221 else &"prev"
		MOUSE_BUTTON_WHEEL_DOWN: key = &"down" if tab and event_pos.y>221 else &"next"
		MOUSE_BUTTON_LEFT:
			for button in paper.buttons:
				if not button[0].has_point(event_pos):
					continue
				if button[1]==&"page":
					select(button[2])
				elif button[1]==&"item":
					select(tab,button[2])
				else:
					key = button[1]
				break
		_: return
	get_viewport().set_input_as_handled()
	if key: press(key,players.latest)


func _origin() -> Vector2:
	return (size-Vector2(1920,1080))*.5


func _offset() -> Vector2:
	return _origin()+Vector2(.0,126.*(1.-Look.ease_back(clampf(clock/.275,.0,1.))))


func _process(delta: float) -> void:
	super(delta)
	visit += Tempo.real(delta)
	var at_mouse := get_local_mouse_position()-_origin()
	var cap := "%d/%d"%[players.latest.kind,players.latest.index]
	if clock < .5 or visit < .3 or film.index>=0 or _last_cap!=cap or at_mouse!=_last_point:
		_last_cap = cap
		_last_point = at_mouse
		queue_redraw()


func _draw() -> void:
	var shift := _offset()
	draw_set_transform(shift)
	paper.draw(self,tab,topics[tab],passport,from_pause,film,visit,shift)
	draw_set_transform(Vector2.ZERO)
