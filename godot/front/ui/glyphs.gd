class_name Glyphs
## Pictures of buttons: coloured circles for a gamepad's face, dark caps for keys and triggers.


## Draws one button centred on `at` and returns how wide it is.
static func draw(on: CanvasItem, at: Vector2, name: String, size := 44.0) -> float:
	var font := Look.title
	if Look.FACE.has(name) and name.length() == 1 and _pad_style:
		on.draw_circle(at + Vector2(0, size * 0.07), size * 0.5, Look.INK, true, -1.0, true)
		on.draw_circle(at, size * 0.47, Look.FACE[name], true, -1.0, true)
		var text_size := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.66))
		on.draw_string(font, at + Vector2(-text_size.x * 0.5, size * 0.23), name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.66), Look.INK if name == "Y" else Color.WHITE)
		return size
	var wide := width(name, size)
	var rect := Rect2(at - Vector2(wide, size) * 0.5, Vector2(wide, size))
	on.draw_style_box(Look.box(Look.DEEP, size * 0.28, 0), Rect2(rect.position + Vector2(0, size * 0.09), rect.size))
	on.draw_style_box(Look.box(Color("2b4a86"), size * 0.28, 0), rect)
	var letters := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.58))
	on.draw_string(font, at + Vector2(-letters.x * 0.5, size * 0.2), name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.58), Color.WHITE)
	return wide


static var _pad_style := true


## Letters A, B, X and Y mean different things on a keyboard, so say which device is meant.
static func draw_for(on: CanvasItem, at: Vector2, device: Device, button: StringName, size := 44.0) -> float:
	_pad_style = device == null or device.is_pad()
	var wide := draw(on, at, device.cap(button) if device else "A", size)
	_pad_style = true
	return wide


static func draw_key(on: CanvasItem, at: Vector2, name: String, size := 44.0) -> float:
	_pad_style = false
	var wide := draw(on, at, name, size)
	_pad_style = true
	return wide


static func width(name: String, size: float) -> float:
	return maxf(size, Look.title.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.58)).x + size * 0.5)
