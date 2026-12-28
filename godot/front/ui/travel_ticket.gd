extends Control
## One illustrated ticket, printed once into the cloth. No progress bar,
## countdown or minimum viewing time. The number, place and roster all
## come from the same draw that starts the game.

const PAPER := Vector2(1536, 558)
const LEFT := 522.
const END := 1429.
const STUB := 467.
const SPECIAL := {&"boss":"boss_down", &"castle":"castle_win", &"stadium":"paw_ball"}

var venue: String
var event: String
var emblem: String
var dye: Color
var picture: Texture2D
var move: StringName
var lines: Array[String] = []
var seats: Array[Device] = []
var coaching := true


func _init(setup: MatchSetup, players: Players, stop: int, mix := -1) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = PAPER
	# A saved arena number can carry across to a game with just one
	# destination. Wrap it just as MatchSetup.place() does for the fight.
	var choices := setup.places()
	stop = posmod(stop, choices.size())
	var card: Dictionary = choices[stop]
	venue = card.title
	dye = Color(card.hue)
	var rules := Modes.named(setup.mode)
	var quest: bool = rules.id == Trail.MODE.id
	var hard := setup.level == 2
	event = rules.title
	emblem = rules.icon
	var path: String
	if quest:
		event = "Adventure   •   Chapter %d" % (stop + 1)
		if hard:
			event += "   •   Hard"
		emblem = "hard" if hard else "compass"
		path = "res://front/ui/ports/port_%s.png" % card.id
	else:
		if mix >= 0:
			event += "   •   Game %d of %d" % [mix + 1, Party.LENGTH]
		elif setup.tour:
			event += "   •   Grand Tour"
		path = "res://front/stickers/art/%s.png" % SPECIAL.get(card.id, "at_%s" % card.id)
	picture = LevelStrip.picture(path)
	var hint := _hint(setup.mode,card.id,hard)
	move = hint[0]
	lines.assign(hint.slice(1))
	coaching = Settings.values.tips
	for seat in setup.people.size():
		seats.append(players.seats[seat] if seat < players.seats.size() else null)
	if seats.is_empty() or seats.all(func(device: Device) -> bool: return not device):
		seats = [players.latest]
	if not coaching:
		lines = _objective(setup,card,mix)
		emblem = "compass" if quest else rules.icon


## The first line is the move on the keycap, the second is the payoff.
static func _hint(mode: StringName, id: StringName, hard: bool) -> Array:
	match mode:
		&"crown":
			return [&"run", "Run through the crown to wear it.", "Every second counts, even if you lose it."]
		&"tick":
			return [&"grab", "Grab a rival to pass the bomb.", "Then get out of the blast!"]
		&"ball":
			return [&"kick", "Kick the ball towards their goal.", "Or grab a defender to clear the way."]
		&"castle":
			return [&"grab", "Hold to carry the other king.", "Two carriers can move him faster."]
		&"boss":
			return [&"punch", "Punch the glowing parts.", "Watch his gloves, key and nose."]
	match id:
		&"ruins":
			return [&"punch", "Punch the bell to set it swinging.", "Mind the backswing!"]
		&"earth":
			return [&"jump", "Jump onto a glowing paw.", "The shock sends nearby tiles flying."]
		&"wind":
			return [&"run", "Run for shelter before a gust.", "The wind can carry you over the edge."]
		&"fire":
			return [&"jump", "Jump clear of glowing grates.", "The next thing you’ll see is fire."]
		&"water":
			return [&"jump", "Jump to high ground at high tide.", "The current leads to the waterfall."]
		&"gravity":
			return [&"punch", "Punch the star dial.", "The whole observatory changes gravity."]
		&"claw":
			return [&"jump", "Mash it to wriggle out of the claw.", "A friend can jump and grab you, too."]
		&"bakery":
			return [&"punch", "Punch both bells to unlock the cake.", "Eight seconds between bells!" if hard else "Grab it and run back to the van."]
		&"express":
			return [&"grab", "Grab a guard and face the edge.", "Punch to throw them off the train."]
		&"bay":
			if hard:
				return [&"guard", "Parry just as a cannonball hits.", "Hold by a leak to patch the hull."]
			return [&"guard", "Hold beside a leak to patch it.", "Punch a lit cannon to stop a shot."]
		&"factory":
			return [&"punch", "Hold, then let go for a haymaker.", "One charged punch lights two lamps."]
		&"throne":
			return [&"guard", "Parry just as a falling star lands.", "You can relight one candle per shower." if hard else "It flies right back at King Bobbin!"]
		&"globe":
			return [&"punch", "Roll a snowball, then punch it.", "The bigger it is, the harder he falls."]
	return [&"punch", "Hold for a haymaker.", "Let go when your paw sparkles."]


