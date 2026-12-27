class_name ReplaySign
extends Control
## The badge, the picture bars and the quick stripes that sweep across on the way in and out.

const COVER := 0.2
const HOLD := 0.05
const AWAY := 0.24
const BAR := 58.0

var progress := 0.0
var _sweep := 99.0
var _on := false
var _shown := 0.0
var _clock := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func sweep() -> void:
	_sweep = 0.0
	show()


## The stripes hide the whole picture, so whatever is behind them may change.
func is_covered() -> bool:
	return _sweep >= COVER


func show_badge(on: bool) -> void:
	_on = on
	progress = 0.0
	_clock = 0.0
	_shown = 1.0 if on else 0.0
	if on:
		show()


func _process(delta: float) -> void:
	if not visible:
		return
	# The frame that swaps the scene may be long; the stripes wait for it.
	var step := minf(Tempo.real(delta), 0.025)
	_sweep += step
	_clock += step
	queue_redraw()
	if not _on and _sweep > COVER + HOLD + AWAY:
		hide()


func _draw() -> void:
	if _shown > 0.0:
		_draw_badge()
	if _sweep < COVER + HOLD + AWAY:
		_draw_stripes()


func _draw_badge() -> void:
	draw_rect(Rect2(0, 0, size.x, BAR), Look.DEEP)
	draw_rect(Rect2(0, size.y - BAR, size.x, BAR), Look.DEEP)
	var line := size.y - BAR
	draw_rect(Rect2(0, line, size.x, 5), Color("375079"))
	draw_rect(Rect2(0, line, size.x * progress, 5), Look.SUN)
	var fade := smoothstep(Replay.DEAF, Replay.DEAF + 0.15, _clock)
	if fade > 0.0:
		var words := "Press any button to skip"
		var span := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x
		draw_string(Look.title, Vector2((size.x - span) * 0.5, size.y - 15), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, Color(Look.CREAM, fade))
	var pop := Look.ease_back(clampf((_clock - 0.12) / 0.26, 0.0, 1.0))
	if pop <= 0.0:
		return
	draw_set_transform(Vector2(196, BAR + 62), -0.045, Vector2.ONE * pop)
	var plate := Rect2(-142, -39, 284, 78)
	draw_style_box(Look.box(Look.INK, 26, 0), Rect2(plate.position + Vector2(0, 7), plate.size))
	draw_style_box(Look.box(Look.SUN, 26, 5), plate)
	# Two arrows running backward.
	var slide := 4.0 * sin(_clock * 5.0)
	for index in 2:
		var x := -112.0 + index * 24.0 - slide * (1.0 - index * 0.4)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 24, -19), Vector2(x + 24, 19)]), Look.CORAL)
	var wide := Look.title.get_string_size("REPLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	draw_string(Look.title, Vector2(34 - wide * 0.5, 16), "REPLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Look.INK)
	draw_set_transform(Vector2.ZERO)


func _draw_stripes() -> void:
	var lean := size.y * 0.35
	var wide := size.x + lean
	var front: float
	var back: float
	if _sweep < COVER + HOLD:
		var t := clampf(_sweep / COVER, 0.0, 1.0)
		front = lerpf(-0.12, 1.12, t * t * (3.0 - 2.0 * t))
		back = -0.3
	else:
		var t := clampf((_sweep - COVER - HOLD) / AWAY, 0.0, 1.0)
		front = 1.4
		back = lerpf(-0.12, 1.12, t * t * (3.0 - 2.0 * t))
	# Ink edge, teal band, then the sunny cloth, the same on both ends.
	for band: Array in [[0.0, Look.INK], [0.012, Look.TEAL], [0.055, Look.INK], [0.067, Look.SUN]]:
		var left: float = (back + band[0]) * wide - lean
		var right: float = (front - band[0]) * wide - lean
		if right > left:
			draw_colored_polygon(PackedVector2Array([Vector2(left + lean, 0), Vector2(right + lean, 0), Vector2(right, size.y), Vector2(left, size.y)]), band[1])
