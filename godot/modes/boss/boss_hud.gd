class_name BossHud
extends RefCounted
## What Boss Bash draws over the fight: his name and three bars, the hearts, the arrow to the soft
## spot, and a few big words.

const Waypoint = preload("res://modes/waypoint.gd")
const RED := Color("ff4d5e")
const PALE := Color("ffb8a8")
const HELP := Color("9df07a")

var mode: BossMode
var _shown := 1.0
var _lag := 1.0
var _hit := 9.0
var _heart_age := 9.0
var _gift_age := 9.0
var _time := 0.0
var _words: Array[Dictionary] = []
var _big: Array = []
var _line := ""
var _line_age := 9.0
var _bigs := 0
var _was := 0


func _init(of: BossMode) -> void:
	mode = of


func reset() -> void:
	_shown = 0.0
	_lag = 1.0
	_hit = 9.0
	_heart_age = 9.0
	_gift_age = 9.0
	_words.clear()
	_big.clear()
	_line_age = 9.0


func shout(text: String, at: Vector3, colour: Color) -> void:
	_words.append({text = text, at = at, colour = colour, age = 0.0})


func speak(words: String) -> void:
	_line = words
	_line_age = 0.0


func ouch(_by: Fighter, _amount: float) -> void:
	_hit = 0.0


func lost_heart() -> void:
	_heart_age = 0.0


func gift() -> void:
	_gift_age = 0.0


func big(text: String, colour: Color) -> void:
	_big = [text, colour]


func draw(hud: Hud) -> void:
	# Drawn once a frame, so this is where its clock runs.
	var now := Time.get_ticks_usec()
	var delta := minf((now - _was) / 1e6, 0.1)
	_was = now
	_time += delta
	_hit += delta
	_heart_age += delta
	_gift_age += delta
	_line_age += delta
	for index in range(_words.size() - 1, -1, -1):
		_words[index].age += delta
		if _words[index].age > 1.25:
			_words.remove_at(index)
	var phase := mode.game.phase
	if phase == Match.Phase.INTRO or phase == Match.Phase.DONE:
		return
	if _big:
		hud.say(_big[0], 2.0, "", _big[1])
		_big = []
	_bar(hud, delta)
	_hearts(hud)
	if phase == Match.Phase.FIGHT:
		_clock(hud)


## World callouts use this viewer's camera. Reading the same shout in two
## pictures must not make it disappear twice as quickly.
func draw_in(hud: Hud, seat: int) -> void:
	var phase := mode.game.phase
	if phase == Match.Phase.INTRO or phase == Match.Phase.DONE:
		return
	var pins := Waypoint.new(hud)
	if phase == Match.Phase.FIGHT:
		_arrow(pins)
		_mice(pins, seat)
		_helping(pins, seat)
	_shouts(pins)
	_bubble(pins)


