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
	var helper := other != null and other.connected
	var tall := 502.0 if helper else 394.0
	var t := Look.ease_back(clampf(clock / 0.28, 0.0, 1.0))
	var card := Rect2(Vector2(size.x * 0.5 - 480, (size.y - tall) * 0.5 + (1.0 - t) * 200.0), Vector2(960, tall))
	draw_card(card)
	var top := Vector2(card.get_center().x, card.position.y)
	draw_texture_rect(Icons.get_icon("plug", Look.PEOPLE[seat]), Rect2(top + Vector2(-48, 30 + sin(clock * 3.0) * 5.0), Vector2(96, 96)), false)
	draw_centred(Look.title, top + Vector2(0, 176), "Player %d lost their controller" % (seat + 1), 50)
	draw_centred(Look.strong, top + Vector2(0, 238), "Reconnect it, or join on a free controller or keyboard.", 30, Look.MUTED)
	_join_buttons(top + Vector2(0, 318), other)
	if helper:
		var rule := top + Vector2(0, 384)
		draw_line(rule - Vector2(384, 0), rule + Vector2(384, 0), Color(Look.INK, 0.13), 4.0)
		_helper_buttons(top + Vector2(0, 438), other)


## The remaining player must not give up their own half of the keyboard.
func _join_buttons(middle: Vector2, other: Device) -> void:
	var buttons := ["A"]
	var wide := 54.0
	for half in players.halves:
		if half != other:
			buttons.append(half.cap(&"ok"))
			wide += 80.0 + Glyphs.width(buttons.back(), 54)
	var cursor := middle - Vector2(wide * 0.5, 0)
	Glyphs.draw(self, cursor + Vector2(27, 0), "A", 54)
	cursor.x += 54
	for i in range(1, buttons.size()):
		draw_centred(Look.strong, cursor + Vector2(40, 0), "or", 28, Look.MUTED)
		var button: String = buttons[i]
		var width := Glyphs.width(button, 54)
		Glyphs.draw_key(self, cursor + Vector2(80 + width * 0.5, 0), button, 54)
		cursor.x += 80 + width


func _helper_buttons(middle: Vector2, other: Device) -> void:
	# Here Escape goes to the pause menu. Only the physical headbutt
	# button on the other player's device can ask for a substitute.
	var width := Glyphs.width(other.cap(&"headbutt"), 46)
	var label := "Player %d" % (2 - seat)
	var words := "Let a bot take over"
	var before := Look.title.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var after := Look.strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var button := middle + Vector2((before - after) * 0.5, 0)
	draw_centred(Look.title, button - Vector2((before + width) * 0.5 + 22, 0), label, 32)
	Glyphs.draw_for(self, button, other, &"headbutt", 46)
	draw_centred(Look.strong, button + Vector2((width + after) * 0.5 + 22, 0), words, 32, Look.INK if clock > DEAF else Look.MUTED)
