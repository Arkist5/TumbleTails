class_name GiftCard
extends RefCounted
## Says what was in the box in front of the podium, right beside it. The box itself is a Gift on the stage.

## The piece inside. Empty when there is no box.
var piece: StringName
## Says where the box stands on the screen, 0..1 each way.
var foot := Callable()

var _heard := 0


func fill(what: StringName, where: Callable) -> void:
	piece = what
	foot = where
	_heard = 0


## The box lands, then opens.
func listen(clock: float, sound: Node) -> void:
	if piece == &"":
		return
	if _heard == 0 and clock > Gift.LANDS:
		_heard = 1
		sound.mixer.play("thud", 0.4, &"ui", Vector3.INF, 1.3)
	elif _heard == 1 and clock > Gift.OPENS:
		_heard = 2
		sound.mixer.play("confetti", 0.6, &"ui")
		sound.mixer.play("chime", 0.55, &"ui", Vector3.INF, 1.12)


## `right`: as far as the card may reach.
func draw(on: Screen, clock: float, right: float) -> void:
	var t := clampf((clock - Gift.OPENS - 0.35) / 0.3, 0.0, 1.0)
	if piece == &"" or t <= 0.0:
		return
	var words := Wardrobe.title(piece)
	var wide := maxf(Look.title.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x, 270.0) + 76.0
	var at: Vector2 = (foot.call() as Vector2) * on.size
	on.draw_set_transform(Vector2(minf(at.x + 92.0 + wide * 0.5, right - wide * 0.5), at.y - 44.0), -0.015, Vector2.ONE * maxf(0.01, Look.ease_back(t)))
	on.draw_card(Rect2(-wide * 0.5, -52, wide, 104))
	on.draw_centred(Look.strong, Vector2(0, -23), "New in your closet!", 25, Color("1d9b48"))
	on.draw_centred(Look.title, Vector2(0, 17), words, 42)
	on.draw_set_transform(Vector2.ZERO)
