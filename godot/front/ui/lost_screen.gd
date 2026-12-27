class_name LostScreen
extends Screen
## A controller went away in the middle of a fight. Everything waits until it is back, another
## one takes over, or the other player decides a bot should.

signal rejoined(seat: int)
signal give_to_bot(seat: int)

## Whoever is still fighting may be hammering headbutt, and must not give the other's place away with it.
const DEAF := 1.0

var seat := 0


func press(action: StringName, device: Device) -> void:
	var sitting := players.seat_of(device)
	if action == &"ok" and (sitting < 0 or sitting == seat):
		players.sit(seat, device)
		sound.ui("ok", 0.7)
		rejoined.emit(seat)
	elif action == &"back" and sitting >= 0 and sitting != seat and clock > DEAF:
		sound.ui("back", 0.6)
		give_to_bot.emit(seat)
	elif action == &"pause" and sitting != seat:
		leave.emit(&"pause")


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _draw() -> void:
	var other := players.seats[1 - seat]
	var tall := 470.0 if other else 380.0
	var t := Look.ease_back(clampf(clock / 0.28, 0.0, 1.0))
	var card := Rect2(Vector2(size.x * 0.5 - 480, (size.y - tall) * 0.5 + (1.0 - t) * 200.0), Vector2(960, tall))
	draw_card(card)
	var middle := card.get_center().x
	draw_texture_rect(Icons.get_icon("plug", Look.PEOPLE[seat]), Rect2(middle - 48, card.position.y + 30 + sin(clock * 3.0) * 5.0, 96, 96), false)
	draw_centred(Look.title, Vector2(middle, card.position.y + 176), "Player %d lost their controller" % (seat + 1), 50)
	draw_centred(Look.strong, Vector2(middle, card.position.y + 238), "Plug it back in, or pick up another one.", 30, Look.MUTED)
	_line(Vector2(middle, card.position.y + 312), _joiner(), &"ok", "to carry on")
	if other:
		_line(Vector2(middle, card.position.y + 392), other, &"back", "to let a bot take over")


func _joiner() -> Device:
	for pad: Device in players.pads.values():
		if pad.connected and players.seat_of(pad) != 1 - seat:
			return pad
	return Device.new(Device.Kind.PAD, 0) if players.seats[seat] == null or players.seats[seat].is_pad() else players.seats[seat]


func _line(middle: Vector2, device: Device, button: StringName, words: String) -> void:
	var wide := Glyphs.width(device.cap(button), 48)
	var text := Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var x := middle.x - (wide + text + 14) * 0.5
	Glyphs.draw_for(self, Vector2(x + wide * 0.5, middle.y), device, button, 48)
	draw_string(Look.strong, Vector2(x + wide + 14, middle.y + 11), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Look.INK)
