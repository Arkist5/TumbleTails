class_name Announcer
extends Node
## Finish a sentence before calling the next play. Only timed cues and
## results may interrupt. Stale calls quietly disappear.

## Sent after choosing a specific take. Works with the volume at zero.
signal spoken(take: String, seconds: float)
signal silenced

## Lines that mean the same thing take turns.
const TAKES := {
	"ko": ["ko", "ko2", "ko3", "ko4", "ko5", "ko6", "ko7"],
	"ringout": ["ringout", "ringout2", "ringout3", "ringout4", "ringout5", "ringout6", "ringout7"],
	"winner": ["winner", "winner2", "winner3", "winner4", "winner5"], "throw": ["throw", "throw2", "throw3", "throw4"],
	"parry": ["parry", "parry2", "parry3"], "comeback": ["comeback", "comeback2"], "double": ["double", "double2", "double3"],
	"party_next": ["party_next", "party_next2"], "too_soon": ["too_soon", "too_soon2"], "goal": ["goal", "goal2", "goal3"],
	"cloud_return": ["cloud_return", "cloud_return2"], "cloud_up": ["cloud_up", "cloud_up2"], "cloud_slap": ["cloud_slap", "cloud_slap2"], "cloud_slip": ["cloud_slip", "cloud_slip2"],
	"cloud_big_ready": ["cloud_big_ready", "cloud_big_ready2"], "cloud_rally": ["cloud_rally", "cloud_rally2"], "cloud_party": ["cloud_party", "cloud_party2"],
	"toy_strike": ["toy_strike", "toy_strike2"], "toy_freeze_catch": ["toy_freeze_catch", "toy_freeze_catch2"],
	"toy_rocket_fly": ["toy_rocket_fly", "toy_rocket_fly2"], "toy_magnet_snatch": ["toy_magnet_snatch", "toy_magnet_snatch2"],
	"king_stolen": ["king_stolen", "king_stolen2", "king_stolen3"], "king_home": ["king_home", "king_home2", "king_home3"], "king_point": ["king_point", "king_point2", "king_point3"],
	"king_full": ["king_full", "king_full2", "king_full3"], "castle_golden": ["castle_golden", "castle_golden2"],
	"sky_fish": ["sky_fish", "sky_fish2"], "sky_duck": ["sky_duck", "sky_duck2"], "sky_pinata": ["sky_pinata", "sky_pinata2"],
	"sky_duck_squash": ["sky_duck_squash", "sky_duck_squash2"], "sky_pinata_burst": ["sky_pinata_burst", "sky_pinata_burst2"],
	"trip_bells": ["trip_bells", "trip_bells2"], "trip_theft": ["trip_theft", "trip_theft2"],
	"trip_engine": ["trip_engine", "trip_engine2"], "trip_fin": ["trip_fin", "trip_fin2"],
	"trip_heart": ["trip_heart", "trip_heart2"], "trip_rescue": ["trip_rescue", "trip_rescue2"],
	"trip_bakery": ["trip_bakery", "trip_bakery2"], "trip_express": ["trip_express", "trip_express2"],
	"trip_bay": ["trip_bay", "trip_bay2"], "trip_factory": ["trip_factory", "trip_factory2"],
	"trip_throne": ["trip_throne", "trip_throne2"], "trip_globe": ["trip_globe", "trip_globe2"],
}
## Remarks about a game that is full of moments: this many seconds between any two of them.
const APART := 6.0

var mixer: Mixer
var said: Array[String] = []
## Lines that a more important one talked over.
var cut := 0

## Seconds he takes a breath before he says something that does not matter much.
const BREATH := 0.7
const QUICK_BREATH := 0.10

var _player: AudioStreamPlayer
var _rank := 0
var _until := -9.0
var _now := 0.0
var _next := {}
var _last: Dictionary[String, String] = {}
var _remarked := -99.0
var _told: Dictionary[String, float] = {}
## A remark that has to be made, as soon as there is room for it.
var _owed := {}


func _init(through: Mixer) -> void:
	mixer = through
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = &"Announcer"
	add_child(_player)


func is_talking() -> bool:
	return _now < _until


static func venue(title: String) -> String:
	return "map_" + title.to_lower().replace(" ", "_").replace("'", "").replace("’", "")


## Is this line, in any of its takes, next in the queue?
func is_waiting(line: String) -> bool:
	return not _next.is_empty() and (_next.line == line or _next.line in TAKES.get(line, []))


## rank: 1 chatter, 2 rounds, 3 countdown, 5 winners. patience: seconds the line may wait.
func say(line: String, rank := 1, patience := 0.25) -> bool:
	if TAKES.has(line):
		var pool: Array = TAKES[line].filter(func(take: String) -> bool: return SoundBank.has("say_" + take) and take != _last.get(line, ""))
		if pool:
			# The first expedition take carries the instruction.
			var take: String = pool.front() if line.begins_with("trip_") else pool[SoundBank.dice.randi_range(0, pool.size() - 1)]
			line = take
	if not SoundBank.has("say_" + line):
		return false
	if _wait_for_space(rank):
		if _next.is_empty() or _now > _next.until or rank >= _next.rank:
			_next = {line = line, rank = rank, until = _now + patience}
		return false
	_speak(line, rank)
	return true


func _wait_for_space(rank: int) -> bool:
	if rank >= 3:
		return is_talking() and rank <= _rank
	return _now < _until + (QUICK_BREATH if rank == 2 else BREATH)


## Like say, for what happens over and over: not so soon after the last remark, not the same thing again
## within `least` seconds, and never in the middle of a line that matters as much. `must` waits for its turn.
func remark(line: String, rank := 1, least := 20.0, must := false) -> bool:
	if _now - _remarked < APART or _wait_for_space(rank):
		if must:
			_owed = {line = line, rank = rank}
		return false
	if _now - _told.get(line, -999.0) < least or not say(line, rank, 0.0):
		return false
	_told[line] = _now
	_remarked = _now
	return true


func drop_pending() -> void:
	_next = {}
	_owed = {}


func hush() -> void:
	drop_pending()
	_until = -9.0
	_player.stop()
	mixer.commentary(0.)
	silenced.emit()


func _process(delta: float) -> void:
	_now += Tempo.real(delta)
	if _next and _now > _next.until:
		_next = {}
	if _owed and _now - _remarked >= APART and not _wait_for_space(_owed.rank):
		var owed := _owed
		_owed = {}
		remark(owed.line, owed.rank, 0.0)
	if is_talking():
		return
	if _player.playing:
		_player.stop()
	if _next and not _wait_for_space(_next.rank):
		var next := _next
		_next = {}
		_speak(next.line, next.rank)


func _speak(line: String, rank: int) -> void:
	var id := "say_" + line
	if _next and _next.rank <= rank:
		_next = {}
	if is_talking():
		cut += 1
	_player.stop()
	_player.stream = SoundBank.stream(id)
	_player.volume_linear = SoundBank.gain(id) * 0.95
	_player.play(SoundBank.start(id))
	_rank = rank
	_until = _now + SoundBank.length(id) + 0.05
	for family: String in TAKES:
		if line in TAKES[family]:
			_last[family] = line
			break
	said.append(line)
	mixer.commentary(SoundBank.length(id))
	spoken.emit(line, SoundBank.length(id))
