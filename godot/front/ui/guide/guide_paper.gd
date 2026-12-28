extends RefCounted
## Typeset one spread in a fixed 1920 by 1080 safe area, even on a
## squarer display. All pointer targets are collected as we draw them.

const Book = preload("res://front/ui/guide/handbook.gd")
const Film = preload("res://front/ui/guide/lesson_film.gd")
const NAVY := Color("142a51")
const HINT := Color("e2f5ff")
const ICE := Color("e9f5f7")
const PAGES := [Color("9cdfff"),Color("ffd451"),Color("ff9d8a"),Color("6ee8c7"),Color("dabbff")]
const SHEET := Rect2(105,230,1710,709)
const INDEX := Rect2(105,230,482,709)
const LEAF := Rect2(612,230,1203,709)
const MOVIE := Rect2(656,371,704,396)

var buttons: Array[Array] = []
var _pad := Device.new(Device.Kind.PAD,0)
var _mouse := Vector2.INF
var _device: Device
var _on: Screen
var _tint := Color.WHITE


func draw(on: Screen,tab: int,item: int,passport: Passport,from_pause: bool,film: Film,visit: float,shift: Vector2) -> void:
	buttons.clear()
	_on = on
	_device = on.players.latest
	_mouse = on.get_local_mouse_position()-shift if Input.mouse_mode==Input.MOUSE_MODE_VISIBLE else Vector2.INF
	_tint = PAGES[tab]
	_top(tab,item,from_pause)
	if not tab:
		_buttons()
	else:
		_index(tab,item,passport)
		on.draw_card(LEAF)
		if tab==Book.Tab.MOVES and item<Book.TECHNIQUES.size():
			_lesson(item,film,shift)
		elif on.show_stars and on.can_see_stars():
			_story(Book.stars(item-1,passport),visit)
		else:
			_story(Book.entry(tab,item,passport),visit)
	_bottom(tab,from_pause,film)
	_on = null


func _top(tab: int,item: int,from_pause: bool) -> void:
	_icon("book",Vector2(156,67),71,Look.CREAM)
	_on.draw_string_outline(Look.title,Vector2(218,94),"How to play",HORIZONTAL_ALIGNMENT_LEFT,-1,82,22,Look.DEEP)
	_on.draw_string(Look.title,Vector2(218,94),"How to play",HORIZONTAL_ALIGNMENT_LEFT,-1,82,Look.CREAM)
	var button := Rect2(1400,24,410,88)
	var word := "Back to pause" if from_pause else "Practice ring"
	if tab==Book.Tab.MOVES and not from_pause:
		word = "Try this move" if item<Book.TECHNIQUES.size() else "Go sparring"
	var key := (&"back" if from_pause else &"alt")
	var label := _device.cap(key)
	var w := Glyphs.width(label,53)
	var accent := Look.TEAL_TOP if from_pause else Look.SUN
	var lit := button.has_point(_mouse)
	_on.draw_style_box(Look.box(NAVY,36,0),Rect2(button.position+Vector2(0,8),button.size))
	_on.draw_style_box(Look.box(accent.lightened(.18) if lit else accent,36,6),button)
	Glyphs.draw_for(_on,Vector2(button.position.x+34+w*.5,68),_device,key,53)
	_on.draw_centred(Look.title,button.get_center()+Vector2(w*.5+15,0),word,39)
	buttons.append([button,key])
	for i in Book.TABS.size():
		var selected := i==tab
		var rect := Rect2(107+i*344,136,328,73)
		if selected: rect = rect.grow(5)
		var centre := rect.get_center()
		var colour := Look.INK if selected else Look.FOAM
		var fill: Color = PAGES[i] if selected else (Color("36537e") if rect.has_point(_mouse) else NAVY)
		_on.draw_style_box(Look.box(fill,30,5,Look.INK if selected else Color("7891b5")),rect)
		var title: String = Book.TABS[i][0]
		var wide := _width(title,35,Look.title)
		_icon(Book.TABS[i][1],centre-Vector2(wide*.5+12,0),40,colour)
		_on.draw_centred(Look.title,centre+Vector2(26,0),title,35,colour)
		buttons.append([rect,&"page",i])