func _bar(hud: Hud, delta: float) -> void:
	var boss := mode.boss
	var share := boss.hp / boss.full if not boss.act is BossSlump and not boss.done else 0.0
	_shown = move_toward(_shown, share, delta * (1.2 if share > _shown else 5.0))
	_lag = _shown if _lag < _shown else move_toward(_lag, _shown, delta * 0.35) if _hit > 0.5 else _lag
	var wide := minf(860.0, hud.size.x * 0.5)
	var shake := Vector2(sin(_time * 70.0), cos(_time * 57.0)) * 7.0 * maxf(0.0, 1.0 - _hit * 5.0)
	var bar := Rect2(Vector2(hud.size.x * 0.5 - wide * 0.5, 66) + shake, Vector2(wide, 38))
	hud.draw_style_box(Look.box(Look.INK, 19, 0), bar.grow(5))
	hud.draw_style_box(Look.box(Color("3b3560"), 15, 0), bar)
	var colour: Color = [Color("ffb52e"), Color("ff7a35"), Color("ff3f55")][boss.phase - 1]
	for layer: Array in [[_lag, PALE], [_shown, colour]]:
		var long: float = bar.size.x * layer[0]
		if long > 6.0:
			var fill := Rect2(bar.position, Vector2(maxf(long, 26.0), bar.size.y))
			hud.draw_style_box(Look.box(Color.WHITE if _hit < 0.07 else layer[1], 15, 0), fill)
	if _shown > 0.05:
		hud.draw_style_box(Look.box(Color(1, 1, 1, 0.28), 5, 0), Rect2(bar.position + Vector2(14, 6), Vector2(maxf(4.0, bar.size.x * _shown - 28), 8)))
	hud.outlined(Look.title, Vector2(hud.size.x * 0.5, 40) + shake, "Grumblegear", 50, Color.WHITE, 18)
	# One little key for every time he still has to be wound down.
	for i in 3:
		var at := Vector2(hud.size.x * 0.5 + (i - 1) * 46.0, 126)
		var gone := i < boss.phase - 1 or boss.done
		hud.draw_circle(at, 14, Look.INK, true, -1, true)
		hud.draw_circle(at, 9.5, Color("6b6590") if gone else (colour if i == boss.phase - 1 else Look.SUN), true, -1, true)


static func _heart(hud: Hud, middle: Vector2, big_: float, fill: Color) -> void:
	for layer: Array in [[1.24, Look.INK], [1.0, fill]]:
		var r: float = big_ * layer[0]
		var points := PackedVector2Array()
		for i in 28:
			var t := i * TAU / 28.0
			points.append(middle + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 17.0)
		hud.draw_colored_polygon(points, layer[1])
	if fill == RED:
		hud.draw_circle(middle + Vector2(-0.42, -0.38) * big_, big_ * 0.17, Color(1, 1, 1, 0.75), true, -1, true)


func _hearts(hud: Hud) -> void:
	var at := Vector2(66, 62)
	# Six in a row, more than that in two rows of the same length.
	var row := mode.most if mode.most <= 6 else ceili(mode.most * 0.5)
	for i in mode.most:
		var middle := at + Vector2(i % row, i / row) * Vector2(58, 54)
		var full := i < mode.hearts
		var size := 24.0
		if full and mode.hearts == 1:
			size *= 1.0 + 0.18 * maxf(0.0, sin(_time * 9.0))
		if i == mode.hearts and _heart_age < 0.6:
			# The one that just went: swells, and is gone.
			var u := _heart_age / 0.6
			_heart(hud, middle + Vector2(0, -30.0 * u), size * (1.0 + 0.9 * u), Color(RED.lerp(Color.WHITE, 0.6), 1.0))
			continue
		if full and i == mode.hearts - 1 and _gift_age < 0.7:
			size *= 1.0 + 0.8 * sin(_gift_age / 0.7 * PI)
		_heart(hud, middle, size, RED if full else Color("5b5680"))


func _clock(hud: Hud) -> void:
	hud.outlined(Look.title, Vector2(hud.size.x - 100, 46), BossMode.clock_text(mode.time), 54, Color.WHITE, 18)
	if mode.best_time > 0.0:
		hud.outlined(Look.title, Vector2(hud.size.x - 100, 92), "Best %s" % BossMode.clock_text(mode.best_time), 30, Look.SUN if mode.time < mode.best_time else Color("b9b4d8"), 13)


