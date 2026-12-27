class_name PartyScreen
extends Screen
## The scoreboard of a party mix, shown before the first game, after every game and at the end:
## stars flying in, animals overtaking each other, the five games in a row, and what comes next.

const WIDE := 680.0
const ROW := 62.0
## Seconds into the page: the stars come in, then the table sorts itself.
const STARS_AT := 0.9
const SORT_AT := 2.0

var party: Party
## The present for the last game, if there was one.
var gift := GiftCard.new()
var _go: Chunky
var _more: Chunky
var _home: Chunky
var _old: Array[int] = []
var _new: Array[int] = []
var _rang := 0


func _ready() -> void:
	_go = Chunky.new("Next game", Chunky.Style.GOLD, Vector2(WIDE - 80, 112), "play", 56)
	_go.pressed.connect(func() -> void:
		sound.ui("ok", 0.7)
		leave.emit(&"party_again" if party.over() else &"party_next"))
	add_stop(_go)
	_more = Chunky.new("New animals", Chunky.Style.TEAL, Vector2(350, 84), "paw", 34)
	_more.pressed.connect(func() -> void:
		sound.ui("ok", 0.7)
		leave.emit(&"lineup"))
	add_stop(_more)
	_home = Chunky.new("Home", Chunky.Style.CREAM, Vector2(230, 84), "home", 34)
	_home.pressed.connect(func() -> void:
		sound.ui("ok", 0.7)
		leave.emit(&"home"))
	add_stop(_home)


func open() -> void:
	at = 0
	_rang = 0
	_old = party.standings(true)
	_new = party.standings()
	_go.text = "Another party" if party.over() else ("Start!" if party.at == 0 else "Next game")
	super()


func back(_device: Device) -> void:
	focus(2)


func headline() -> String:
	if party.at == 0:
		return "Party Mix!"
	if party.over():
		return "%s wins the party!" % Roster.ANIMALS[party.animal(_new[0])].name
	return "Final game!" if party.is_finale() else "Game %d of %d" % [party.at + 1, Party.LENGTH]


func _process(delta: float) -> void:
	super(delta)
	# Hidden, it must not chime over the next game.
	if party == null or not visible:
		return
	var card := _card()
	_go.position = Vector2(card.position.x + 40, card.end.y - 236)
	_more.position = Vector2(card.position.x + 40, card.end.y - 108)
	_home.position = Vector2(card.position.x + 410, card.end.y - 108)
	if party.at > 0:
		gift.listen(clock, sound)
	# One chime for each animal that gets stars, going up.
	if party.at > 0:
		var due := 0
		for place in _old.size():
			if party.gains[_old[place]] > 0 and clock > _star_time(place):
				due += 1
		if due > _rang:
			_rang = due
			sound.ui("sticker", 0.4, 0.9 + 0.08 * due)
	queue_redraw()


func _star_time(place: int) -> float:
	return STARS_AT + place * 0.13


func _card() -> Rect2:
	var tall := 56.0 + party.stars.size() * ROW + (0.0 if party.over() else 142.0) + 250.0
	var t := Look.ease_back(clampf((clock - 0.2) / 0.36, 0.0, 1.0))
	return Rect2(Vector2(size.x - WIDE - 80 + (1.0 - t) * 900.0, maxf(24.0, (size.y - tall) * 0.5)), Vector2(WIDE, tall))


func _draw() -> void:
	if party == null:
		return
	var t := clampf(clock / 0.4, 0.0, 1.0)
	draw_set_transform(Vector2(size.x * 0.31, 112), -0.03, Vector2.ONE * maxf(0.01, Look.ease_back(t)))
	draw_centred(Look.title, Vector2(0, 8), headline(), 112, Look.INK, 34)
	draw_centred(Look.title, Vector2.ZERO, headline(), 112, Look.SUN, 30)
	var under := "Five games. Most stars wins!" if party.at == 0 else ("Every star counts twice" if party.is_finale() else "")
	if under:
		draw_centred(Look.title, Vector2(0, 96), under, 48, Color.WHITE, 20)
	draw_set_transform(Vector2.ZERO)
	_draw_games()
	if party.at > 0:
		gift.draw(self, clock, size.x - WIDE - 96.0)
	var card := _card()
	draw_card(card)
	_draw_table(card)
	if not party.over():
		_draw_next(Rect2(card.position + Vector2(40, 40 + party.stars.size() * ROW), Vector2(WIDE - 80, 122)))
	hint_bar([[&"ok", "Choose"]])