func _buttons() -> void:
	_on.draw_card(SHEET)
	var xs := [302.,646.,945.,1249.,1571.]
	var devices: Array[Device] = [_pad,_on.players.halves[0],_on.players.halves[1]]
	var focus := 0 if _device.is_pad() else _device.index+1
	var active: float = xs[focus+1]
	_on.draw_style_box(Look.box(ICE,23,0),Rect2(active-138,245,276,675))
	for i in 5:
		var title: String = ["Action","Controller","Left keys","Right keys","In a fight"][i]
		var c := Vector2(xs[i],279)
		if i==focus+1:
			_on.draw_style_box(Look.box(Look.TEAL_TOP,21,3),Rect2(c-Vector2(135,31),Vector2(270,62)))
		if i==4: c.x=1586
		_on.draw_centred(Look.title,c,title,34)
	_on.draw_dashed_line(Vector2(148,317),Vector2(1772,317),Color("98a9b8"),3.,9.)
	for i in Book.CONTROLS.size():
		var line: Array = Book.CONTROLS[i]
		var y := 346.+i*50.2
		if i%2:
			_on.draw_style_box(Look.box(Color("1427420d"),17,0),Rect2(127,y-23,1666,48))
		_text(Vector2(174,y+10),line[0],31)
		for d in 3:
			var device := devices[d]
			var cap := MovesCard._cap(device,line[1])
			var p := Vector2(xs[d+1],y-1.)
			if d==0:
				Glyphs.draw(_on,p,cap,39)
			else:
				Glyphs.draw_key(_on,p,cap,39)
		var letter := _fit(line[2],26,24,438.,Look.strong)
		_on.draw_centred(Look.strong,Vector2(1567,y),line[2],letter,Look.MUTED)


func _index(tab: int,item: int,passport: Passport) -> void:
	_on.draw_card(INDEX,NAVY)
	var count := Book.topic_count(tab,passport)
	var height := minf(93.,656./count)
	var top := INDEX.get_center().y-height*count*.5
	for i in count:
		var row := Rect2(INDEX.position.x+16,top+i*height+3,INDEX.size.x-32,height-6.)
		var centre := row.get_center()
		var info := Book.index_entry(tab,i,passport)
		var selected := i==item
		var ink := Look.INK if selected else (Color("a5b6d1") if info[1]=="lock" else Color.WHITE)
		if selected or row.has_point(_mouse):
			var fill := _tint if selected else Color("2b4873")
			_on.draw_style_box(Look.box(fill,24,0),row)
		if selected: _icon("right",centre+Vector2(189,0),34,ink)
		_icon(info[1],centre-Vector2(180.,0),39,ink if selected else _tint)
		var letters := _fit(info[0],33,29,307.,Look.title)
		_text(Vector2(row.position.x+83.,centre.y+letters*.35),info[0],letters,ink,Look.title)
		buttons.append([row,&"item",i])


