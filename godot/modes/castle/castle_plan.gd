class_name CastlePlan
## The embroidered map on the other side of the pause card. Its tokens
## come from this match. A stolen king, a missing wall or a flooded path
## should still be in the same place when the players unpause.

const ROWS := [
	[&"grab", "Steal", "Get their king to your crown cushion."],
	[&"punch", "Pass", "Aim at a friend. Hold Grab to catch or intercept."],
	[&"grab", "Feed", "Give your king cake. Block the royal burp!"],
	[&"punch", "Break in", "Punch the cake wall or hit your rolling pin."],
	[&"punch", "Fire!", "Hit your cannon or aim from a catapult mat."],
	[&"guard", "Flood", "Brace on chocolate or take the dry tunnel."],
]
const FUDGE := Color("82452e")
const TOFFEE := Color("eda65d")
const SUGAR := Color("fff0d7")
const MINT := Color("9fe5a4")
const INK := Look.INK
const BADGE := Vector2(57, 35)

var page: Screen
var mode: CastleMode
var yard: Rect2


func draw(on: Screen, rect: Rect2, device: Device, battle: CastleMode) -> void:
	page = on
	mode = battle
	page.draw_card(rect)
	var left := rect.position + Vector2(32, 56)
	page.draw_string(Look.title, left, "Royal Rumpus", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, INK)
	var goal := "First to %d or lead after 4 minutes" % mode.target()
	if mode.golden:
		goal = "Cushion or %d s holding their king" % int(CastleMode.HOLD)
	elif mode.storm.finale:
		goal = "Last minute! Watch the walls"
	var right := rect.end.x - 32
	var width := Look.strong.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	page.draw_string(Look.strong, Vector2(right - width, left.y - 3), goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Look.MUTED)
	yard = Rect2(rect.position + Vector2(27, 83), Vector2(rect.size.x - 54, 272))
	_board()
	_pieces()
	var height := (rect.size.y - 399) / ROWS.size()
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var y := yard.end.y + 17 + (i + 0.5) * height
		if i > 0:
			page.draw_line(Vector2(left.x, y - height * 0.5), Vector2(right, y - height * 0.5), Color(INK, 0.115), 2.0)
		Glyphs.draw_for(page, Vector2(left.x + 32, y), device, row[0], 41)
		page.draw_string(Look.title, Vector2(left.x + 82, y + 10), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
		var x := left.x + 225
		var size := 27
		while size > 20 and Look.strong.get_string_size(row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > right - x:
			size -= 1
		page.draw_string(Look.strong, Vector2(x, y + 9), row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK)


func point(at: Vector3) -> Vector2:
	var xy := yard.get_center() + yard.size * Vector2(at.x / CastleMap.LONG, at.z / CastleMap.DEEP) * 0.485
	return xy.clamp(yard.position + Vector2(25, 26), yard.end - Vector2(25, 24))


func _board() -> void:
	var middle := yard.get_center()
	page.draw_style_box(Look.box(MINT, 22, 5), yard)
	for side in 2:
		var way := CastleMap.way(side)
		var field := middle + Vector2(way * 182, 0)
		page.draw_circle(field, 63, Color("b6ecac"), true, -1, true)
		page.draw_arc(field, 63, 0, TAU, 54, Color(SUGAR, 0.8), 3, true)
		page.draw_dashed_line(field - Vector2(0, 122), field + Vector2(0, 122), Color(SUGAR, 0.8), 3, 9)
		for j in 22:
			var crumb := middle + Vector2(way * (75.0 + (j * 91) % 132), -120.0 + (j * 41) % 236)
			var tilt := Vector2.from_angle(j * 2.4) * 3.3
			page.draw_line(crumb - tilt, crumb + tilt, Color(SUGAR, 0.78), 3, true)
	# The three crossings. Only the middle and lower crossings get wet.
	var bank := point(Vector3(CastleMap.BANK, 0, 0)).x - middle.x
	var river := Rect2(middle.x - bank, yard.position.y + 4, 2.0 * bank, yard.size.y - 8.0)
	if mode.place.look.flood.visible:
		var south := point(Vector3(0, 0, CastleMap.TUNNEL_Z.y + 0.4)).y
		page.draw_rect(river.grow_individual(48, river.position.y - south, 48, 0), Color(FUDGE, 0.54))
	page.draw_rect(river.grow_individual(6, 0, 6, 0), SUGAR)
	page.draw_rect(river, FUDGE)
	for i in 7:
		var x := river.position.x + 8 + i * (river.size.x - 16) / 6.0
		page.draw_dashed_line(Vector2(x, river.position.y + 3), Vector2(x, river.end.y - 3), Color("ad6945"), 3, 12)
	for crossing: Array in CastleMap.CROSSINGS:
		var center := point(Vector3(0, 0, 0.5 * (crossing[1] + crossing[3])))
		var half := Vector2(bank + 15, 16)
		page.draw_style_box(Look.box(TOFFEE, 8, 3), Rect2(center - half, half * 2.0))
		for step in 7:
			var here := center + Vector2(half.x * (step - 3) * 0.25, 0)
			page.draw_line(here - Vector2(0, 13), here + Vector2(0, 13), Color("a46035"), 2.0)
		if center.y < middle.y - 30:
			page.draw_style_box(Look.box(INK, 12, 0), Rect2(center - half, half * 2.0))
			page.draw_centred(Look.title, center, "TUNNEL", 24, Color.WHITE)
	for side in 2:
		_castle(side)
		_tools(side)


func _tools(side: int) -> void:
	# A bat on the opposite bank and a little barrel on your bank. A
	# charging pin's silhouette moves with it. Show the actual allegiance.
	var color := CastleArena.TEAMS[side]
	var pin := mode.place.pins[side]
	var bar := point(pin.front())
	page.draw_line(bar - Vector2(0, 21), bar + Vector2(0, 21), INK, 8, true)
	page.draw_style_box(Look.box(TOFFEE, 5, 3), Rect2(bar - Vector2(11, 15), Vector2(22, 30)))
	page.draw_line(bar - Vector2(0, 12), bar + Vector2(0, 12), color, 9, true)
	var gun := point(mode.place.cannons[side].global_position)
	var muzzle := gun + Vector2(-CastleMap.way(side), -0.33) * 16
	page.draw_circle(gun, 14, INK, true, -1, true)
	page.draw_circle(gun, 11, color, true, -1, true)
	page.draw_line(gun, muzzle, INK, 15, true)
	page.draw_line(gun, muzzle, TOFFEE, 9, true)
	page.draw_circle(muzzle, 6, INK, true, -1, true)
	page.draw_circle(muzzle, 4, SUGAR, true, -1, true)
	var spoon := point(mode.place.catapults[side].spoon())
	page.draw_line(spoon, spoon + Vector2(CastleMap.way(side), 0.56) * 24, INK, 10, true)
	page.draw_line(spoon, spoon + Vector2(CastleMap.way(side), 0.56) * 24, TOFFEE, 5, true)
	page.draw_circle(spoon, 13, INK, true, -1, true)
	page.draw_circle(spoon, 10, TOFFEE, true, -1, true)
	page.draw_circle(spoon, 7, FUDGE, true, -1, true)


func _castle(side: int) -> void:
	var color := CastleArena.TEAMS[side]
	var way := CastleMap.way(side)
	var gate := point(CastleMap.at(side, Vector3(CastleMap.WALL, 0, 0)))
	var half := Vector2(0.5 * (absf(gate.x - yard.get_center().x) * (CastleMap.LONG / CastleMap.WALL - 1) - 18), 69)
	var center := gate + Vector2(half.x * way, 0)
	var castle := Rect2(center - half, 2 * half)
	page.draw_style_box(Look.box(color, 15, 4), castle)
	page.draw_style_box(Look.box(color.lerp(SUGAR, 0.64), 8, 0), castle.grow(-10))
	# At the back of each gate the striped slice hides a second way in.
	var start := point(mode.place.walls[side].entrance.start_position)
	var finish := Vector2(gate.x + 10 * way, start.y)
	if mode.place.walls[side].is_open():
		var tip := Vector2(11 * way, 0)
		page.draw_line(start, finish, INK, 6, true)
		page.draw_colored_polygon(PackedVector2Array([finish + tip, finish - tip + Vector2(0, 11), finish - tip - Vector2(0, 11)]), INK)
	else:
		var here := 0.5 * (start + finish)
		var slice := Rect2(here - Vector2(33, 13), Vector2(66, 26))
		page.draw_style_box(Look.box(SUGAR, 6, 3), slice)
		page.draw_line(here - Vector2(30, 0), here + Vector2(30, 0), Color("db6c55"), 6)
	for offset in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var corner: Vector2 = center + offset * (half - Vector2.ONE * 3.0)
		page.draw_circle(corner, 14, INK, true, -1, true)
		page.draw_circle(corner, 11, SUGAR, true, -1, true)
		page.draw_circle(corner, 7, color, true, -1, true)
	var pillow := point(CastleMap.at(side, CastleMap.CUSHION))
	page.draw_circle(pillow, 23, INK, true, -1, true)
	page.draw_circle(pillow, 20, Look.SUN, true, -1, true)
	page.draw_circle(pillow, 18, color.darkened(0.24), true, -1, true)
	page.draw_texture_rect(Icons.get_icon("crown", Look.SUN), Rect2(pillow - Vector2.ONE * 16, Vector2.ONE * 32), false)
	var label := "BLUE" if side == 0 else "RED"
	page.draw_centred(Look.title, center + Vector2(0, 104), "%s   %d" % [label, mode.score[side]], 27, Color.WHITE, 9, INK)


func _pieces() -> void:
	var people: Array[Fighter] = []
	for fighter in mode.game.living():
		var at := point(fighter.global_position)
		if fighter.is_bot:
			page.draw_circle(at, 9, INK, true, -1, true)
			page.draw_circle(at, 6, CastleArena.TEAMS[fighter.team], true, -1, true)
		else:
			people.append(fighter)
	var used: Array[Rect2] = []
	var homes: Array[Vector2] = []
	for king in mode.kings:
		var at := point(king.global_position)
		if homes and at.distance_to(homes[0]) < 51.0:
			var x := homes[0].x + (51.0 if at.x > homes[0].x else -51.0)
			if x < yard.position.x + 25 or x > yard.end.x - 25:
				x = 2.0 * homes[0].x - x
			at.x = x
		homes.append(at)
		used.append(Rect2(at - Vector2.ONE * 25, Vector2.ONE * 50))
	for fighter in people:
		var at := point(fighter.global_position)
		var stamp := _space(at, used)
		used.append(stamp)
		var color := CastleArena.TEAMS[fighter.team]
		page.draw_line(at, stamp.get_center(), INK, 5.0, true)
		page.draw_circle(at, 6.5, INK, true, -1, true)
		page.draw_style_box(Look.box(color, 12, 4), stamp)
		page.draw_centred(Look.title, stamp.get_center(), "P%d" % (fighter.seat + 1), 24, Color.WHITE)
	# Always keep the two faces above the leader lines, even in a pileup.
	for king in mode.kings:
		var at := homes[king.side]
		page.draw_circle(at, 25, INK, true, -1, true)
		page.draw_circle(at, 23, CastleArena.TEAMS[king.side], true, -1, true)
		CastleScore.face(page, at, 16, king.side)


func _space(at: Vector2, used: Array[Rect2]) -> Rect2:
	var best := Rect2(at - BADGE * 0.5, BADGE)
	for offset in [Vector2(0, -28), Vector2(0, 37), Vector2(59, -4), Vector2(-59, -4), Vector2(59, -50), Vector2(-59, 50), Vector2(0, 70), Vector2(0, -70)]:
		best.position = (at + offset - BADGE * 0.5).clamp(yard.position + Vector2.ONE * 6, yard.end - BADGE - Vector2.ONE * 6)
		if not used.any(func(other: Rect2) -> bool: return other.intersects(best.grow(3))):
			break
	return best
