class_name TravelNotes
## Pause on a checkpoint of progress. The three challenge counters belong
## to this attempt; the stars at home are banked only on a clear.


static func draw(c: Screen, box: Rect2, device: Device, trip: Expedition) -> void:
	c.draw_card(box)
	c.draw_set_transform(box.position)
	var wide := box.size.x
	var x := wide * 0.5
	var item := trip.stop
	var band := Rect2(30, 28, wide - 60, 77)
	c.draw_style_box(Look.box(Color(item.hue).lerp(Look.CREAM, 0.38), 25, 0), band)
	ChapterPaper.fit(c, band.get_center(), item.title, wide - 100, 49)
	ChapterPaper.wrap(c, Rect2(55, 117, wide - 110, 93), item.job, 34)
	var what := trip.job + ("   •   " + trip.tally if trip.tally else "")
	if not what:
		what = item.tip
	c.draw_style_box(Look.box(Look.INK, 26, 0), Rect2(49, 221, wide - 98, 72))
	ChapterPaper.icon(c, Vector2(98, 256), trip.icon, Look.SUN, 49)
	ChapterPaper.fit(c, Vector2(x + 25, 257), what, wide - 198, 34, Look.CREAM)
	var level := "HARD" if trip.hard else "NORMAL"
	ChapterPaper.left(c, Vector2(64, 343), "OPTIONAL STARS   •   " + level, wide - 170, 25, ChapterPaper.PENCIL)
	for n in 3:
		var marked := (trip.medal_bits & (1 << n)) != 0
		ChapterPaper.task(c, Vector2(65, 402 + 57 * n), int(wide) - 126, item.stars[n], marked, trip.progress_words[n])
	ChapterPaper.stitch(c, Vector2(59, 567), wide - 118)
	var line: String = trip.help if trip.help else item.tip
	ChapterPaper.wrap(c, Rect2(51, 584, wide - 102, 96), line, 30, ChapterPaper.PENCIL)
	if trip.team.size() > 1:
		var words := "Hold guard beside a dizzy friend to revive them."
		var cap := Glyphs.width(device.cap(&"guard"), 47)
		var span := minf(wide - 118 - cap, Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x)
		Glyphs.draw_for(c, Vector2(x - 0.5 * span - 9, 723), device, &"guard", 47)
		ChapterPaper.fit(c, Vector2(x + 0.5 * cap + 7, 723), words, span, 28, ChapterPaper.MINT, Look.strong)
	else:
		ChapterPaper.fit(c, Vector2(x, 722), trip.fall_rule(), wide - 122, 29, ChapterPaper.MINT, Look.strong)
	c.draw_set_transform(Vector2.ZERO)