## Move tips off means no coaching on the way in, either.
static func _objective(setup: MatchSetup, card: Dictionary, mix: int) -> Array[String]:
	var result: Array[String] = []
	if setup.mode == Trail.MODE.id:
		var chapter := Trail.STOPS.find(card)
		var goal: String = ["Bring the cake back to the van", "Reach the bell on the engine", "Survive three broadsides", "Shut down all three presses", "Dethrone King Bobbin", "Win a snowball fight with a yeti"][chapter]
		result.assign([goal, "%d seconds   •   %s" % [
			Trail.duration(chapter, setup.level == 2, setup.people.size()), card.reward]])
	else:
		var second := "First to %d" % setup.wins if setup.wins > 1 else "One round"
		if mix == Party.LENGTH - 1:
			second += "   •   Double stars!"
		result.assign([Modes.named(setup.mode).line, "%d animals   •   %s" % [setup.size(),second]])
	return result


func _draw() -> void:
	var board := Rect2(36, 38, 1464, 464)
	# Letterpress shadow, rolled edge, indigo ticket stub.
	draw_style_box(Look.box(Color(Look.INK,.21),60,0),Rect2(board.position + Vector2(1,26),board.size).grow(3.))
	draw_style_box(Look.box(Look.DEEP,52,0),Rect2(board.position + Vector2(0,13),board.size))
	draw_style_box(Look.box(Look.CREAM,52,9),board)
	var stub := Rect2(board.position,Vector2(STUB - board.position.x, board.size.y))
	var patch := Look.box(Look.INK,52,0)
	patch.corner_radius_top_right = 0
	patch.corner_radius_bottom_right = 0
	draw_style_box(patch,stub)
	var seam := dye.lightened(.39)
	for y in [board.position.y + 25.,board.end.y - 25.]:
		draw_dashed_line(Vector2(stub.position.x+48.,y),Vector2(STUB-35.,y),seam,4.,13.)
		draw_dashed_line(Vector2(STUB+33.,y),Vector2(1447.,y),Color(Look.INK,.22),4.,13.)
	draw_dashed_line(Vector2(STUB+7.,83.),Vector2(STUB+7.,457.),Color(Look.INK,.26),5.,12.)
	for y in [board.position.y,board.end.y+4.]:
		draw_circle(Vector2(STUB,y),25.,Look.DEEP,true,-1.,true)
		draw_circle(Vector2(STUB,y),16.,Look.SUN,true,-1.,true)
	if picture:
		var centre := stub.get_center()
		draw_set_transform(centre,-.081)
		draw_texture_rect(picture,Rect2(-205,-205,410,410),false)
		draw_set_transform(Vector2.ZERO)
	# Game and place are always in the same position, including on a
	# surprise rematch, between two tour rounds, and in a Party Mix.
	var banner := _fit(Look.title,event,39,578.)
	var span := _width(Look.title,event,banner)+101.
	draw_style_box(Look.box(dye.lightened(.27),30.,3.),Rect2(LEFT,104,span,65))
	draw_texture_rect(Icons.get_icon(emblem,Look.INK),Rect2(LEFT+17,115,43,43),false)
	draw_string(Look.title,Vector2(LEFT+73,149),event,HORIZONTAL_ALIGNMENT_LEFT,-1,banner,Look.INK)
	var wait := "Loading…"
	var wait_x := END - _width(Look.strong,wait,35)
	draw_texture_rect(Icons.get_icon("paw",Look.MUTED),Rect2(wait_x-56,115,42,42),false)
	draw_string(Look.strong,Vector2(wait_x,149),wait,HORIZONTAL_ALIGNMENT_LEFT,-1,35,Look.MUTED)
	var title_size := _fit(Look.title,venue,84,END-LEFT)
	draw_string(Look.title,Vector2(LEFT,259),venue,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size,Look.INK)
	draw_line(Vector2(LEFT,291),Vector2(END,291),Color(Look.INK,.19),4.)
	var x := _caps() if coaching else LEFT
	var big := _fit(Look.strong,lines[0],43,END-x)
	var small := _fit(Look.strong,lines[1],36,END-x)
	draw_string(Look.strong,Vector2(x,365),lines[0],HORIZONTAL_ALIGNMENT_LEFT,-1,big,Look.INK)
	draw_string(Look.strong,Vector2(x,421),lines[1],HORIZONTAL_ALIGNMENT_LEFT,-1,small,Look.MUTED)


func _caps() -> float:
	var both := seats.size() == 2 and seats[0] and seats[1]
	var pair := both and (seats[0].is_pad() != seats[1].is_pad() or seats[0].cap(move) != seats[1].cap(move))
	var x := LEFT
	var h := 53. if pair else 77.
	for i in seats.size():
		var device := seats[i]
		if not device:
			continue
		var name_ := device.cap(move)
		var w := h if device.is_pad() and Look.FACE.has(name_) else Glyphs.width(name_,h)
		var centre := Vector2(x+w*.5,392. if pair else 375.)
		Glyphs.draw_for(self,centre,device,move,h)
		if pair:
			var label := "P%d" % (i+1)
			draw_string(Look.title,Vector2(centre.x-_width(Look.title,label,28)*.5,352),label,HORIZONTAL_ALIGNMENT_LEFT,-1,28,Look.PEOPLE[i].darkened(.19))
		x += w+13.
		if not pair:
			break
	return x + 16.


static func _fit(font: Font, word: String, cap: int, wide: float) -> int:
	return mini(cap,floori(cap * wide / maxf(1., _width(font,word,cap))))


static func _width(font: Font, word: String, px: int) -> float:
	return font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
