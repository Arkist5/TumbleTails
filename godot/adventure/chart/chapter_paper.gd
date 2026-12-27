class_name ChapterPaper
## The same lettering and star rows on the chart, in a paused chapter, and
## on the other side of the finishing line. Coordinates relative to the paper.

const MINT := Color("08706b")
const TOMATO := Color("b83843")
const PENCIL := Color("516889")
const STITCH := Color("c6cabe")


static func fit(c: Screen, where: Vector2, words: String, span: float, size := 45, colour := Look.INK, font := Look.title) -> void:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var use := mini(size, floori(size * span / maxf(wide, 1.0)))
	c.draw_centred(font, where, words, use, colour)


static func left(c: CanvasItem, where: Vector2, words: String, span: float, size := 30, colour := Look.INK, font := Look.strong) -> void:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var use := mini(size, floori(size * span / maxf(wide, 1.0)))
	c.draw_string(font, where + Vector2(0, use * 0.35), words, HORIZONTAL_ALIGNMENT_LEFT, -1, use, colour)


static func wrap(c: CanvasItem, rect: Rect2, words: String, size := 32, colour := Look.INK, font := Look.strong) -> void:
	var used := size
	var tall := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, used).y
	while tall > rect.size.y and used > 20:
		used -= 1
		tall = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, used).y
	var base := rect.position + Vector2(0, (rect.size.y - tall) * 0.5 + font.get_ascent(used))
	c.draw_multiline_string(font, base, words, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, used, -1, colour)


static func stitch(c: CanvasItem, a: Vector2, span: float) -> void:
	c.draw_dashed_line(a, a + Vector2(span, 0), STITCH, 2.6, 10.0)


static func icon(c: CanvasItem, p: Vector2, name: String, hue := Look.INK, side := 32.0) -> void:
	c.draw_texture_rect(Icons.get_icon(name, hue), Rect2(p - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


static func task(c: Screen, p: Vector2, width: int, text: String, lit: bool, detail := "", accent := false, scale := 1.0) -> void:
	SeaChart.star(c, p + Vector2(16, 0), lit, 36.0 * scale, true)
	var side := 0.0
	if detail:
		side = Look.strong.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 30.0
		var tag := Rect2(p + Vector2(width - side, -17), Vector2(side, 34))
		c.draw_style_box(Look.box(Look.SUN_TOP if accent else Color("dbe9e8"), 17, 0), tag)
		c.draw_centred(Look.strong, tag.get_center(), detail, 23, Look.INK if accent else MINT)
	left(c, p + Vector2(52, 0), text, width - 65.0 - side, 29, MINT if lit else Look.INK)


static func pill(c: Screen, rect: Rect2, key: StringName, words: String, bright: bool, locked := false) -> void:
	var fill := Color("ffe2cd") if bright else Color("d7e8ea")
	c.draw_style_box(Look.box(fill, rect.size.y * 0.5, 3, Color("c65448") if bright else Color("8cacbf")), rect)
	var who := c.players.latest
	var cap := Glyphs.width(who.cap(key), 40)
	var wide := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x
	var extra := 35 if locked else 0
	var x := rect.get_center().x - (cap + 14 + wide + extra) * 0.5
	Glyphs.draw_for(c, Vector2(x + 0.5 * cap, rect.get_center().y), who, key, 40)
	c.draw_centred(Look.title, Vector2(x + cap + 14 + wide * 0.5, rect.get_center().y), words, 29, TOMATO if bright else Look.INK)
	if locked:
		icon(c, Vector2(x + cap + 33 + wide, rect.get_center().y), "lock", PENCIL, 26)
