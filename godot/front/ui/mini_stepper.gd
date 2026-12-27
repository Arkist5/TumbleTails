class_name MiniStepper
extends Stepper
## The compact stepper under the animal grid.


func _init(what := "", options: Array[String] = []) -> void:
	super(what, options, 0, 520.0)
	custom_minimum_size = Vector2(520, 58)
	size = custom_minimum_size


func _draw() -> void:
	var row := Rect2(Vector2.ZERO, size)
	draw_style_box(Look.box(Look.SUN if focused else Color("e6eef0"), 22, 4 if focused else 0), row.grow(1.0 + 2.0 * _bump if focused else 0.0))
	draw_string(Look.strong, Vector2(22, size.y * 0.5 + 10), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Look.INK)
	var middle := Vector2(size.x * 0.66, size.y * 0.5)
	for way in [-1, 1]:
		var push: float = 6.0 * _bump * way if _side == way else 0.0
		var can_step := wrap or names.size() <= 2 or (value > minimum if way < 0 else value < top())
		var tint := Look.INK if can_step else Color(Look.INK, .24)
		draw_texture_rect(Icons.get_icon("left" if way < 0 else "right"), Rect2(middle.x + way * 142.0 - 14 + push, middle.y - 14, 28, 28), false, tint)
	var words := names[value]
	var wide := Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string(Look.title, Vector2(middle.x - wide * 0.5, middle.y + 10), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Look.INK)
