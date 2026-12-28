class_name SeaChart
## All marks are in chart coordinates. Treat the map like embroidery, from
## the stars and compass rose down to the stitches in the trail.

const PORTS := [Vector2(170, 656), Vector2(503, 736), Vector2(905, 668), Vector2(455, 420), Vector2(925, 372), Vector2(690, 150)]
const HANDLES := [
	[Vector2(218, 884), Vector2(384, 596)],
	[Vector2(688, 846), Vector2(770, 860)],
	[Vector2(730, 600), Vector2(610, 575)],
	[Vector2(600, 330), Vector2(760, 430)],
	[Vector2(985, 200), Vector2(850, 80)],
]
const WAVES := [
	Vector2(315, 522), Vector2(84, 478), Vector2(672, 618), Vector2(790, 874),
	Vector2(84, 890), Vector2(844, 369), Vector2(448, 160), Vector2(1025, 843),
	Vector2(691, 391), Vector2(689, 70), Vector2(1026, 455),
]
const SILK := Color("b7f6f3")
const EDGE := Color("113763")


static func _rose(c: CanvasItem, centre: Vector2, clock: float) -> void:
	var ink := Color(SILK, 0.31)
	c.draw_set_transform(centre, -0.15 + sin(clock * 0.28) * 0.025)
	for r: float in [71.0, 81.0, 112.0]:
		c.draw_arc(Vector2.ZERO, r, 0, TAU, 96, ink, 2.2, true)
	for i in 48:
		var d := Vector2.RIGHT.rotated(i * TAU / 48)
		c.draw_line(d * 86.0, d * (109.0 if i % 3 == 0 else 100.0), ink, 3.0 if i % 3 == 0 else 1.4, true)
	for i in 8:
		var d := Vector2.UP.rotated(i * PI / 4)
		var end := d * (137.0 if i % 2 == 0 else 59.0)
		var side := d.orthogonal() * (15.0 if i % 2 == 0 else 10.0)
		var root := d * 23.0
		c.draw_colored_polygon(PackedVector2Array([root, root + side, end]), ink)
		c.draw_polyline(PackedVector2Array([root + side, end, root - side]), ink, 2, true)
	c.draw_arc(Vector2.ZERO, 18.0, 0, TAU, 32, ink, 2, true)
	c.draw_texture_rect(Icons.get_icon("paw", Color(SILK, 0.51)), Rect2(-14, -14, 28, 28), false)


static func ocean(c: CanvasItem, origin: Vector2, clock: float) -> void:
	_rose(c, origin + Vector2(188, 329), clock)
	c.draw_set_transform(origin)
	for i in WAVES.size():
		var base: Vector2 = WAVES[i] + Vector2(sin(clock * 0.37 + i) * 5.0, 0)
		for n in 2:
			var path := PackedVector2Array()
			for j in 33:
				var x := j / 32.0
				path.append(base + Vector2((x - 0.5) * (88 - n * 26), n * 12 - 5.0 * cos(x * TAU * 2.25 + clock * 0.71)))
			c.draw_polyline(path, Color(SILK, 0.26 - 0.08 * n), 3.6, true)
	for i in 53:
		var p := Vector2(38 + posmod(i * 1741, 1050), 65 + posmod(i * 139, 833))
		var beat := 0.5 + 0.5 * sin(clock * 1.5 + i * 154.8)
		var alpha := 0.14 + beat * 0.31
		if i % 4:
			c.draw_circle(p, 1.9 + 1.7 * beat, Color(SILK, alpha), true, -1, true)
		else:
			glint(c, p, Color(SILK, alpha), 5.0 + 8.0 * beat)


static func glint(c: CanvasItem, p: Vector2, hue: Color, r: float) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(p + Vector2.UP.rotated(PI * i / 4) * Vector2(0.83, 1.0) * (r if i % 2 == 0 else 0.35 * r))
	c.draw_colored_polygon(points, hue)


static func _point(i: int, t: float) -> Vector2:
	var a: Vector2 = PORTS[i]
	return a.bezier_interpolate(HANDLES[i][0], HANDLES[i][1], PORTS[i + 1], t)


static func route(c: CanvasItem, open: int, clock: float) -> void:
	for i in HANDLES.size():
		var used := i < open
		var tone := Color("ffed95") if used else Color("8ec8d2")
		var n: int = [15, 20, 20, 19, 15][i]
		var path := PackedVector2Array()
		for j in range(n * 3 + 1):
			path.append(_point(i, j / (3.0 * n)))
		c.draw_polyline(path, Color(EDGE, 0.36), 17.0, true)
		for j in n:
			var a := _point(i, (j + 0.22) / n)
			var b := _point(i, (j + 0.82) / n)
			c.draw_line(a + Vector2.DOWN * 2, b + Vector2.DOWN * 2, Color(EDGE, 0.55), 8.4, true)
			c.draw_line(a, b, tone, 7.0 if used else 5.6, true)
		if used:
			glint(c, _point(i, fposmod(clock * 0.29 + 0.61 * i, 1.0)), Color.WHITE, 13.0)