## When he's open, point at the actual weak part instead of his middle.
func _arrow(pins: Waypoint) -> void:
	var boss := mode.boss
	if boss.done or not boss.rig.visible:
		return
	var act := boss.act
	if act == null or act.weak.is_empty() or act.tough or act.budget <= 0.0 or act.since < 0.12:
		var middle := boss.rig.global_position + Vector3.UP * 1.8
		if not pins.visible_at(middle).is_finite():
			pins.point_to(middle, "boss", Look.CORAL)
		return
	var weak := act.weak_at()
	var target := pins.visible_at(weak)
	if not target.is_finite():
		pins.point_to(weak, "bonk", Look.SUN)
		return
	# Let the impact itself show the hit. At close range the button may
	# share its exact screen position with the hand or face of the hitter.
	if _hit < 0.25:
		return
	var hud := pins.hud
	var teach := boss.openings <= 2 and not act is BossSlump and _words.is_empty()
	var half := Vector2(106, 78) if teach else Vector2(47, 52)
	var lift := 90.0 + 12.0 * absf(sin(_time * 7.0))
	var label := pins.caption(target, lift + (32.0 if teach else 0.0), half)
	var at := label + Vector2(0, 32 if teach else 0)
	if teach:
		hud.outlined(Look.title, label - Vector2(0, 36), "Bonk!", 48, Color.WHITE, 17)
	if absf(at.x - target.x) > 32.0:
		pins.badge(at, (target - at).normalized(), "bonk", Look.SUN)
		return
	var tip := at + Vector2(0, 21)
	for layer: Array in [[8.0, Look.INK], [0.0, Look.SUN if fmod(_time, 0.3) < 0.2 else Color.WHITE]]:
		var g: float = layer[0]
		hud.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, g * 1.3), tip + Vector2(-27 - g, -27 - g * 0.5), tip + Vector2(27 + g, -27 - g * 0.5)]), layer[1])
		hud.draw_rect(Rect2(tip + Vector2(-10 - g, -50 - g), Vector2(20 + g * 2, 25 + g)), layer[1])


## What to do with a mouse, until they have done it twice.
func _mice(pins: Waypoint, seat: int) -> void:
	if mode.boss.mice_hits >= 2:
		return
	var me := mode.game.fighters[seat] if seat >= 0 else null
	if me and (me.is_limp() or me.is_bot or mode.game.fallen.has(me)):
		return
	for fighter in mode.game.living():
		if not fighter.is_bot and (seat < 0 or seat == fighter.seat) and fighter.holding() is BossMouse:
			var at := pins.visible_at(fighter.center())
			if at.is_finite():
				pins.hud.outlined(Look.title, pins.caption(at, 190.0, Vector2(210, 44)), "Throw it at him!", 46, Look.SUN, 17)
			return
	# One prompt for the nearest visible mouse, even when a whole pack turns.
	var nearest := Vector2.INF
	var least := INF
	var from := me.center() if me else mode.boss.rig.global_position
	for mouse in mode.boss.arena.mice:
		if mouse.state == BossMouse.State.TURNED and mouse.held_by() == null and mouse.global_position.z > mode.boss.rig.position.z + 1.5:
			var at := pins.visible_at(mouse.global_position)
			var far := from.distance_squared_to(mouse.global_position)
			if at.is_finite() and far < least:
				nearest = at
				least = far
	if nearest.is_finite():
		var here := pins.caption(nearest, 94.0 + 8.0 * absf(sin(_time * 7.0)), Vector2(92, 42))
		pins.hud.outlined(Look.title, here, "Grab!", 44, Color.WHITE, 17)


## Around somebody a friend is helping up: how far along.
func _helping(pins: Waypoint, seat: int) -> void:
	var me := mode.game.fighters[seat] if seat >= 0 else null
	var can_help := me == null or not (me.is_limp() or me.is_bot or mode.game.fallen.has(me))
	for fighter in mode.game.living():
		if fighter.is_bot or fighter.state != Fighter.State.KNOCKED_OUT:
			continue
		var with_help := mode.helped.has(fighter)
		var needs_me := can_help and not with_help and mode.game.setup.people.size() > 1 and seat != fighter.seat
		var at := pins.visible_at(fighter.center())
		if not at.is_finite():
			if needs_me:
				pins.point_to(fighter.center(), "hug", HELP)
			continue
		at = pins.fit(at, Vector2(76, 76))
		var share := 1.0 - clampf(fighter.hurt.ko_left / maxf(fighter.hurt.ko_total, 0.1), 0.0, 1.0)
		pins.hud.draw_arc(at, 62, 0, TAU, 40, Look.INK, 18, true)
		pins.hud.draw_arc(at, 62, -PI * 0.5, -PI * 0.5 + TAU * share, 40, HELP if with_help else Color.WHITE, 10, true)
		if needs_me:
			var offset := 98.0 if at.y < pins.pane.end.y - 165.0 else -98.0
			pins.hud.outlined(Look.title, pins.fit(at + Vector2(0, offset), Vector2(78, 38)), "Help!", 40, HELP, 15)