func _draw_table(card: Rect2) -> void:
	var moved := smoothstep(0.0, 1.0, clampf((clock - SORT_AT) / 0.55, 0.0, 1.0)) if party.at > 0 else 1.0
	var top := card.position.y + 58.0
	# The leader's row, where the leader will be.
	draw_style_box(Look.box(Color(Look.SUN, 0.45), 18, 0), Rect2(card.position.x + 24, top - 29, WIDE - 48, 58))
	for seat: int in _old:
		var was := _old.find(seat)
		var now := _new.find(seat)
		var y := top + lerpf(was, now, moved) * ROW
		# Whoever climbs passes in front.
		var hop := sin(moved * PI) * (18.0 if now < was else 0.0)
		var x := card.position.x - hop
		var place := now if moved > 0.5 else was
		draw_centred(Look.title, Vector2(x + 54, y), str(place + 1), 34, Look.INK if place == 0 else Look.MUTED)
		draw_texture_rect(Portraits.of(party.animal(seat)), Rect2(x + 82, y - 25, 60, 50), false)
		draw_string(Look.title, Vector2(x + 154, y + 11), Roster.ANIMALS[party.animal(seat)].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Look.INK)
		var tag := Rect2(x + 322, y - 19, 72, 38)
		draw_style_box(Look.box(Look.of_seat(seat, party.is_bot(seat)), 14, 3), tag)
		draw_centred(Look.title, tag.get_center(), "Bot" if party.is_bot(seat) else "P%d" % (seat + 1), 22, Color.WHITE)
		var got := clampf((clock - _star_time(was)) / 0.3, 0.0, 1.0)
		var sum := party.stars[seat] - (party.gains[seat] if got < 0.5 else 0)
		var bump := 1.0 + 0.35 * sin(got * PI) * float(party.gains[seat] > 0)
		_star(Vector2(card.end.x - 58, y), 21.0 * bump)
		draw_centred(Look.title, Vector2(card.end.x - 104, y), str(sum), 40, Look.INK)
		if party.gains[seat] > 0 and got > 0.0:
			var out := clampf((clock - _star_time(was) - 2.4) / 0.4, 0.0, 1.0)
			var plus := Vector2(card.end.x - 178 - 8.0 * (1.0 - Look.ease_back(got)), y)
			draw_centred(Look.title, plus, "+%d" % party.gains[seat], roundi(40 * maxf(0.05, Look.ease_back(got))), Color(Color("1d9b48"), 1.0 - out * 0.65))


func _star(middle: Vector2, half: float) -> void:
	draw_texture_rect(Icons.get_icon("star", Look.INK), Rect2(middle - Vector2.ONE * (half + 4.0), Vector2.ONE * (half + 4.0) * 2.0), false)
	draw_texture_rect(Icons.get_icon("star", Look.SUN), Rect2(middle - Vector2.ONE * half, Vector2.ONE * half * 2.0), false)


## What is next: the game's colour and picture, and the place.
func _draw_next(box: Rect2) -> void:
	var mode := Modes.named(party.games[party.at].mode)
	var hue := Color(mode.hue as String)
	draw_style_box(Look.box(hue, 28, 5), box)
	var picture := LevelStrip.picture("res://front/ui/levels/%s.png" % party.place_of(party.at).id)
	if picture:
		var frame := Rect2(box.end.x - 206, box.position.y + 13, 190, box.size.y - 26)
		draw_style_box(Look.box(Look.INK, 18, 0), frame.grow(4))
		draw_texture_rect(picture, frame, false)
	var disc := Vector2(box.position.x + 62, box.get_center().y)
	draw_circle(disc, 42, Look.INK, true, -1, true)
	draw_circle(disc, 37, Look.CREAM, true, -1, true)
	draw_texture_rect(Icons.get_icon(mode.icon), Rect2(disc - Vector2(26, 26), Vector2(52, 52)), false)
	var x := box.position.x + 122
	var name: String = mode.title
	var big := mini(38, floori(38.0 * 240.0 / Look.title.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x))
	draw_string_outline(Look.title, Vector2(x, box.position.y + 58), name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 12, Look.INK)
	draw_string(Look.title, Vector2(x, box.position.y + 58), name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color.WHITE)
	var place: String = party.place_of(party.at).title
	var small := mini(26, floori(26.0 * 244.0 / Look.strong.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x))
	draw_string_outline(Look.strong, Vector2(x, box.position.y + 94), place, HORIZONTAL_ALIGNMENT_LEFT, -1, small, 9, Look.INK)
	draw_string(Look.strong, Vector2(x, box.position.y + 94), place, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color.WHITE)


## The five games in a row, each with its winner once it is played.
func _draw_games() -> void:
	var step := 176.0
	var left := size.x * 0.31 - step * (Party.LENGTH - 1) * 0.5
	var y := size.y - 178.0
	draw_line(Vector2(left, y), Vector2(left + step * (Party.LENGTH - 1), y), Color(Look.DEEP, 0.55), 14.0, true)
	for index in Party.LENGTH:
		var pop := Look.ease_back(clampf((clock - 0.25 - index * 0.07) / 0.3, 0.0, 1.0))
		if pop <= 0.0:
			continue
		var mode := Modes.named(party.games[index].mode)
		var middle := Vector2(left + step * index, y)
		var next := index == party.at
		var big := (54.0 if next else 44.0) * pop * (1.0 + (0.05 * sin(clock * 5.0) if next else 0.0))
		var hue := Color(mode.hue as String)
		if next:
			draw_circle(middle, big + 13.0, Color.WHITE, true, -1, true)
		draw_circle(middle, big + 6.0, Look.INK, true, -1, true)
		draw_circle(middle, big, hue if index >= party.at else hue.lerp(Look.DEEP, 0.45), true, -1, true)
		draw_texture_rect(Icons.get_icon(mode.icon, Color.WHITE), Rect2(middle - Vector2.ONE * big * 0.62, Vector2.ONE * big * 1.24), false)
		if index < party.winners.size():
			var seat := party.winners[index]
			var badge := middle + Vector2(34, 34)
			if seat >= 0:
				draw_texture_rect(Portraits.of(party.animal(seat)), Rect2(badge - Vector2(33, 28), Vector2(66, 55)), false)
			else:
				_star(badge, 19.0)
		elif index == Party.LENGTH - 1:
			draw_centred(Look.title, middle + Vector2(42, -44), "x2", 40, Look.SUN, 16)