func _story(entry: Array,visit: float) -> void:
	var heading: String = entry[0]
	var art: StringName = entry[1]
	var notes: Array = entry[3]
	var c := LEAF.get_center().x
	_on.draw_centred(Look.title,Vector2(c,301),heading,57)
	_centre_lines(Rect2(654,346,1117,79),entry[2],34,Look.MUTED)
	_rule(443)
	var badge := Vector2(815.,631.)
	var pulse := Look.ease_back(minf(visit/.241,1.))
	var radius := 147.+17.*pulse
	_on.draw_circle(badge,radius+6.,NAVY,true,-1.,true)
	_on.draw_circle(badge,radius,_tint,true,-1.,true)
	_on.draw_arc(badge,radius-11.,.0,TAU,104,Color(Look.CREAM,.86),4.,true)
	if art==&"lock":
		_icon("lock",badge,154,NAVY)
	else:
		var port := art in [&"bakery",&"express",&"bay",&"factory",&"throne",&"globe"]
		var texture := LevelStrip.picture("res://front/ui/ports/port_%s.png"%art) if port else StickerBook.picture(art)
		if texture:
			var half := Vector2.ONE*(radius+13.)
			_on.draw_texture_rect(texture,Rect2(badge-half,half*2.),false)
	for i in notes.size():
		var y := 509.+i*122.
		var mark := String(notes[i][0])
		var at := Vector2(1081.,y)
		if mark in ["won","open"]:
			var earned := mark=="won"
			_on.draw_circle(at,32.,Look.INK,true,-1.,true)
			_on.draw_circle(at,28.,Look.SUN if earned else Look.CREAM,true,-1.,true)
			_icon("star",at,39,Look.INK if earned else Color("b5c1ca"))
		elif mark.begins_with("icon:"):
			_icon(mark.trim_prefix("icon:"),at,49,NAVY)
		else:
			var cap := MovesCard._cap(_device,notes[i][0])
			var px := 47.
			while Glyphs.width(cap,px)>173 and px>31: px-=1.
			if _device.is_pad(): Glyphs.draw(_on,at,cap,px)
			else: Glyphs.draw_key(_on,at,cap,px)
		_centre_lines(Rect2(1177,y-52.,585,104),notes[i][1],31,Look.INK,false)
		if i<notes.size()-1:
			_on.draw_dashed_line(Vector2(1024,y+61),Vector2(1764,y+61),Color("b2c2ce"),2,7)
	_foot(entry[4])


func _lesson(number: int,film: Film,shift: Vector2) -> void:
	var move: Array = Book.TECHNIQUES[number]
	_on.draw_centred(Look.title,Vector2(1214,302),move[1],56)
	_on.draw_style_box(Look.box(NAVY,18,0),MOVIE.grow(10))
	film.position = MOVIE.position+shift
	buttons.append([MOVIE,&"ok"])
	var duration := maxi(1,film.length_frames())
	var f := film.frame()
	var c := Vector2(1587,393)
	var heading := "PAUSED" if film.paused else "HALF SPEED"
	_on.draw_style_box(Look.box(NAVY,26,0),Rect2(c-Vector2(146,27),Vector2(292,54)))
	_on.draw_centred(Look.title,c,heading,27,Look.SUN_TOP)
	_centre_lines(Rect2(1390,430,389,149),move[2],30,Look.INK)
	var spans := film.spans()
	for i in spans.size():
		var span: Array = spans[i]
		var active: bool = f>=span[1] and f<maxf(span[2],span[1]+8)
		_lamp(c.x,631.+94.*i,StringName(span[0]),film.action_name(i),active)
	if number==1:
		_lamp(c.x,725.,&"","Release",spans.size()>0 and f>=spans[0][2])
	var bar := Rect2(MOVIE.position.x,787,MOVIE.size.x,12)
	_on.draw_style_box(Look.box(Color("becbd6"),5.,0),bar)
	var position := clampf(f/float(duration),.0,1.)
	if position>.001:
		_on.draw_style_box(Look.box(NAVY,5.,0),Rect2(bar.position,Vector2(bar.size.x*position,12.)))
	_on.draw_circle(bar.position+Vector2(position*bar.size.x,6),10.,Look.CORAL,true,-1.,true)
	_foot(move[3])


func _lamp(c: float,y: float,key: StringName,label: String,lit: bool) -> void:
	var rect := Rect2(c-183,y-38,366,77)
	_on.draw_style_box(Look.box(Look.SUN if lit else ICE,28,3,NAVY if lit else Color("bbd4de")),rect)
	if key:
		Glyphs.draw_for(_on,Vector2(c-110,y-1),_device,key,47.)
	else:
		_icon("star",Vector2(c-110,y),43,NAVY)
	_on.draw_centred(Look.title,Vector2(c+39,y),label,33,NAVY)
	_on.draw_circle(Vector2(c+151,y),8.,Look.CORAL if lit else Color("adbdcb"),true,-1.,true)