static func harbour(c: CanvasItem, p: Vector2, r: float, selected: float, open: bool, clock: float) -> void:
	var tide := p + Vector2(0, 57)
	c.draw_set_transform(tide, 0.0, Vector2(1.0, 0.44))
	var fill := Color(EDGE, 0.48)
	c.draw_circle(Vector2(0, 8), r, fill, true, -1, true)
	c.draw_arc(Vector2.ZERO, r, 0, TAU, 80, Color(SILK, 0.6 if open else 0.3), 5.0, true)
	if selected > 0.02:
		c.draw_arc(Vector2.ZERO, r + 8.0, 0, TAU, 80, Color(Look.SUN, selected), 9.0, true)
		var tide_t := fposmod(clock * 0.7, 1.0)
		c.draw_arc(Vector2.ZERO, r + 15.0 + 25.0 * tide_t, 0, TAU, 80, Color(Color.WHITE, (1.0 - tide_t) * selected), 3.6, true)


static func label(c: Screen, p: Vector2, i: int, book: Passport, here: bool) -> void:
	var seen := book.unlocked(i)
	var label_tint := Look.SUN if here else (Look.CREAM if seen else Color("cbdee9"))
	var width: float = [202, 202, 226, 202, 202, 236][i]
	var rect := Rect2(p - Vector2(width * 0.5, 27), Vector2(width, 54))
	c.draw_style_box(Look.box(Look.DEEP, 28, 0), Rect2(rect.position + Vector2(0, 5), rect.size))
	c.draw_style_box(Look.box(label_tint, 28, 5), rect)
	var pin := p - Vector2(width * 0.5 - 29, 0)
	c.draw_circle(pin, 20, Look.INK, true, -1, true)
	if seen:
		c.draw_centred(Look.title, pin, str(i + 1), 27, Look.CREAM)
	else:
		c.draw_texture_rect(Icons.get_icon("lock", label_tint), Rect2(pin - Vector2(12, 12), Vector2(24, 24)), false)
	c.draw_centred(Look.title, p + Vector2(17, 0), Trail.STOPS[i].short, 31)
	if book.cleared(i, true):
		var at := rect.end + Vector2(4, -48)
		c.draw_circle(at, 26, Look.INK, true, -1, true)
		c.draw_circle(at, 21, Color("f35a49"), true, -1, true)
		c.draw_texture_rect(Icons.get_icon("hard", Color.WHITE), Rect2(at - Vector2(16, 16), Vector2(32, 32)), false)
	if seen:
		for n in 3:
			var spot := p + Vector2((n - 1) * 41, 46 + (4 if n == 1 else 0))
			star(c, spot, bool(int(book.pages[i].stars) & (1 << n)), 39.0)


static func star(c: CanvasItem, spot: Vector2, lit: bool, side: float, paper := false) -> void:
	var box := Rect2(spot - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	var edge := Color("ce7c18") if lit else (Color("99abbc") if paper else Color("184775"))
	c.draw_texture_rect(Icons.get_icon("star", edge), box.grow(3), false)
	var face := Look.SUN if lit else (Color("dbe2e4") if paper else Color("6c98b6"))
	c.draw_texture_rect(Icons.get_icon("star", face), Rect2(box.position - Vector2(0, 1.6), box.size), false)


## Only after the last press opens do we know what went missing.
## A wax paw rides the final row of stitches. A heart marks delivery.
static func invitation(c: CanvasItem, offset: Vector2, clock: float, delivered: bool) -> void:
	var arrive := clampf((clock-.32)/.83,.0,1.)
	if arrive <= .0:
		return
	var rise := smoothstep(.0,1.,arrive)
	var t := .62 + .038*sin(1.39*clock) if delivered else lerpf(.21,.603,rise) + .052*sin(1.47*clock)
	var at := offset + _point(3,t) - Vector2(0,7.*sin(2.52*clock))
	var k := (.81 if delivered else 1.) * Look.ease_back(clampf(arrive*1.64,.0,1.))
	c.draw_set_transform(at,-.16+.061*sin(1.85*clock)-.21*(1.-rise),Vector2.ONE*k)
	var rect := Rect2(-49,-33,98,66)
	c.draw_style_box(Look.box(Color(EDGE,.65),12,0),Rect2(rect.position+Vector2(1,8),rect.size))
	c.draw_style_box(Look.box(Color("ffefbf"),10,5),rect)
	for side: float in [-1.,1.]:
		c.draw_line(Vector2(4*side,0), Vector2(42*side,26),Color("c79059"),3.,true)
	var flap := PackedVector2Array([Vector2(-43,-26),Vector2(-43,-19),Vector2(0,9),Vector2(43,-19),Vector2(43,-26)])
	c.draw_colored_polygon(flap,Color("fffdf2"))
	c.draw_polyline(PackedVector2Array([flap[1],flap[2],flap[3]]),Color("d98a4b"),4.,true)
	for i in 8:
		var mark := Vector2(-36.+i*10.,-23.)
		c.draw_line(mark,mark+Vector2(4,6),Color("408dcb") if i%2 else Color("f87866"),5.,true)
	var pin := Vector2(0,6)
	c.draw_circle(pin+Vector2(0,2),18,Color("a52e49"),true,-1,true)
	c.draw_circle(pin,17,Color("e44457"),true,-1,true)
	c.draw_arc(pin,14,0,TAU,40,Color("ff986d"),2,true)
	ChapterPaper.icon(c,pin,"heart" if delivered else "paw",Look.CREAM,20)
	glint(c,Vector2(53,-30),Look.SUN,8.+3.2*sin(4.1*clock))
	c.draw_set_transform(Vector2.ZERO)
