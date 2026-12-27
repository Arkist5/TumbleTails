extends Screen
## Return to the party with any unlocked outfit. No match or result is
## synthesized, so the visit can't earn points or overwrite the passport.

const Paper = preload("res://adventure/chart/stationery.gd")
const PrintShop = preload("res://adventure/chart/print_shop.gd")
const LAYOUT := Rect2(90,938,1740,91)
const BUTTONS := [&"back",&"punch",&"more",&"ok"]
const WORDS := ["Map","Pose","Wish","Save photo"]
const X := [652.,854.,1062.,1294.]

var stage: Stage
var press_room := PrintShop.new()
var cover: Node
var style := 0
var _gold := false
var _capturing := false
var _flash := .0
var _message := ""
var _until := .0
var _print := ""
var _next := .0
var _shutter := .0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func invite(crew: Array[int], all_done: bool) -> void:
	_gold = all_done
	var outfits: Array[Dictionary] = []
	for i in crew.size():
		outfits.append(Closet.outfit(i))
	stage.enter()
	stage.cut_to(&"photo")
	stage.show_birthday(crew,outfits,_gold,sound,true)
	style = 3 if _gold else 0


func open() -> void:
	super()
	_flash = .0
	_next = .0
	_message = ""
	_capturing = false
	_shutter = .0
	queue_redraw()


func close() -> void:
	super()
	stage.clear_birthday()


func _exit_tree() -> void:
	press_room.collect()


func press(action: StringName, device: Device) -> void:
	if not visible or cover.busy or _capturing or clock<.22:
		return
	var seat := clampi(players.seat_of(device),0,stage.feast.poses.size()-1)
	match action:
		&"back", &"pause":
			sound.ui("back",.57)
			leave.emit(&"chart")
		&"left",&"prev":
			_turn(-1)
		&"right",&"next":
			_turn(1)
		&"alt":
			_pose(seat)
		&"more":
			_wish(seat)
		&"ok":
			_snap()
		&"album":
			if _print and OS.shell_show_in_file_manager(_print) != OK:
				_say("Couldn’t open the photo folder")


func _gui_input(event: InputEvent) -> void:
	if not visible or cover.busy or _capturing or clock<.22 or not event is InputEventMouseButton or not event.pressed:
		return
	var p: Vector2 = event.position-(size-Paper.SIZE)*.5
	if event.button_index==MOUSE_BUTTON_RIGHT:
		press(&"back",players.latest)
	elif event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		_turn(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if LAYOUT.has_point(p):
			if p.x<549:
				_turn(-1 if p.x<324 else 1)
			elif p.x<750:
				press(&"back",players.latest)
			elif p.x<958:
				_pose(0)
			elif p.x<1158:
				_wish(0)
			elif p.x<1450:
				_snap()
			else:
				press(&"album",players.latest)
		elif Rect2(Vector2.ZERO,Paper.SIZE).has_point(p):
			_pose(1 if stage.feast.poses.size()>1 and p.x>960 else 0)
	accept_event()


func _turn(dir: int) -> void:
	style = posmod(style+dir,4 if _gold else 3)
	_message = ""
	sound.ui("move",.48,.98+.035*style)


func _wish(seat: int) -> void:
	if stage.feast.ready_to_blow():
		stage.feast.wish(seat)
	else:
		_say("The candles are coming back…",.92)


func _pose(seat: int) -> void:
	if stage.feast.pose(seat):
		sound.ui("toggle",.38,1.0+.084*seat)


func _snap() -> void:
	if press_room.pending() or clock<_next or _capturing:
		return
	if DisplayServer.get_name()=="headless":
		_say("No camera on this display")
		return
	_next = clock+.54
	_capturing = true
	queue_redraw()
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not visible or not _capturing:
		return
	_capturing = false
	var picture := get_viewport().get_texture().get_image()
	if not press_room.start(picture):
		_say(press_room.why)
		return
	_message = ""
	_flash = .21
	_shutter = .3
	sound.ui("shutter",.71)


func _say(text: String, seconds := 2.65) -> void:
	_message = text
	_until = clock+seconds


func _pending_work() -> bool:
	return press_room.pending()


func _process(delta: float) -> void:
	if press_room.ready():
		press_room.collect()
		if press_room.path:
			_print = press_room.path
			_say("Photo saved!",1.58)
		else:
			_say(press_room.why)
	if not visible:
		_update_activity()
		return
	super(delta)
	_flash = maxf(.0,_flash-Tempo.real(delta))
	_shutter = maxf(.0,_shutter-Tempo.real(delta))
	queue_redraw()


func _draw() -> void:
	if not visible or not stage.feast:
		return
	var top := (size-Paper.SIZE)*.5
	# Matte outside the exact area that will go in the photo.
	if top.x>0:
		draw_rect(Rect2(0,0,top.x,size.y),Look.DEEP)
		draw_rect(Rect2(size.x-top.x,0,top.x,size.y),Look.DEEP)
	if top.y>0:
		draw_rect(Rect2(0,0,size.x,top.y),Look.DEEP)
		draw_rect(Rect2(0,size.y-top.y,size.x,top.y),Look.DEEP)
	Paper.draw(self,top,style,_gold)
	if _capturing:
		return
	draw_set_transform(top)
	_controls()
	if _flash>.0:
		draw_rect(Rect2(Vector2.ZERO,Paper.SIZE),Color(1.,.95,.82,.35*pow(_flash/.21,2.)))
	draw_set_transform(Vector2.ZERO)


func _controls() -> void:
	var device := players.latest
	var y := LAYOUT.get_center().y
	draw_style_box(Look.box(Color(Look.DEEP,.93),46,3.,Color(Look.CREAM,.96)),LAYOUT)
	ChapterPaper.icon(self,Vector2(155,y),"left",Look.SUN,41)
	ChapterPaper.icon(self,Vector2(496,y),"right",Look.SUN,41)
	draw_centred(Look.title,Vector2(325,y),Paper.NAMES[style],36,Look.CREAM)
	draw_line(Vector2(542,y-25),Vector2(542,y+25),Color(Color.WHITE,.47),3.)
	for i in 4:
		var label: String = WORDS[i]
		if i==3 and press_room.pending():
			label = "Saving…"
		var width := Look.strong.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
		var cap := Glyphs.width(device.cap(BUTTONS[i]),44.)
		var spot := Vector2(X[i],y)
		if i==3:
			var fill := Look.CREAM if _shutter>.0 else Look.SUN
			draw_style_box(Look.box(fill,33,0),Rect2(spot-Vector2(136,33),Vector2(272,66)))
		Glyphs.draw_for(self,spot-Vector2((width+14.)*.5,0),device,BUTTONS[i],44.)
		draw_centred(Look.strong,spot+Vector2((cap+14.)*.5,0),label,30,Look.INK if i==3 else Look.CREAM)
	if _print:
		Glyphs.draw_key(self,Vector2(1512,y),"View" if device.is_pad() else "C",38)
		draw_centred(Look.strong,Vector2(1666,y),"Open folder",29,Look.CREAM)
	else:
		var note := "15 stars   •   5 Hard" if _gold else "Party photos"
		draw_centred(Look.title,Vector2(1621,y),note,31,Look.SUN if _gold else Look.CREAM)
	if _message and clock<_until:
		var wide := Look.strong.get_string_size(_message,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x + 85.
		var spot := Vector2(960,874)
		draw_style_box(Look.box(Look.CREAM,35,4),Rect2(spot-Vector2(wide*.5,34),Vector2(wide,68)))
		draw_centred(Look.strong,spot,_message,30)
