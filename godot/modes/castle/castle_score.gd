class_name CastleScore
## What the castle battle draws on the screen: the score, how each king is doing, and arrows to the kings
## who are not where they should be.

const Waypoint = preload("res://modes/waypoint.gd")
const NAMES: Array[String] = ["Blueberries", "Strawberries"]
const THE_NAMES: Array[String] = ["The Blueberry", "The Strawberry"]

var mode: CastleMode
var _pop: Array[float] = [9.0, 9.0]
var _time := 0.0


func scored(team: int) -> void:
	_pop[team] = 0.0


func advance(delta: float) -> void:
	_time += delta
	for team in 2:
		_pop[team] += delta


func draw(hud: Hud) -> void:
	if mode.game.phase == Match.Phase.INTRO:
		return
	var middle := Vector2(hud.size.x * 0.5, 64)
	for team in 2:
		_plate(hud, team, middle)
	var clock := Rect2(middle - Vector2(78, 40), Vector2(156, 80))
	var rush := mode.storm and mode.storm.finale
	var late := Color("772447")
	if rush and not mode.golden:
		var heat := clampf(1.0 - mode.game.clock / 60.0, 0.0, 1.0)
		late = late.lerp(Color("bb3244"), heat)
		var ring := 4.0 + 3.5 * (1.0 + sin(_time * (6.0 if heat < 0.75 else 9.0)))
		hud.draw_style_box(Look.box(Look.SUN, 30, 0), clock.grow(ring))
	hud.plate(clock, Look.SUN if mode.golden else late if rush else Look.CREAM)
	if mode.golden:
		var tied: bool = mode.held.min() >= CastleMode.HOLD
		hud.words(Look.title, middle + Vector2(0, -15), "KNOCK" if tied else "HOLD FOR", 26, Look.INK)
		hud.words(Look.title, middle + Vector2(0, 15), "IT LOOSE!" if tied else "%d s" % int(CastleMode.HOLD), 26 if tied else 38, Look.INK)
	else:
		var left := maxi(0, ceili(mode.game.clock))
		hud.words(Look.title, middle, "%d:%02d" % [left / 60, left % 60], 54, Color.WHITE if rush else Look.INK)
	if mode.point_age < 2.3:
		_point(hud)
	elif mode.golden and mode.golden_age < 3.2:
		_shout(hud, "OVERTIME!", "Hold their king for %d s total or score on your cushion" % int(CastleMode.HOLD), Look.SUN, mode.golden_age, 3.2)


func _plate(hud: Hud, team: int, middle: Vector2) -> void:
	var way := -1.0 if team == 0 else 1.0
	var tint := CastleArena.TEAMS[team]
	var pop := 1.0 + 0.55 * maxf(0.0, 1.0 - _pop[team] / 0.5) * absf(sin(_pop[team] * 14.0))
	var plate := Rect2(middle + Vector2(way * 212 - 132, -46), Vector2(264, 92))
	hud.draw_style_box(Look.box(Look.INK, 28, 0), Rect2(plate.position + Vector2(0, 7), plate.size))
	hud.draw_style_box(Look.box(tint, 28, 5), plate)
	hud.outlined(Look.title, plate.get_center() + Vector2(-way * 84, 0), str(mode.score[team]), int(78 * pop), Color.WHITE, 16)
	_king(hud, team, plate.get_center() + Vector2(way * 4, 0))
	var people := mode.game.fighters.filter(func(fighter: Fighter) -> bool: return fighter.team == team and not fighter.is_bot)
	for index in people.size():
		var tag := Rect2(plate.get_center().x + way * 86 - 29, plate.get_center().y + (index - (people.size() - 1) * 0.5) * 38.0 - 17, 58, 34)
		hud.draw_style_box(Look.box(tint.darkened(0.3), 12, 4), tag)
		hud.words(Look.title, tag.get_center(), "P%d" % (people[index].seat + 1), 24, Color.WHITE)
	if people.is_empty():
		hud.draw_texture_rect(Icons.get_icon("paw", Color(1, 1, 1, 0.9)), Rect2(plate.get_center() + Vector2(way * 86 - 27, -27), Vector2(54, 54)), false)
	if mode.golden:
		_hold(hud, team, plate)
	elif mode.target() <= 7:
		for index in mode.target():
			var spot := Vector2(plate.get_center().x + (index - (mode.target() - 1) * 0.5) * 26.0, plate.end.y + 17)
			hud.draw_circle(spot, 11.0, Look.INK, true, -1, true)
			hud.draw_circle(spot, 7.5, Look.SUN if index < mode.score[team] else Color("6b7690"), true, -1, true)


