extends RefCounted
## The expedition has one commentator for both players. A missed hint
## stays on the HUD, so there is no need to queue a late warning.

const QUIPS := {
	&"buddy_up": "rescue", &"cake_returned": "reset", &"king_catch": "catch",
	&"return_ticket": "return", &"guard_out": "guard", &"loose_car": "roof",
	&"shark_away": "shark", &"claw_free": "free", &"claw_catch": "crane",
	&"boar_rush": "belts", &"heart_together": "pair", &"wish_returned": "wish",
}
const HINTS := {
	&"bake_theft": "theft", &"engine_ready": "engine", &"hull_low": "low",
	&"heart_opens": "heart", &"star_shower": "stars", &"candle_lit": "wick",
}
const REPEAT := {"rescue": 19., "fin": 26., "heart": 21., "low": 25., "crane": 35., "wick": 25.}
var _voice: Announcer
var _last := -INF
var _said: Dictionary[String, float] = {}


func _init(announcer: Announcer) -> void:
	_voice = announcer


func begin() -> void:
	_last = -INF
	_said.clear()


func moment(trip: Expedition, id: StringName, power: float) -> void:
	if not trip.on_clock():
		return
	var line := _pick(trip, id, power)
	if line.is_empty() or _voice.is_talking():
		return
	var vital := line in ["engine", "last_light", "low", "heart", "final", "wick", "last", "stars", "cannon"]
	var time := trip.elapsed
	if time - _last < (2.65 if vital else 5.1):
		return
	if _said.has(line) and time - _said[line] < REPEAT.get(line, INF):
		return
	if _voice.say("trip_" + line, 2 if vital else 1, 0.0):
		_said[line] = time
		_last = time


## The chapter owns the counts. Read them at the event, even when a
## player skips a step, two players strike together or a round restarts.
func _pick(chapter: Node, id: StringName, power: float) -> String:
	match id:
		&"service_bell": return "bells" if chapter.struck == 2 else ""
		&"guard_out": return "guard" if chapter.stop.id == &"express" else ""
		&"loose_car": return "roof" if power > .85 else ""
		&"all_hands": return "last" if chapter.book.wave == 2 else ""
		&"shark_fin", &"light_fuse":
			if chapter.shots == 0 and chapter.book.launched <= 3:
				return "cannon"
			return "fin" if id == &"shark_fin" else ""
		&"motor_stop": return ["", "one", "two", ""][chapter.machines]
		&"royal_fury": return "final" if chapter.plan.act == 2 else ""
		&"candle_out": return "last_light" if chapter.candles.lit == 1 else ""
		&"wish_returned":
			if chapter.hard and chapter.candles.lit < 5:
				return "" # Leave room for the relight, emitted in the same tick.
	return HINTS.get(id, QUIPS.get(id, ""))
