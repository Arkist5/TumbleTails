class_name StickerToast
extends Control
## "New sticker!": it slides in from the left, where nothing else is, and never stops the game.

const STAY := 3.8
## Up beside the score, down in the corner by the podium, or just above the row of games in a party.
const HIGH := 176.0
const LOW := 818.0
const PARTY := 690.0
## Seen for this long, a card that has to make way does not come back.
const ENOUGH := 1.8

var sound: Sound
var players: Players
## How far down the card sits. The podium has its headline up there, so there it goes to the bottom.
var top := HIGH
## Says whether something else has that corner right now. Cards wait until it is free.
var hold := Callable()

var _queue: Array[Array] = []
var _now: Array = []
var _clock := 0.0
var _prize_art: Texture2D


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


## Off to the menus: whatever was left is waiting in the book.
func clear() -> void:
	_queue.clear()
	_now = []
	queue_redraw()


func show_one(id: StringName, seat: int) -> void:
	_queue.append([id, seat])


## Share the same corner. Keep a sticker that hasn't had its turn, and
## announce a whole set of new trophies in one visit to the podium.
func prizes(ids: Array[String]) -> void:
	if not ids:
		return
	if _now and _clock < ENOUGH:
		_queue.push_front(_now)
	_now = []
	_prize_art = TrophyRoom.atlas()
	_queue.push_front([Honours.index_of(ids[0]), -1, ids.size()])
	queue_redraw()


func _process(delta: float) -> void:
	# It waits while the game is paused, so nobody misses it.
	if get_tree().paused:
		return
	var held: bool = hold.is_valid() and hold.call()
	if held and _now:
		if _clock < ENOUGH:
			_queue.push_front(_now)
		_now = []
		queue_redraw()
	elif _now:
		_clock += Tempo.real(delta)
		if _clock > STAY:
			_now = []
		queue_redraw()
	elif _queue and not held:
		_now = _queue.pop_front()
		_clock = 0.0
		if _now[1] == -1:
			sound.mixer.play("chime", 0.58, &"ui", Vector3.INF, 1.24)
			return
		sound.ui("sticker", 0.9)
		sound.announcer.say("sticker", 1, 0.5)
		if players:
			players.buzz(_now[1], 0.4, 0.2, 0.16)


func _draw() -> void:
	if _now.is_empty():
		return
	var prize: bool = _now[1] == -1
	var entry: Dictionary = Honours.PRIZES[_now[0]] if prize else StickerBook.named(_now[0])
	var t := Look.ease_back(clampf(_clock / 0.38, 0.0, 1.0)) * (1.0 - smoothstep(STAY - 0.3, STAY, _clock))
	var words := Look.title.get_string_size(entry.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	# At the podium the other half of this row can be a second
	# action. Fit even the longest names inside the left corner.
	var low := top != HIGH
	var x := lerpf(-640.0, 150.0, t)
	var y := top
	if low:
		y += size.y - 1080
		x = minf(150.,x) + maxf(.0, x - 150.) * .21
	var span := clampf(words, 230.0, 254.0) if low else maxf(words, 230.0)
	var font := mini(42, floori(42.0 * span / maxf(words, 1.)))
	var card := Rect2(Vector2(x, y), Vector2(span + 172.0, 118))
	draw_style_box(Look.box(Look.INK, 34, 0), Rect2(card.position + Vector2(0, 8), card.size))
	draw_style_box(Look.box(Look.SUN_TOP if prize else Look.CREAM, 34, 6), card)
	var colour := Look.INK if prize else Look.PEOPLE[_now[1] % Look.PEOPLE.size()]
	var label := "New sticker!"
	if prize:
		label = "New trophy!" if _now[2] == 1 else "%d new trophies!" % _now[2]
	draw_string(Look.strong, card.position + Vector2(138, 44), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, colour)
	draw_string(Look.title, card.position + Vector2(138, 91), entry.title, HORIZONTAL_ALIGNMENT_LEFT, -1, font, Look.INK)
	var pop := Look.ease_back(clampf((_clock - 0.16) / 0.34, 0.0, 1.0))
	var middle := card.position + Vector2(26, 52)
	var side := 204.0 * pop
	draw_set_transform(middle + Vector2(4, 8), -0.12 + sin(_clock * 3.0) * 0.05)
	_picture(side, prize, Color(0.06, 0.12, 0.27, 0.3))
	draw_set_transform(middle, -0.12 + sin(_clock * 3.0) * 0.05)
	_picture(side, prize, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	# A few stars thrown off as it pops.
	for index in 9:
		var age := (_clock - 0.2) / 0.7
		if age <= 0.0 or age >= 1.0:
			break
		var way := Vector2.from_angle(index * TAU / 9.0 + 0.3)
		var half := 17.0 * (1.0 - age)
		draw_texture_rect(Icons.get_icon("star", Look.SUN), Rect2(middle + way * (80.0 + 95.0 * sqrt(age)) - Vector2(half, half), Vector2(half, half) * 2.0), false)


func _picture(side: float, prize: bool, shade: Color) -> void:
	var rect := Rect2(-Vector2.ONE * side * 0.5, Vector2.ONE * side)
	if prize:
		draw_texture_rect_region(_prize_art, rect, TrophyRoom.cell(_now[0]), shade)
	else:
		draw_texture_rect(StickerBook.picture(_now[0]), rect, false, shade)