func _hold(hud: Hud, team: int, plate: Rect2) -> void:
	var time := mode.held[team]
	var bar := Rect2(plate.position.x + 13, plate.end.y + 3, plate.size.x - 26, 38)
	hud.draw_style_box(Look.box(Look.INK, 19, 0), bar)
	var fill := bar.grow(-5)
	if time > 0.0:
		fill.size.x = maxf(4, fill.size.x * time / CastleMode.HOLD)
		if team == 1:
			fill.position.x = bar.end.x - fill.size.x - 5
		var live := mode.kings[1 - team].is_stolen()
		hud.draw_style_box(Look.box(Look.SUN if live else Color("b97938"), 14, 0), fill)
	hud.outlined(Look.title, bar.get_center(), "%.1f s" % (floorf(time * 10) * 0.1), 28, Color.WHITE, 9)


## The side's own king: how full he is, and red alarm while he is not at home.
func _king(hud: Hud, team: int, at: Vector2) -> void:
	var king := mode.kings[team]
	var gone := not king.is_home()
	var alarm := gone and fmod(_time, 0.5) < 0.28
	if alarm:
		hud.draw_circle(at, 39, Look.SUN, true, -1, true)
	face(hud, at + Vector2(sin(_time * 40.0) * 2.0 if gone else 0.0, -6), 25.0 + 2.0 * king.bites, team)
	for index in CastleKing.MOST:
		var spot := at + Vector2((index - (CastleKing.MOST - 1) * 0.5) * 15.0, 32)
		hud.draw_circle(spot, 7.0, Look.INK, true, -1, true)
		hud.draw_circle(spot, 4.6, Color("ff9fbe") if index < king.bites else Color(1, 1, 1, 0.35), true, -1, true)


static func face(hud: CanvasItem, at: Vector2, big: float, team: int) -> void:
	hud.draw_circle(at, big + 4.0, Look.INK, true, -1, true)
	hud.draw_circle(at, big, Color("f3b765"), true, -1, true)
	hud.draw_circle(at + Vector2(0, big * 0.3), big * 0.6, Color("fff1d8"), true, -1, true)
	for x: float in [-1.0, 1.0]:
		hud.draw_circle(at + Vector2(x * big * 0.38, -big * 0.12), big * 0.13, Look.INK, true, -1, true)
	hud.draw_circle(at + Vector2(0, big * 0.12), big * 0.1, Color("ff7f98"), true, -1, true)
	var top := at + Vector2(0, -big * 0.72)
	var crown := PackedVector2Array([top + Vector2(-0.55, 0.1) * big, top + Vector2(-0.62, -0.55) * big, top + Vector2(-0.28, -0.22) * big, top + Vector2(0, -0.7) * big, top + Vector2(0.28, -0.22) * big, top + Vector2(0.62, -0.55) * big, top + Vector2(0.55, 0.1) * big])
	hud.draw_colored_polygon(crown, Look.SUN)
	crown.append(crown[0])
	hud.draw_polyline(crown, Look.INK, 3.0, true)
	hud.draw_circle(top + Vector2(0, -0.05) * big, big * 0.11, CastleArena.TEAMS[team], true, -1, true)


func _point(hud: Hud) -> void:
	_shout(hud, "KING CAPTURED!", mode.point_line, CastleArena.TEAMS[mode.point_side].lerp(Color.WHITE, 0.12), mode.point_age, 2.3)


func _shout(hud: Hud, text: String, under: String, tint: Color, age: float, long: float) -> void:
	var pop := Look.ease_back(clampf(age / 0.26, 0.0, 1.0)) * (1.0 - smoothstep(long - 0.2, long, age))
	hud.draw_set_transform(Vector2(hud.size.x * 0.5, hud.size.y * 0.24), -0.035, Vector2.ONE * maxf(0.01, pop) * (1.0 + 0.04 * sin(age * 17.0)))
	hud.outlined(Look.title, Vector2(0, 12), text, 150, Look.INK, 46)
	hud.outlined(Look.title, Vector2.ZERO, text, 150, tint, 40)
	if under:
		hud.outlined(Look.title, Vector2(0, 108), under, 60, Color.WHITE, 22)
	hud.draw_set_transform(Vector2.ZERO)


