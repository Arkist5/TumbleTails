class_name MovesCard
## The table of moves for one device, drawn on any page.

const ROWS := [
	["Move", &"stick"], ["Run", &"run"], ["Jump", &"jump"], ["Punch, throw", &"punch"], ["Haymaker", &"hold_punch"],
	["Kick", &"kick"], ["Headbutt", &"headbutt"], ["Grab, hang on", &"grab"], ["Block", &"guard"], ["Emotes", &"emotes"],
]
const ROW := 58.0

## Whether whoever plays right now turns a camera of their own.
static var camera := false


static func height() -> float:
	return _rows().size() * ROW + 112.0


static func _rows() -> Array:
	return ROWS + ([["Turn the camera", &"look"]] if camera else [])


static func draw(on: Screen, rect: Rect2, device: Device, title: String, colour := Look.INK) -> void:
	on.draw_card(rect)
	on.draw_centred(Look.title, Vector2(rect.get_center().x, rect.position.y + 48), title, 38, colour)
	var y := rect.position.y + 112.0
	for row: Array in _rows():
		on.draw_string(Look.strong, Vector2(rect.position.x + 34, y + 9), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Look.INK)
		var name := _cap(device, row[1])
		var middle := Vector2(rect.end.x - 34 - Glyphs.width(name, 44) * 0.5, y)
		if rect.size.x > 710:
			var start := rect.position.x + 59 + Look.strong.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			var end := middle.x - Glyphs.width(name, 44) * 0.5 - 23
			on.draw_dashed_line(Vector2(start, y + 4), Vector2(end, y + 4), Color(Look.MUTED, 0.32), 3, 5)
		if device.is_pad():
			Glyphs.draw(on, middle, name, 44)
		else:
			Glyphs.draw_key(on, middle, name, 44)
		y += ROW


static func _cap(device: Device, button: StringName) -> String:
	match button:
		&"stick":
			return "Left stick" if device.is_pad() else ("W A S D" if device.index == 0 else "Arrows")
		&"look":
			return "Right stick" if device.is_pad() else ("Q  R" if device.index == 0 else "U  P")
		&"emotes":
			return "D-pad" if device.is_pad() else ("1 2 3 4" if device.index == 0 else "7 8 9 0")
		&"run":
			return "LT" if device.is_pad() else ("Left Shift" if device.index == 0 else "Right Shift")
		&"hold_punch":
			return "Hold " + device.cap(&"punch")
	return device.cap(button)
