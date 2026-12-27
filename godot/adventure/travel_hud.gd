class_name TravelHud
## One mission strip per TV, a separate compass and rescue prompt in each
## view. Let the name tags and the edges of the other view keep their space.

const Waypoint = preload("res://modes/waypoint.gd")


static func score(hud: Hud, trip: Expedition, extra_left := 0.) -> void:
	var centre := Vector2((hud.size.x + extra_left) * 0.5, 66)
	var hue := Color(trip.stop.hue)
	var seconds := maxi(0, ceili(trip.game.clock))
	var final: bool = seconds <= 15 and not trip.stop.get("hull", false)
	var clock := Rect2(centre - Vector2(506, 39), Vector2(157, 78))
	if final:
		var halo := 5.0 + 3.5 * sin(11.0 * trip.elapsed)
		hud.draw_style_box(Look.box(Look.SUN, 35, 0), clock.grow(halo))
	hud.plate(clock, Color("b3354c") if final else Look.CREAM)
	hud.words(Look.title, clock.get_center(), "%d:%02d" % [seconds / 60, seconds % 60], 46, Color.WHITE if final else Look.INK)
	var goals := Rect2(centre - Vector2(336, 39), Vector2(672, 78))
	hud.plate(goals, Look.DEEP)
	var badge := goals.position + Vector2(47, 39)
	hud.draw_circle(badge, 29, Look.SUN if not trip.alert else Look.CORAL, true, -1, true)
	ChapterPaper.icon(hud, badge, trip.icon, Color.WHITE if trip.alert else Look.INK, 38)
	var words := trip.job
	var extra := 0.0
	if trip.tally:
		var wide := Look.title.get_string_size(trip.tally, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x
		extra = wide + 55.0
		var tag := Rect2(goals.end - Vector2(wide + 45.0, 63), Vector2(wide + 28, 48))
		hud.draw_style_box(Look.box(Look.CORAL if trip.alert else hue, 19, 0), tag)
		hud.words(Look.title, tag.get_center(), trip.tally, 31, Color.WHITE if trip.alert else Look.DEEP)
	var label := minf(40.0, 40.0 * (goals.size.x - 111.0 - extra) / maxf(1.0, Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x))
	var spot := goals.get_center() + Vector2(38.0 - extra * 0.5, -6.0 if trip.bar >= 0 else 0.0)
	hud.words(Look.title, spot, words, int(label), Color.WHITE)
	if trip.bar >= 0:
		var gauge := Rect2(goals.position + Vector2(96, 58), Vector2(goals.size.x - 130.0 - extra, 8))
		hud.draw_style_box(Look.box(Color("415076"), 4, 0), gauge)
		gauge.size.x *= clampf(trip.bar, 0.0, 1.0)
		if gauge.size.x > 0.4:
			hud.draw_style_box(Look.box(Look.CORAL if trip.alert else Look.TEAL, 4, 0), gauge)
	var record := Rect2(centre + Vector2(349, -39), Vector2(157, 78))
	hud.plate(record, Look.CREAM)
	for n in 3:
		var middle := record.get_center() + Vector2((n - 1) * 44, 0)
		SeaChart.star(hud, middle, bool(trip.medal_bits & (1 << n)), 36, true)
		if trip.pending_bits & (1 << n):
			ChapterPaper.icon(hud, middle - Vector2(0, 1), "star", Look.CREAM, 23)
	if trip.hard:
		var pin := record.position + Vector2(record.size.x, 5)
		hud.draw_circle(pin, 25, Look.INK, true, -1, true)
		hud.draw_circle(pin, 20, Look.CORAL, true, -1, true)
		ChapterPaper.icon(hud, pin, "hard", Color.WHITE, 30)
	if trip.instant_left > 0.0 and trip.instant != hud.subtitled:
		var alpha := smoothstep(0.0, 0.22, trip.instant_left)
		var point := centre + Vector2(-extra_left*.5, 81.0 - 13.0 * (1.0 - alpha))
		hud.outlined(Look.title, point, trip.instant, 38, Color(trip.instant_colour, alpha), 14, Color(Look.INK, alpha))


## Draw an icon toward the target even when it's behind the player. Up close
## the marker can shrink to just the little caret; keep the target exposed.
static func mark(hud: Hud, marks: Waypoint, target: Vector3, picture: String, colour: Color, text := "", edge := true, little := false) -> void:
	var at := marks.visible_at(target)
	if not at.is_finite():
		if edge:
			marks.point_to(target, picture, colour)
		return
	var float_y := sin(hud.game.clock * 5.0) * 4.0
	if little:
		if marks.clear_for(at - Vector2(0, 24), Vector2(18, 17)):
			marks.chevron(at + Vector2(0, float_y - 18.0), Vector2.DOWN, 0.65)
		return
	var side := 24.0
	if text:
		side += 6.0 + 0.5 * Look.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var place := marks.caption(at, 52 + float_y, Vector2(side + 6, 34))
	var angle := at - place
	if angle.length() > 5.0:
		var tail := place + angle.limit_length(36 if absf(angle.y) > 0.5 * absf(angle.x) else side + 12.0)
		if tail.distance_to(place) > 22.0:
			marks.chevron(tail, angle.normalized(), 0.59)
	var box := Rect2(place - Vector2(side, 24), Vector2(2 * side, 48))
	hud.draw_style_box(Look.box(colour, 23, 5), box)
	var ink := Look.INK if colour.get_luminance() > 0.39 else Color.WHITE
	ChapterPaper.icon(hud, place - Vector2(side - 24, 0), picture, ink, 30)
	if text:
		hud.words(Look.title, place + Vector2(17, -1), text, 26, ink)


static func rescue(hud: Hud, marks: Waypoint, who: Fighter, pal: Fighter, fraction: float) -> void:
	var device: Device = hud.players.seats[who.seat] if hud.players else null
	if not device:
		return
	var at := marks.visible_at(pal.center())
	if not at.is_finite():
		return
	var wide := Glyphs.width(device.cap(&"guard"), 41)
	var half := Vector2(67.0 + 0.5 * wide, 29.0)
	var p := marks.caption(at, 108, half + Vector2(5, 11))
	var strip := Rect2(p - half, half * 2)
	hud.draw_style_box(Look.box(Look.TEAL_TOP, 25, 5), strip)
	Glyphs.draw_for(hud, p - Vector2(54, 0), device, &"guard", 41)
	hud.words(Look.title, p + Vector2(0.5 * wide, 0), "Revive", 30, Look.DEEP)
	if fraction > 0.01:
		var fill := Rect2(strip.position + Vector2(10, 57), Vector2((strip.size.x - 20) * fraction, 10))
		hud.draw_style_box(Look.box(Look.SUN, 5, 3), fill)


## Use the actual control for this seat where a job asks for a held
## input. Keep the arrows and the caption in the correct pane.
static func task(hud: Hud, marks: Waypoint, who: Fighter, where: Vector3, picture: String, key: StringName, words: String, hue: Color, amount := .0) -> void:
	var device: Device = hud.players.seats[who.seat] if hud.players else null
	var at := marks.visible_at(where)
	if not device or not at.is_finite():
		mark(hud,marks,where,picture,hue,words)
		return
	var cap := Glyphs.width(device.cap(key),38)
	var label := Look.title.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x
	var half := Vector2((cap+label+43.)*.5,27.)
	var p := marks.caption(at,57.,half+Vector2(9.,13.))
	var gap := at-p
	if gap.length()>48.:
		marks.chevron(p+gap.limit_length(half.y+9. if absf(gap.y)>.56*absf(gap.x) else half.x+8.),gap.normalized(),.52)
	var rect := Rect2(p-half,half*2.)
	hud.draw_style_box(Look.box(hue,24,5),rect)
	Glyphs.draw_for(hud,Vector2(rect.position.x+15.+cap*.5,p.y),device,key,38)
	hud.words(Look.title,Vector2(rect.end.x-16.-label*.5,p.y),words,27,Look.DEEP)
	if amount>.01:
		var track := Rect2(rect.position+Vector2(9.,52.),Vector2(rect.size.x-18.,11.))
		hud.draw_style_box(Look.box(Look.DEEP,6,3),track.grow(2.4))
		track.size.x = maxf(6.,track.size.x*amount)
		hud.draw_style_box(Look.box(Look.TEAL_TOP,5,0),track)
