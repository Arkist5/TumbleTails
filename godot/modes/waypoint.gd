extends RefCounted
## Objective markers for one view, for one draw. Coordinates are always HUD coordinates.
## Leave the rim to player portraits and a strip at the top to the score.

const RADIUS := 30.0
const TIP := 53.0
const GAP := 102.0

var hud: Hud
var pane: Rect2
var rail: Rect2
var _pinned := PackedVector2Array()
var _captions: Array[Rect2] = []


func _init(canvas: Hud) -> void:
	hud = canvas
	pane = hud.area()
	rail = pane.grow_individual(-166, -268, -166, -166)
	# The big match clock appears below the portraits in the last 15 seconds.
	# Keep the crown or bomb's own countdown distinct from it.
	if hud.game and not hud.game.mode.own_score and hud.game.clock <= 15.0 and not hud.game.sudden:
		_captions.append(Rect2(hud.size.x * 0.5 - 88, 110, 176, 132))
		if pane.size.x == hud.size.x:
			rail = rail.grow_side(SIDE_TOP, -32)


## Leave room for the actual player's head as well as the name above it.
## A hat close to a split camera is much larger than the same hat on the
## other side of a shared shot. Measure the silhouette in this pane.
func protect(hero: Fighter) -> void:
	var head := Anatomy.head(hero)
	var depth := -hud.camera.to_local(head).z
	if depth <= .72:
		return
	var centre := hud.project(head)
	var unit := pane.size.y / (2.*depth*tan(deg_to_rad(hud.camera.fov)*.5))
	var radius := clampf(unit*.64,29.,149.)
	var top := radius + hero.skin.hat_height()*unit
	var face := Rect2(centre-Vector2(radius,top), Vector2(2.*radius,top+radius*1.24))
	if pane.intersects(face):
		_captions.append(face)


## A projection behind the camera can land anywhere, even in the other player's view.
## Never clamp that to a plausible-looking world position.
func visible_at(point: Vector3) -> Vector2:
	if not point.is_finite() or hud.is_behind(point):
		return Vector2.INF
	var at := hud.project(point)
	return at if pane.grow_individual(-24, -152, -24, -30).has_point(at) else Vector2.INF


## Make room for the whole word, including its outline and bounce.
func fit(at: Vector2, half: Vector2) -> Vector2:
	var clear := pane.grow_individual(-16, -150, -16, -28)
	return at.clamp(clear.position + half, clear.end - half)


## Prefer space above the action. Next to the scoreboard, move the words
## to one side so they won't come down over the animal's head.
func above(at: Vector2, lift: float, half: Vector2) -> Vector2:
	var want := at - Vector2(0, lift)
	if want.y - half.y < pane.position.y + 150.0:
		want.x += (half.x + 66.0) * (1.0 if at.x < pane.get_center().x else -1.0)
	return fit(want, half)


## A last-second number must stay readable even when the carriers collide.
## First clear the names above the animal. If the scoreboard is in the way,
## try either side. Leave the earlier number where it is.
func caption(at: Vector2, lift: float, half: Vector2) -> Vector2:
	var desired := fit(at - Vector2(0, lift), half)
	var names := hud.names()
	var best := desired
	var least := INF
	var options := PackedVector2Array()
	# At the top, start to the side of the object itself. Clamping may
	# already have moved the number away from its spot once.
	if desired.y + half.y > at.y - 24.0:
		var side := 1.0 if at.x < pane.get_center().x else -1.0
		options.append(desired + Vector2(side * (half.x + 53.0), 0))
		options.append(desired - Vector2(side * (half.x + 53.0), 0))
	options.append(desired)
	# The first caption may be a whole word and the second a single digit.
	# Find the actual free boundary, especially for a carrier against the seam.
	for old in _captions + names:
		if not Rect2(desired - half, half * 2.0).intersects(old):
			continue
		var left := Vector2(old.position.x - half.x - 10.0, desired.y)
		var right := Vector2(old.end.x + half.x + 10.0, desired.y)
		var nearer_left := desired.x < old.get_center().x
		options.append(left if nearer_left else right)
		options.append(right if nearer_left else left)
	var aside := Vector2(half.x + 74.0, 0)
	options.append(desired + aside)
	options.append(desired - aside)
	for option in options:
		var here := fit(option, half)
		var box := Rect2(here - half, half * 2.0)
		for plate in names:
			if box.intersects(plate):
				here.y = minf(here.y, plate.position.y - half.y - 6.0)
		here = fit(here, half)
		box.position = here - half
		var cost := 0.0
		for plate in names:
			cost += box.intersection(plate).get_area()
		for other in _captions:
			cost += box.intersection(other).get_area() * 4.0
		if cost < least:
			best = here
			least = cost
		if cost == 0.0:
			break
	_captions.append(Rect2(best - half, half * 2.0))
	return best


