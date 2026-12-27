extends RefCounted
## The same little book of stitches is sewn onto every training card.
## Read all positions in the same 1080-line canvas as the game menus.

const Lesson = preload("res://front/practice/lesson.gd")
const BAR := Color("15284cf4")

var buttons: Array[Array] = []


func pick(_on: Screen, at: Vector2) -> StringName:
	for stop in buttons:
		if (stop[1] as Rect2).has_point(at):
			return stop[0]
	return &""


func draw(on: Screen) -> void:
	buttons.clear()
	var chosen: int = on.choice
	var item: Dictionary = Lesson.LIST[chosen]
	var device: Device = on.players.seats[0] if on.players.seats[0] else on.players.latest
	var picking: bool = on.stage == on.Page.PICKS
	var won: bool = on.stage == on.Page.PASSED
	var drill: Node = on.drill
	var c := on.size.x*.5
	var bottom := on.size.y
	var duo: bool = on.pair()
	_player(on,0,Vector2(76,53),"P1",drill.you.stamina)
	_player(on,1,Vector2(on.size.x-403.,53),"P2" if duo else "Coach",drill.pal.stamina)
	var banner := Rect2(c-304,35,608,92)
	on.draw_style_box(Look.box(BAR,42,4,Look.FOAM),banner)
	if picking or won:
		for side: float in [-1.,1.]:
			var pos := Vector2(c+side*257.,80)
			buttons.append([&"prev" if side<.0 else &"next",Rect2(pos-Vector2(47,46),Vector2(94,92))])
			on.draw_texture_rect(Icons.get_icon("left" if side<0. else "right",Look.SUN),Rect2(pos-Vector2(23,23),Vector2(46,46)),false)
	on.draw_centred(Look.title,banner.get_center(),item.title,55,Look.CREAM)
	_stars(on,chosen)
	var remark: String = drill.cue() if on.stage==on.Page.FIGHT else ""
	if remark:
		_shout(on,remark,Look.SUN if not remark.contains("…") else Look.CREAM)
	elif won:
		_shout(on,item.done,Look.SUN)
	var row := bottom-151.
	if won:
		var finished: bool = on.earned == (1<<Lesson.Kind.FREE)-1
		var next: String = Lesson.LIST[chosen+1].title
		_line(on,row,device,[],"All six patches!    •    Next up, " + next if finished else "Next up, " + next,true)
		if on._wait <= .0:
			_commands(on,device,[[&"ok","Continue"],[&"alt","Try again"],[&"back","Choose a lesson"]])
	elif on.stage == on.Page.RETRY:
		_line(on,row,device,[],on.note)
		_commands(on,device,[[&"prev","Reset"],[&"pause","Choose a lesson"]])
	elif picking:
		_line(on,row,device,[] if on.note else item.buttons,on.note if on.note else item.line)
		_commands(on,device,[[&"ok","Start"],[&"prev","Previous"],[&"next","Next"],[&"back","How to play"]])
	else:
		if chosen==Lesson.Kind.FREE:
			var invitation := "Spar together. No score to settle." if duo else "Press A, Space or I on another device to join."
			_line(on,row,device,[],invitation)
		else:
			_line(on,row,device,item.buttons,item.line)
		_commands(on,device,[[&"prev","Reset"],[&"pause","Choose a lesson"]])


func _player(on: Screen, who: int, at: Vector2, sign: String, stamina: float) -> void:
	var color := Look.PEOPLE[who]
	var box := Rect2(at,Vector2(327,90))
	var hub := at+Vector2(46,43)
	on.draw_style_box(Look.box(BAR,42,4,color.lightened(.4)),box)
	on.draw_circle(hub,42.,color,true,-1.,true)
	on.draw_texture_rect(Portraits.of(who),Rect2(hub-Vector2(47,39),Vector2(94,79)),false)
	var name_: String = sign+"   "+Roster.ANIMALS[who].name
	on.draw_string(Look.title,at+Vector2(103,43),name_,HORIZONTAL_ALIGNMENT_LEFT,-1,31,Look.CREAM)
	var track := Rect2(at+Vector2(104,56),Vector2(183,12))
	on.draw_style_box(Look.box(Color("071633"),6,0),track.grow(1.))
	track.size.x *= clampf(stamina*.01,.0,1.)
	if track.size.x>1.:
		on.draw_style_box(Look.box(Look.SUN if stamina<20 else Look.TEAL,6,0),track)


func _stars(on: Screen, chosen: int) -> void:
	for i in Lesson.Kind.FREE:
		var c := Vector2(on.size.x*.5+(i-2.5)*57,151.)
		var have: bool = on.earned & (1 << i) != 0
		var at := chosen == i
		var r := 26. if at else 22.
		on.draw_circle(c,r+3.,Look.INK,true,-1.,true)
		on.draw_circle(c,r,Look.SUN if have else (Look.CREAM if at else Look.INK),true,-1.,true)
		if have:
			on.draw_texture_rect(Icons.get_icon("star",Look.INK),Rect2(c-Vector2(16.,16.),Vector2(32,32)),false)
		else:
			on.draw_centred(Look.title,c,str(i+1),31 if at else 26,Look.INK if at else Look.CREAM)


func _shout(on: Screen, word: String, color: Color) -> void:
	var centre := Vector2(on.size.x*.5,240.)
	on.draw_centred(Look.title,centre+Vector2(0,7),word,66,Look.INK,18)
	on.draw_centred(Look.title,centre,word,66,color,18)


func _line(on: Screen, y: float, device: Device, moves: Array, line: String, gold := false) -> void:
	var glyph := 57.
	var wide := .0
	for key: StringName in moves:
		if wide>.0:
			wide += 57.
		wide += Glyphs.width(device.cap(key),glyph)
	var word := Look.strong.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,40).x
	var width := word + (wide+27. if moves else .0)
	var left := (on.size.x-width)*.5
	var bounds := Rect2(left-42.,y-51.,width+84.,102.)
	on.draw_style_box(Look.box(Color(Look.DEEP,.8),47.,0),Rect2(bounds.position+Vector2(0,9),bounds.size))
	on.draw_style_box(Look.box(Look.SUN if gold else Look.CREAM,47.,5.),bounds)
	var x := left
	for key: StringName in moves:
		if x > left:
			on.draw_texture_rect(Icons.get_icon("right",Look.INK),Rect2(Vector2(x+10.,y-18.),Vector2(36,36)),false)
			x += 57.
		var w := Glyphs.width(device.cap(key),glyph)
		Glyphs.draw_for(on,Vector2(x+w*.5,y-2.),device,key,glyph)
		x += w
	on.draw_string(Look.strong,Vector2(left+width-word,y+13.),line,HORIZONTAL_ALIGNMENT_LEFT,-1,40,Look.INK)


func _commands(on: Screen, device: Device, commands: Array) -> void:
	var total := -45.
	var spans := PackedFloat32Array()
	for row: Array in commands:
		var w := Glyphs.width(device.cap(row[0]),41.)+16.+Look.strong.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
		spans.append(w)
		total += w+45.
	var x := (on.size.x-total)*.5
	var y := on.size.y-54.
	for i in commands.size():
		var action: StringName = commands[i][0]
		var width := Glyphs.width(device.cap(action),41.)
		Glyphs.draw_for(on,Vector2(x+width*.5,y),device,action,41.)
		on._shadowed(Look.strong,Vector2(x+width+16.,y+11.),commands[i][1],30)
		buttons.append([action,Rect2(x-12,y-35,spans[i]+24.,70)])
		x += spans[i] + 45.
