class_name Brand
extends Control
## The logo, drawn letter by letter so it can bounce.

const LINES := [
	{text = "TUMBLE", size = 172, y = 150.0, face = Color.WHITE, side = Color("84d9f4")},
	{text = "TAILS", size = 224, y = 335.0, face = Color("ffd53d"), side = Color("e9791c")},
]

var clock := 0.0
## Beats of the music so far, below zero without any. The letters take turns hopping to it.
var beat := Callable()


func _init() -> void:
	custom_minimum_size = Vector2(760, 400)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5
	rotation = -0.085


func _process(delta: float) -> void:
	clock += Tempo.real(delta)
	queue_redraw()


func _draw() -> void:
	var order := 0
	var letters: Array[Dictionary] = []
	var now: float = beat.call() if beat.is_valid() else -1.0
	var dance := clampf((clock - 1.2) / 1.0, 0.0, 1.0) if now >= 0.0 else 0.0
	for line: Dictionary in LINES:
		var total := 0.0
		for letter: String in line.text:
			total += Look.title.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, line.size).x + 4.0
		var x := (size.x - total) * 0.5
		for letter: String in line.text:
			var wide := Look.title.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, line.size).x
			var t := clampf((clock - 0.1 - order * 0.05) / 0.45, 0.0, 1.0)
			var bob := sin(clock * 1.7 - order * 0.55) * 4.0
			# In the air between two beats, down on the beat.
			if (int(now) + order) % 2 == 0:
				bob -= sin(fposmod(now, 1.0) * PI) * 15.0 * dance
			letters.append({
				letter = letter, size = line.size, face = line.face, side = line.side, wide = wide,
				at = Vector2(x + wide * 0.5, line.y + bob - (1.0 - Look.ease_back(t)) * 420.0),
				turn = sin(clock * 1.3 - order * 0.7) * 0.025 + (0.03 if order % 2 else -0.03)})
			x += wide + 4.0
			order += 1
	for pass_number in 4:
		for entry in letters:
			draw_set_transform(entry.at, entry.turn)
			var where := Vector2(-entry.wide * 0.5, 0)
			match pass_number:
				0:
					draw_string_outline(Look.title, where + Vector2(0, 26), entry.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, entry.size, 40, Color(Look.DEEP, 0.28))
				1:
					draw_string_outline(Look.title, where + Vector2(0, 14), entry.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, entry.size, 40, Look.INK)
					draw_string_outline(Look.title, where, entry.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, entry.size, 40, Look.INK)
				2:
					draw_string(Look.title, where + Vector2(0, 9), entry.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, entry.size, entry.side)
				3:
					draw_string(Look.title, where, entry.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, entry.size, entry.face)
	draw_set_transform(Vector2.ZERO)
	var star := Icons.get_icon("star", Color("ffdb3b"), 128)
	for place: Array in [[Vector2(26, 60), 70.0, 0.0], [Vector2(716, 250), 92.0, 2.0]]:
		var spin := sin(clock * 1.1 + place[1]) * 0.25
		draw_set_transform(place[0], spin, Vector2.ONE * (0.9 + 0.12 * sin(clock * 2.2 + place[2])))
		var half: float = place[1] * 0.5
		draw_texture_rect(Icons.get_icon("star", Look.INK, 128), Rect2(-half - 9, -half - 5, half * 2 + 18, half * 2 + 18), false)
		draw_texture_rect(star, Rect2(-half, -half, half * 2, half * 2), false)
	draw_set_transform(Vector2.ZERO)