## While carrying or helping a friend, point to the destination instead of your
## own paws. In a shared view the team colour tells whose destination it is.
func arrows(hud: Hud, seat: int) -> void:
	var pins := Waypoint.new(hud)
	var me: Fighter = mode.game.fighters[seat] if seat >= 0 else null
	var holding := me.holding() if me else null
	for king in mode.kings:
		var lead := king.carrier()
		if lead and not lead.is_bot and (me == lead or me == null):
			var friend := king.relay.aim(lead)
			if friend:
				_offer(pins, lead, friend)
		elif me and lead and lead.is_ally(me) and not me.is_held(Fighter.GRAB) and king.relay.aim(lead) == me:
			_offer(pins, me, me)
		if lead and _carrying(me, king):
			var rescue := king.side == lead.team
			var goal := CastleMap.at(lead.team, CastleMap.THRONE if rescue else CastleMap.CUSHION)
			_pin(pins, goal + Vector3.UP * 0.45, lead.team, "home" if rescue else "ring")
			continue
		var point := king.get_global_transform_interpolated().origin + Vector3.UP * (king.radius() + 0.35)
		if king.is_home():
			# A baker wants their own king. A raider looking the wrong way
			# needs a bearing to the other castle. Leave a clear view alone.
			if me == null or holding is CastleKing or mode.game.fallen.has(me):
				continue
			var baking := holding is CastleCake
			if baking != (king.side == me.team) or baking and king.bites >= CastleKing.MOST:
				continue
			if pins.visible_at(point).is_finite():
				continue
		_pin(pins, point, king.side, "")


## A callout over the receiver, always using the button of this person's
## device. The other half of a split screen can call for the pass with Grab.
func _offer(pins: Waypoint, who: Fighter, friend: Fighter) -> void:
	var hud := pins.hud
	if not hud.players or who.seat >= hud.players.seats.size():
		return
	var device := hud.players.seats[who.seat]
	if not device:
		return
	var pawn := friend.get_global_transform_interpolated().origin + Vector3.UP * 1.68
	var at := pins.visible_at(pawn)
	var catch := who == friend
	var key := &"grab" if catch else &"punch"
	var wide := Glyphs.width(device.cap(key), 40)
	var half := Vector2((wide + (116 if catch else 100)) * 0.5, 26.0)
	var spot := pins.caption(at, 98.0 + 4.0 * sin(6.0 * _time), half) if at.is_finite() else pins.edge_at(pawn)
	hud.draw_style_box(Look.box(Look.INK, 25, 0), Rect2(spot - half, half * 2.0))
	var tint := Look.SUN if friend.is_held(Fighter.GRAB) else Color.WHITE
	Glyphs.draw_for(hud, spot - Vector2(half.x - wide * 0.5 - 6.0, 0), device, key, 40)
	hud.words(Look.title, spot + Vector2(wide * 0.5, 0), "CATCH" if catch else "PASS", 28, tint)
	var way := Vector2.DOWN if at.is_finite() else hud.bearing(pawn)
	var tip := spot + way * (half.y - 5.0 + absf(way.x) * (half.x - half.y))
	var side := way.orthogonal() * 13.0
	hud.draw_colored_polygon(PackedVector2Array([tip - side, tip + side, tip + way * 18.0]), Look.INK)


func _carrying(viewer: Fighter, king: CastleKing) -> bool:
	if viewer:
		return viewer.holding() == king
	# When sharing the picture, a person may be helping a bot carry him.
	for fighter in mode.game.fighters:
		if not fighter.is_bot and fighter.holding() == king:
			return true
	return false


func _pin(pins: Waypoint, where: Vector3, team: int, icon: String) -> void:
	var at := pins.visible_at(where)
	var tint := CastleArena.TEAMS[team]
	var spot: Vector2
	if at.is_finite():
		var above := pins.caption(at, 74.0 + 7 * sin(_time * 6.0), Vector2(54, 54))
		var room := pins.pane.grow_individual(-70, -208, -70, -96)
		spot = pins.separate(above, Vector2.RIGHT, room)
		pins.badge(spot, (at - spot).normalized(), icon, tint)
	else:
		spot = pins.point_to(where, icon, tint)
	if not icon and spot.is_finite():
		face(pins.hud, spot + Vector2(0, 3), 17.0, team)