## Optional speech and decorations yield to controls and combat instructions.
func clear_for(at: Vector2, half: Vector2) -> bool:
	var area := Rect2(at - half, half * 2.0)
	for taken in _captions:
		if area.intersects(taken):
			return false
	for name in hud.names():
		if area.intersects(name):
			return false
	return true


## A small bounce for objects the player can already see.
func chevron(at: Vector2, way: Vector2, scale := 1.0) -> void:
	var side := way.orthogonal()
	for layer: Array in [[24.0, Look.INK], [16.0, Look.SUN]]:
		var r: float = layer[0] * scale
		var base := at - way * r * 0.5
		hud.draw_colored_polygon(PackedVector2Array([at + way * r, base + side * r, base - side * r]), layer[1])


## Two kings or two bombs can point in almost the same direction. Slide the second
## along its edge, keeping the arrow pointed the right way.
func edge_at(point: Vector3) -> Vector2:
	var at := hud.edge(point, rail)
	var vertical := is_equal_approx(at.x, rail.position.x) or is_equal_approx(at.x, rail.end.x)
	return separate(at, Vector2.DOWN if vertical else Vector2.RIGHT, rail)


func separate(at: Vector2, along: Vector2, bounds: Rect2) -> Vector2:
	var spot := at
	for step in [0, 1, -1, 2, -2]:
		spot = (at + along * (GAP * step)).clamp(bounds.position, bounds.end)
		var free := true
		for old in _pinned:
			if old.distance_squared_to(spot) < GAP * GAP - 1.0:
				free = false
				break
		if free:
			break
	_pinned.append(spot)
	return spot


## A pin to the side the player needs to turn to. Empty icon leaves room for a custom face.
func point_to(point: Vector3, icon: String, tint: Color, count := 0) -> Vector2:
	if not point.is_finite():
		return Vector2.INF
	var spot := edge_at(point)
	badge(spot, hud.bearing(point), icon, tint)
	if count > 0:
		var inset := Vector2(-1.0 if spot.x > pane.get_center().x else 1.0, -1.0 if spot.y > pane.get_center().y else 1.0)
		var digit := spot + inset * 24.0
		hud.draw_circle(digit, 23, Look.INK, true, -1, true)
		hud.words(Look.title, digit, str(count), 34, Color.WHITE)
	return spot


func badge(spot: Vector2, way: Vector2, icon: String, tint: Color) -> void:
	if way.is_zero_approx():
		way = Vector2.DOWN
	var side := way.orthogonal()
	for inset: float in [0.0, 5.0]:
		var fill := Look.INK if inset == 0.0 else tint
		var base := spot + way * 16.0
		var across := side * (24.0 - inset * 1.5)
		hud.draw_colored_polygon(PackedVector2Array([spot + way * (TIP - inset * 2.0), base + across, base - across]), fill)
		hud.draw_circle(spot, RADIUS - inset, fill, true, -1, true)
	if icon:
		var ink := Color.WHITE if tint.get_luminance() < 0.6 else Look.INK
		hud.draw_texture_rect(Icons.get_icon(icon, ink), Rect2(spot - Vector2(17, 17), Vector2(34, 34)), false)