func _rule(y: float) -> void:
	_on.draw_dashed_line(Vector2(655,y),Vector2(1771,y),Color("99afc0"),3,9)


func _foot(words: String) -> void:
	var line := Rect2(644,819,1139,94)
	_on.draw_style_box(Look.box(_tint.lerp(Look.CREAM,.49),27,0),line)
	_icon("star",Vector2(line.position.x+47,line.get_center().y),40)
	_centre_lines(Rect2(723,826,1034,80),words,30,Look.INK)


func _bottom(tab: int,from_pause: bool,film: Film) -> void:
	var entries := [[[&"prev",&"next"],"Page"]]
	if tab:
		entries.append([[], "Topic"])
	if film.visible:
		entries.append([[&"ok"],"Play" if film.paused else "Pause"])
	elif _on.can_see_stars():
		entries.append([[&"ok"],"Show tips" if _on.show_stars else "Show stars"])
	entries.append([[&"back"],"Return" if from_pause else "Back"])
	var x := 123.
	for item: Array in entries:
		var left := x
		var word: String = item[1]
		if item[0].is_empty():
			var cap := "D-pad" if _device.is_pad() else ("W S" if _device.index==0 else "Arrows")
			x += Glyphs.draw_key(_on,Vector2(x+Glyphs.width(cap,44)*.5,1016),cap,44)+9.
		for key: StringName in item[0]:
			var w := Glyphs.width(_device.cap(key),44.)
			Glyphs.draw_for(_on,Vector2(x+w*.5,1016),_device,key,44.)
			buttons.append([Rect2(x-5,982,w+10,70),key])
			x+=w+9.
		_on._shadowed(Look.strong,Vector2(x+6,1027),word,30)
		x+=_width(word,30)+53.
		var command: StringName = &"down" if item[0].is_empty() else item[0][-1]
		buttons.append([Rect2(left-10,981,x-left-28,72),command])
	var tip := ""
	if not tab: tip="Join in the line-up with A, Space or I."
	elif tab==Book.Tab.GAMES: tip="Choose Play on Home, then pick your animals."
	elif tab==Book.Tab.MOVES: tip="Practice is on the Home guide." if from_pause else "Practice won’t change your records."
	elif tab==Book.Tab.TRIP: tip="Your best solo and duo runs count separately."
	else: tip="Use the same player number to keep your streak."
	_on._shadowed(Look.strong,Vector2(1798-_width(tip,29),1026),tip,29,HINT)


func _icon(name: String,c: Vector2,w: float,colour := Look.INK) -> void:
	_on.draw_texture_rect(Icons.get_icon(name,colour),Rect2(c-Vector2.ONE*w*.5,Vector2.ONE*w),false)


func _width(words: String,font_size: int,font := Look.strong) -> float:
	return font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x


func _fit(words: String,largest: int,least: int,width: float,font := Look.strong) -> int:
	var letters := largest
	while letters>least and _width(words,letters,font)>width: letters-=1
	return letters


func _text(at: Vector2,words: String,font_size: int,color := Look.INK,font := Look.strong) -> void:
	_on.draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)


func _centre_lines(rect: Rect2,words: String,letters: int,color: Color,center := true) -> void:
	var lines := _lines(words,rect.size.x,letters)
	while letters>24 and lines.size()*(letters+7)>rect.size.y+3:
		letters-=1
		lines = _lines(words,rect.size.x,letters)
	var top := rect.get_center().y-(lines.size()-1)*(letters+7)*.5
	for i in lines.size():
		var y := top+i*(letters+7)
		if center: _on.draw_centred(Look.strong,Vector2(rect.get_center().x,y),lines[i],letters,color)
		else: _text(Vector2(rect.position.x,y+letters*.35),lines[i],letters,color)


func _lines(words: String,wide: float,letters: int) -> PackedStringArray:
	var result := PackedStringArray()
	var current := ""
	for word in words.split(" ",false):
		var next := current+" "+word if current else word
		if current and _width(next,letters)>wide:
			result.append(current)
			current = word
		else: current=next
	if current: result.append(current)
	return result
