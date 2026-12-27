class_name Look
## The colours, fonts and shapes every screen shares: cream cards, navy outlines, yellow and teal.

const INK := Color("192d57")
const DEEP := Color("102044")
const CREAM := Color("fffbee")
const FOAM := Color("fffdf1")
const SUN := Color("ffcf36")
const SUN_TOP := Color("ffe26a")
const SUN_LIP := Color("f79927")
const TEAL := Color("30dbd1")
const TEAL_TOP := Color("88fbec")
const TEAL_LIP := Color("17a9b4")
const CORAL := Color("fb4560")
const MUTED := Color("526785")
## P1 is blue and P2 is pink everywhere: tags, rings, cursors, scores. In a team game the side counts instead.
const PEOPLE: Array[Color] = [Color("2584ff"), Color("ff4f70")]
const BOTS: Array[Color] = [Color("00b894"), Color("a966eb"), Color("ff8b2f"), Color("107c9f"), Color("8b9a1e"), Color("b0623a"), Color("5a68c9"), Color("7a8aa0")]
## The sides of a team game: blue against red, then green and yellow when there are more than two.
const SIDES: Array[Color] = [Color("2584ff"), Color("ee2f3c"), Color("2fb344"), Color("ffc21a")]
const SIDE_NAMES: Array[String] = ["Blue", "Red", "Green", "Yellow"]
const FACE := {A = Color("5dc94f"), B = Color("f0525a"), X = Color("3d8cf2"), Y = Color("f3c42a")}
const LEVELS: Array[String] = ["Gentle", "Normal", "Rowdy"]

static var title: Font = load("res://front/fonts/lilita-one-latin-400-normal.woff2")
static var body: Font = load("res://front/fonts/nunito-latin-700-normal.woff2")
static var strong: Font = load("res://front/fonts/nunito-latin-900-normal.woff2")


static func of_seat(seat: int, bot: bool) -> Color:
	return BOTS[posmod(seat - 1, BOTS.size())] if bot else PEOPLE[seat % PEOPLE.size()]


## What everybody has to see at a glance: whose side this is, or who it is when nobody is on a side.
## Any fighter. Not typed, so that this file stays light enough for scripts that run without the game.
static func of(fighter: Object) -> Color:
	var team: int = fighter.team
	return SIDES[team % SIDES.size()] if team >= 0 else of_seat(fighter.seat, fighter.is_bot)


static func box(fill: Color, radius := 24.0, border := 5.0, line := INK) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(int(radius))
	style.corner_detail = 12
	style.set_border_width_all(int(border))
	style.border_color = line
	style.anti_aliasing_size = 1.2
	return style


static func ease_back(t: float) -> float:
	var c := 1.70158
	var u := t - 1.0
	return 1.0 + (c + 1.0) * u * u * u + c * u * u


## Frame-rate independent approach.
static func damp(from: Variant, to: Variant, rate: float, delta: float) -> Variant:
	return lerp(from, to, 1.0 - exp(-rate * delta))
