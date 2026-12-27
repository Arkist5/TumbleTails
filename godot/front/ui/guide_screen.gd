class_name GuideScreen
extends Screen
## Every button for a controller and both halves of the keyboard, and six things worth knowing.

const TIPS := [
	"The last animal standing wins the round.",
	"Hold punch for a haymaker. Let go when it sparkles.",
	"Grab a sleeping animal, carry it to the edge and throw.",
	"Block at the last moment and the hit bounces back.",
	"Toys drop from the sky. Grab one, punch to use it.",
	"Hanging off the edge? Jump to climb back up.",
	"Out? Ride a cloud and throw fish, peels and bombs.",
	"Punch a flying fish to send it back to sender.",
]

var from_pause := false
var _pad := Device.new(Device.Kind.PAD, 0)


func press(action: StringName, device: Device) -> void:
	if action == &"alt" and not from_pause:
		leave.emit(&"practice")
		return
	if action in [&"ok", &"back", &"pause"]:
		back(device)


func back(_device: Device) -> void:
	sound.ui("back", 0.6)
	leave.emit(&"pause" if from_pause else &"home")


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _draw() -> void:
	var t := Look.ease_back(clampf(clock / 0.32, 0.0, 1.0))
	var drop := (1.0 - t) * 300.0
	draw_centred(Look.title, Vector2(size.x * 0.5, 64), "How to play", 70, Color.WHITE, 20)
	var tall := MovesCard.height()
	var wide := 540.0
	var x := (size.x - wide * 3 - 60) * 0.5
	for index in 3:
		var device: Device = [_pad, players.halves[0], players.halves[1]][index]
		MovesCard.draw(self, Rect2(x + index * (wide + 30), 114 + drop * (1.0 + index * 0.2), wide, tall), device, ["Controller", "Keyboard, left", "Keyboard, right"][index])
	var sheet := Rect2(x, 114 + tall + 22 + drop * 1.6, wide * 3 + 60, 16 + (TIPS.size() + 1) / 2 * 35)
	draw_card(sheet)
	for index in TIPS.size():
		var where := sheet.position + Vector2(72 + (index % 2) * sheet.size.x * 0.5, 35 + (index / 2) * 35)
		draw_texture_rect(Icons.get_icon("star", Look.SUN_LIP), Rect2(where + Vector2(-38, -23), Vector2(28, 28)), false)
		draw_string(Look.strong, where, TIPS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Look.INK)
	hint_bar([[&"back", "Back"]] if from_pause else [[&"alt", "Practice ring"], [&"back", "Back"]])
