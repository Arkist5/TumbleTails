class_name ResultsScreen
extends Screen
## Beside the podium: who won, a few awards, and one big button to go again.

const WIDE := 640.0

var headline := ""
var headline_colour := Look.INK
## A line under it, for modes that have more to tell.
var small_print := ""
var awards: Array[Dictionary] = []
var table: Array[Dictionary] = []
## Names and colours by seat, for the awards.
var cast: Array[Dictionary] = []
## The present this time, if there was one.
var gift := GiftCard.new()


func _ready() -> void:
	for entry: Array in [
		["Rematch", Chunky.Style.GOLD, "again", &"rematch", Vector2(WIDE - 80, 112), 56],
		["New animals", Chunky.Style.TEAL, "paw", &"lineup", Vector2(330, 84), 34],
		["Home", Chunky.Style.CREAM, "home", &"home", Vector2(210, 84), 34],
	]:
		var button := Chunky.new(entry[0], entry[1], entry[4], entry[2], entry[5])
		button.pressed.connect(func() -> void:
			sound.ui("ok", 0.7)
			leave.emit(entry[3]))
		add_stop(button)


func fill(game: Match) -> void:
	cast.clear()
	table.clear()
	for fighter in game.fighters:
		cast.append({name = game.name_of(fighter), animal = fighter.animal, colour = Look.of(fighter), who = "Bot" if fighter.is_bot else "P%d" % (fighter.seat + 1)})
	# The top four, but never without the people who played.
	var order := game.standings()
	var shown := order.filter(func(fighter: Fighter) -> bool: return not fighter.is_bot or fighter == order[0])
	for fighter in order:
		if shown.size() < 4 and not shown.has(fighter):
			shown.append(fighter)
	for place in order.size():
		if shown.has(order[place]):
			table.append({seat = order[place].seat, wins = game.wins[order[place].seat], place = place + 1})
	awards = game.tally.awards(game.setup.people.size(), 3)
	var winner := game.winner
	if winner.team >= 0:
		headline = "You two win!" if winner.team == 0 and game.setup.people.size() > 1 else ("You win!" if winner.team == 0 else "The bots win!")
	else:
		headline = "%s wins!" % game.name_of(winner)
	headline_colour = Look.of(winner)
	small_print = game.mode.small_print()
	if game.mode.headline():
		headline = game.mode.headline()


func open() -> void:
	at = 0
	super()


func back(_device: Device) -> void:
	focus(2)


func _process(delta: float) -> void:
	super(delta)
	var card := _card()
	stops[0].position = Vector2(card.position.x + 40, card.end.y - 236)
	stops[1].position = Vector2(card.position.x + 40, card.end.y - 108)
	stops[2].position = Vector2(card.position.x + 390, card.end.y - 108)
	# Not from behind the next match.
	if visible:
		gift.listen(clock, sound)
	queue_redraw()


func _card() -> Rect2:
	var tall := 262.0 + 74.0 + awards.size() * 98.0 + table.size() * 58.0
	var t := Look.ease_back(clampf((clock - 0.25) / 0.36, 0.0, 1.0))
	return Rect2(Vector2(size.x - WIDE - 90 + (1.0 - t) * 900.0, (size.y - tall) * 0.5 + 40.0), Vector2(WIDE, tall))


func _draw() -> void:
	var t := clampf(clock / 0.4, 0.0, 1.0)
	draw_set_transform(Vector2(size.x * 0.325, 112), -0.03, Vector2.ONE * maxf(0.01, Look.ease_back(t)))
	draw_centred(Look.title, Vector2(0, 8), headline, 118, Look.INK, 34)
	draw_centred(Look.title, Vector2.ZERO, headline, 118, Look.SUN, 30)
	if small_print:
		draw_centred(Look.title, Vector2(0, 100), small_print, 50, Color.WHITE, 20)
	draw_set_transform(Vector2.ZERO)
	var card := _card()
	draw_card(card)
	var y := card.position.y + 56.0
	for index in table.size():
		var entry := table[index]
		var member := cast[entry.seat]
		if index == 0:
			draw_style_box(Look.box(Color(Look.SUN, 0.45), 18, 0), Rect2(card.position.x + 24, y - 28, WIDE - 48, 56))
		draw_centred(Look.title, Vector2(card.position.x + 54, y), str(entry.place), 34, Look.MUTED if index else Look.INK)
		draw_texture_rect(Portraits.of(member.animal), Rect2(card.position.x + 82, y - 25, 60, 50), false)
		draw_string(Look.title, Vector2(card.position.x + 154, y + 11), member.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Look.INK)
		var tag := Rect2(card.position.x + 330, y - 19, 72, 38)
		draw_style_box(Look.box(member.colour, 14, 3), tag)
		draw_centred(Look.title, tag.get_center(), member.who, 22, Color.WHITE)
		for win in int(entry.wins):
			draw_texture_rect(Icons.get_icon("star", Look.INK), Rect2(card.end.x - 66 - win * 36, y - 18, 38, 38), false)
			draw_texture_rect(Icons.get_icon("star", Look.SUN), Rect2(card.end.x - 62 - win * 36, y - 15, 30, 30), false)
		y += 58.0
	y += 14.0
	for index in awards.size():
		var award := awards[index]
		var member := cast[award.seat]
		var pop := Look.ease_back(clampf((clock - 0.75 - index * 0.16) / 0.28, 0.0, 1.0))
		if pop <= 0.0:
			continue
		var middle := Vector2(card.position.x + 74, y + 34)
		draw_circle(middle, 38 * pop, Look.INK, true, -1, true)
		draw_circle(middle, 33 * pop, member.colour, true, -1, true)
		var half := 21.0 * pop
		draw_texture_rect(Icons.get_icon(award.icon, Color.WHITE), Rect2(middle - Vector2(half, half), Vector2(half, half) * 2), false)
		draw_string(Look.title, Vector2(card.position.x + 130, y + 30), award.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 33, Color(Look.INK, clampf(pop, 0, 1)))
		var detail := "%s  ·  %s" % [member.name, award.text]
		var width := Look.strong.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var points := mini(26, floori(26.0 * (WIDE - 158) / maxf(1, width)))
		draw_string(Look.strong, Vector2(card.position.x + 130, y + 64), detail, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(Look.MUTED, clampf(pop, 0, 1)))
		y += 98.0
	gift.draw(self, clock, size.x - WIDE - 106.0)
	hint_bar([[&"ok", "Choose"]])
