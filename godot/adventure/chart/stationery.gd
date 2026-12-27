extends RefCounted
## Marks printed on the photograph. The camera controls stay outside
## this pass. Coordinates are relative to a 1920 × 1080 postcard.

const SIZE := Vector2(1920,1080)
const RED := Color("e54655")
const SKY := Color("3079af")
const PAPER := Color("fff5dd")
const INK := Color("212956")
const GOLD := Color("ffcb45")
const NAMES := ["Air mail","Birthday","Full photo","Royal edition"]


static func draw(c: Screen, origin: Vector2, style: int, gold: bool) -> void:
	if style == 2:
		return
	if style == 0:
		_mail(c,origin,gold)
	elif style == 1:
		_fete(c,origin)
	else:
		_royal(c,origin)
	c.draw_set_transform(Vector2.ZERO)


static func _mail(c: Screen, origin: Vector2, gold: bool) -> void:
	# The red and blue marks turn the corners with the frame.
	c.draw_set_transform(origin)
	c.draw_rect(Rect2(14,14,1892,1052),PAPER,false,32.,true)
	c.draw_rect(Rect2(29,29,1862,1022),INK,false,4.,true)
	var corners := [Vector2.ZERO,Vector2(1920,0),SIZE,Vector2(0,1080)]
	for side in 4:
		var total := 30 if side%2==0 else 16
		var span := SIZE.x if side%2==0 else SIZE.y
		c.draw_set_transform(origin+corners[side],PI*.5*side)
		for n in total:
			var x := (span-70.)/total*n+35.
			var v := PackedVector2Array([Vector2(x,24),Vector2(x+14,6),Vector2(x+42,6),Vector2(x+28,24)])
			c.draw_colored_polygon(v, RED if n%2==0 else SKY)
	c.draw_set_transform(origin+Vector2(285,137),-.089)
	c.draw_centred(Look.strong,Vector2(-75,-40),"Greetings from",38,PAPER,10,INK)
	c.draw_centred(Look.title,Vector2(0,29),"Tumble Tails",75,GOLD,17,INK)
	c.draw_centred(Look.title,Vector2(0,23),"Tumble Tails",75,GOLD,14,INK)
	_stamp(c,origin+Vector2(1768,161),gold)


static func _stamp(c: Screen, p: Vector2, gold: bool) -> void:
	c.draw_set_transform(p,.147)
	var box := Rect2(-70,-85,140,170)
	var colour := GOLD if gold else RED
	c.draw_style_box(Look.box(INK,7.,0),box.grow(5.))
	for row in 2:
		var side := -1. if not row else 1.
		for i in 8:
			c.draw_circle(Vector2(-65.+i*18.6,side*85.),8.,PAPER,true,-1.,true)
		for i in 9:
			c.draw_circle(Vector2(side*70.,-75.+i*18.75),8.,PAPER,true,-1.,true)
	c.draw_rect(box,PAPER)
	c.draw_rect(box.grow(-8.),colour)
	c.draw_rect(box.grow(-14.),INK,false,2.,true)
	c.draw_circle(Vector2(0,-13),44.,INK,true,-1.,true)
	ChapterPaper.icon(c,Vector2(0,-14),"crown" if gold else "paw",colour if gold else PAPER,64.)
	c.draw_centred(Look.title,Vector2(0,51),"15  /  15" if gold else "05",28,INK if gold else PAPER)
	for side: float in [-1.,1.]:
		SeaChart.glint(c, Vector2(side*43,-54),PAPER,11.)
	c.draw_set_transform(p+Vector2(-103,43),-.13)
	var dye := Color(INK,.64)
	for r: float in [45.,52.]:
		c.draw_arc(Vector2.ZERO,r,0,TAU,54,dye,4.,true)
	ChapterPaper.icon(c,Vector2.ZERO,"heart",dye,47)
	for line in 3:
		var wave := PackedVector2Array()
		for i in 45:
			wave.append(Vector2(-213.+3.65*i,8.*sin(i*.245)+(line-1)*17.))
		c.draw_polyline(wave,dye,4.5,true)


static func _fete(c: Screen, origin: Vector2) -> void:
	for side in 2:
		c.draw_set_transform(origin+Vector2(SIZE.x*side,0.),0.,Vector2(1.-side*2.,1.))
		var cord := PackedVector2Array()
		for i in 53:
			var t := i/52.
			cord.append(Vector2(693.*t, -18.+98.*sin(PI*t)))
		c.draw_polyline(cord,INK,9.,true)
		c.draw_polyline(cord,PAPER,4.,true)
		for i in 8:
			var n := i*6+5
			var a := cord[n-3]
			var b := cord[n+2]
			var tip := a.lerp(b,.5)+(b-a).rotated(PI*.5)*1.31
			var hue: Color = [RED,GOLD,Color("51c7c7"),Color("b790ea")][(i+side)%4]
			var flag := PackedVector2Array([a,b,tip,a])
			c.draw_colored_polygon(PackedVector2Array([a,b,tip]),hue)
			c.draw_polyline(flag,INK,4.,true)
			SeaChart.glint(c,a.lerp(b,.5).lerp(tip,.37),PAPER,16.)
	c.draw_set_transform(origin+Vector2(960,103),-.043)
	c.draw_centred(Look.title,Vector2(0,8),"Happy birthday!",82,RED,24,INK)
	c.draw_centred(Look.title,Vector2.ZERO,"Happy birthday!",82,GOLD,15,INK)
	for side: float in [-1.,1.]:
		ChapterPaper.icon(c,Vector2(side*347,-16),"heart",PAPER,74)
		ChapterPaper.icon(c,Vector2(side*347,-16),"heart",RED,58)


static func _royal(c: Screen, origin: Vector2) -> void:
	c.draw_set_transform(origin)
	c.draw_rect(Rect2(11,11,1898,1058),INK,false,24.,true)
	c.draw_rect(Rect2(27,27,1866,1026),GOLD,false,11.,true)
	c.draw_rect(Rect2(39,39,1842,1002),INK,false,4.,true)
	for p: Vector2 in [Vector2(48,48),Vector2(1872,48),Vector2(1872,1032),Vector2(48,1032)]:
		c.draw_circle(p,36.,INK,true,-1.,true)
		SeaChart.glint(c,p,GOLD,32.)
	c.draw_set_transform(origin+Vector2(960,60))
	c.draw_style_box(Look.box(INK,50.,0),Rect2(-376,-75,752,144))
	for i in 15:
		ChapterPaper.icon(c,Vector2(43.*(i-7),-16),"star",GOLD,39.)
	c.draw_centred(Look.title,Vector2(0,30),"Top of the world",47,PAPER)