## What he says, beside his head.
func _bubble(pins: Waypoint) -> void:
	const LONG := 2.1
	if _line_age > LONG or not mode.boss.rig.visible:
		return
	var head := pins.visible_at(mode.boss.rig.head_middle())
	if not head.is_finite():
		return
	var hud := pins.hud
	var pop := Look.ease_back(clampf(_line_age / 0.18, 0.0, 1.0)) * (1.0 - smoothstep(LONG - 0.15, LONG, _line_age))
	var letters := 30 if pins.pane.size.x < 1200.0 else 36
	var wide := Look.title.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 56.0
	var side := 1.0 if head.x < pins.pane.get_center().x else -1.0
	var want := head + Vector2(side * (wide * 0.5 + 120.0), -40.0)
	var half := Vector2(wide * 0.56 + 48.0, 58)
	var at := pins.fit(want, half)
	# In a narrow view a long line may not fit beside his face.
	var beside := absf(at.x - head.x) > wide * 0.5 + 70.0
	var up := 1.0 if head.y > pins.pane.position.y + 356.0 else -1.0
	if not beside or not pins.clear_for(at, half):
		beside = false
		half = Vector2(wide * 0.56 + 12.0, 84.0)
		at = pins.fit(head - Vector2(0, up * 136.0), half)
		if not pins.clear_for(at, half):
			up *= -1.0
			at = pins.fit(head - Vector2(0, up * 136.0), half)
			if not pins.clear_for(at, half) or absf(at.y - head.y) < 104.0:
				return
	hud.draw_set_transform(at, side * -0.03, Vector2.ONE * maxf(pop, 0.01))
	if beside:
		var edge := -side * wide * 0.5
		hud.draw_colored_polygon(PackedVector2Array([Vector2(edge - side * 40, 26), Vector2(edge + side * 8, -14), Vector2(edge + side * 8, 24)]), Look.INK)
	else:
		var x := clampf(head.x - at.x, -wide * 0.4, wide * 0.4)
		hud.draw_colored_polygon(PackedVector2Array([Vector2(x, up * 64), Vector2(x - 26, 0), Vector2(x + 26, 0)]), Look.INK)
	hud.plate(Rect2(-wide * 0.5, -32, wide, 64))
	hud.words(Look.title, Vector2.ZERO, _line, letters, Look.INK)
	hud.draw_set_transform(Vector2.ZERO)


func _shouts(pins: Waypoint) -> void:
	var hud := pins.hud
	var letters := 56 if pins.pane.size.x < 1200.0 else 68
	for word: Dictionary in _words:
		var spot := pins.visible_at(word.at)
		if not spot.is_finite():
			continue
		var pop := Look.ease_back(clampf(word.age / 0.2, 0.0, 1.0)) * (1.0 - smoothstep(1.05, 1.25, word.age))
		var wide := Look.title.get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		var at := pins.caption(spot, 68.0 + 46.0 * word.age, Vector2(wide * 0.56 + 34.0, 64))
		hud.draw_set_transform(at, -0.05, Vector2.ONE * maxf(pop, 0.01))
		hud.outlined(Look.title, Vector2.ZERO, word.text, letters, word.colour, 22)
		hud.draw_set_transform(Vector2.ZERO)
