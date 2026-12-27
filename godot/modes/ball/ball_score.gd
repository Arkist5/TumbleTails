class_name BallScore
## What Paw Ball draws on the screen: the score, its own clock, the arrow to a ball you cannot see, and the big words.

const Waypoint = preload("res://modes/waypoint.gd")
const NAMES: Array[String] = ["Blueberries", "Strawberries"]
const INKED: Array[Color] = Look.SIDES

var mode: BallMode
var _pop: Array[float] = [9.0, 9.0]


func scored(team: int) -> void:
	_pop[team] = 0.0


func advance(delta: float) -> void:
	for team in 2:
		_pop[team] += delta


func draw(hud: Hud) -> void:
	if mode.game.phase == Match.Phase.INTRO:
		return
	_board(hud)
	if mode.stage == BallMode.Stage.GOAL and mode.goal_age < 2.3:
		_goal(hud)
	elif mode.stage == BallMode.Stage.DROP and mode.game.phase == Match.Phase.FIGHT:
		_drop(hud)


func _board(hud: Hud) -> void:
	var middle := Vector2(hud.size.x * 0.5, 64)
	for team in 2:
		var way := -1.0 if team == 0 else 1.0
		var pop := 1.0 + 0.55 * maxf(0.0, 1.0 - _pop[team] / 0.5) * absf(sin(_pop[team] * 14.0))
		var plate := Rect2(middle + Vector2(way * 172 - 92, -46), Vector2(184, 92))
		hud.draw_style_box(Look.box(Look.INK, 28, 0), Rect2(plate.position + Vector2(0, 7), plate.size))
		hud.draw_style_box(Look.box(INKED[team], 28, 5), plate)
		var at := plate.get_center() + Vector2(way * 34, 0)
		hud.outlined(Look.title, at, str(mode.score[team]), int(78 * pop), Color.WHITE, 16)
		_faces(hud, team, Vector2(plate.get_center().x - way * 42, plate.get_center().y))
		_pips(hud, team, Vector2(plate.get_center().x, plate.end.y + 17))
	var clock := Rect2(middle - Vector2(78, 40), Vector2(156, 80))
	hud.plate(clock, Look.SUN if mode.golden else Look.CREAM)
	if mode.golden:
		hud.words(Look.title, middle + Vector2(0, -13), "GOLDEN", 32, Look.INK)
		hud.words(Look.title, middle + Vector2(0, 16), "GOAL", 32, Look.INK)
	else:
		var left := maxi(0, ceili(mode.game.clock))
		hud.words(Look.title, middle, "%d:%02d" % [left / 60, left % 60], 54, Look.CORAL if left <= 15 else Look.INK)


## Who plays for this side: a person's badge, or a little ball for bots.
func _faces(hud: Hud, team: int, at: Vector2) -> void:
	var people := mode.game.fighters.filter(func(fighter: Fighter) -> bool: return fighter.team == team and not fighter.is_bot)
	if people.is_empty():
		hud.draw_texture_rect(Icons.get_icon("paw", Color(1, 1, 1, 0.9)), Rect2(at - Vector2(27, 27), Vector2(54, 54)), false)
		return
	for index in people.size():
		var fighter: Fighter = people[index]
		var y := at.y + (index - (people.size() - 1) * 0.5) * 38.0
		var tag := Rect2(at.x - 29, y - 17, 58, 34)
		hud.draw_style_box(Look.box(INKED[team].darkened(0.3), 12, 4), tag)
		hud.words(Look.title, tag.get_center(), "P%d" % (fighter.seat + 1), 24, Color.WHITE)


func _pips(hud: Hud, team: int, at: Vector2) -> void:
	var most := mode.target()
	if most > 7:
		return
	for index in most:
		var spot := at + Vector2((index - (most - 1) * 0.5) * 26.0, 0)
		var won := index < mode.score[team]
		var pop := 1.0 + (1.4 * maxf(0.0, 1.0 - _pop[team] / 0.5) if won and index == mode.score[team] - 1 else 0.0)
		hud.draw_circle(spot, 11.0 * pop, Look.INK, true, -1, true)
		hud.draw_circle(spot, 7.5 * pop, Look.SUN if won else Color("6b7690"), true, -1, true)


func _goal(hud: Hud) -> void:
	var t := mode.goal_age
	var pop := Look.ease_back(clampf(t / 0.26, 0.0, 1.0)) * (1.0 - smoothstep(2.1, 2.3, t))
	var beat := 1.0 + 0.05 * sin(t * 17.0)
	var tint := INKED[mode.goal_team].lerp(Color.WHITE, 0.12)
	hud.draw_set_transform(Vector2(hud.size.x * 0.5, hud.size.y * 0.215), -0.035, Vector2.ONE * maxf(0.01, pop) * beat)
	hud.outlined(Look.title, Vector2(0, 14), mode.goal_word, 190, Look.INK, 50)
	hud.outlined(Look.title, Vector2.ZERO, mode.goal_word, 190, tint, 44)
	if mode.goal_line:
		hud.outlined(Look.title, Vector2(0, 128), mode.goal_line, 66, Color.WHITE, 24)
	hud.draw_set_transform(Vector2.ZERO)


func _drop(hud: Hud) -> void:
	if mode.golden and mode.golden_age < 2.4:
		var pop := Look.ease_back(clampf(mode.golden_age / 0.26, 0.0, 1.0))
		hud.draw_set_transform(Vector2(hud.size.x * 0.5, hud.size.y * 0.23), -0.03, Vector2.ONE * maxf(0.01, pop))
		hud.outlined(Look.title, Vector2(0, 11), "Golden goal!", 150, Look.INK, 42)
		hud.outlined(Look.title, Vector2.ZERO, "Golden goal!", 150, Look.SUN, 36)
		hud.outlined(Look.title, Vector2(0, 108), "The next one wins", 54, Color.WHITE, 20)
		hud.draw_set_transform(Vector2.ZERO)


## In pursuit, find the ball. In striking distance, find the goal to attack.
func arrows(hud: Hud, seat: int) -> void:
	var pins := Waypoint.new(hud)
	var here := mode.ball.get_global_transform_interpolated().origin
	var at := pins.visible_at(here)
	if not at.is_finite():
		pins.point_to(here, "ball", Look.SUN)
		return
	if here.y > 3.4:
		var beat := 1.0 + 0.1 * sin(Time.get_ticks_msec() * 0.012)
		pins.chevron(pins.fit(at + Vector2(0, 62), Vector2(30, 30)), Vector2.DOWN, beat)
		return
	if seat < 0:
		return
	var me := mode.game.fighters[seat]
	if me.is_bot or mode.game.fallen.has(me) or me.center().distance_squared_to(here) > 16.0:
		return
	var goal := Vector3(ParkMap.goal_way(me.team) * ParkMap.line, ParkMap.bar * 0.5, 0)
	if not pins.visible_at(goal).is_finite():
		pins.point_to(goal, "ring", INKED[me.team])
