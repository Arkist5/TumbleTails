class_name ReplayCues
extends RefCounted
## One clock for the slow motion and its sound. Trigger on a crossing
## of the picture, so a pause or a shorter frame never loses a cue.

const CONTACT := {
	&"punch": "punch_light", &"kick": "kick", &"dropkick": "kick", &"headbutt": "bonk",
	&"dash": "punch_heavy", &"haymaker": "punch_big", &"bell": "bell_toll", &"bomb": "bomb_bang", &"shot": "ball_smash", &"goal": "goal",
	&"parry": "parry", &"ledge": "grab", &"save": "ball_save", &"tick": "bomb_pass",
	&"button": "boss_button", &"nose": "boss_nose", &"launch": "catapult_fire", &"jelly": "jelly",
	&"swim": "splash_big", &"guard": "king_home", &"lift": "king_grab", &"cake": "king_eat",
	&"catch": "king_catch", &"crown": "crown_drop", &"crown_win": "chime", &"delivery": "king_point",
	&"burp": "king_burp", &"wall": "wafer_break", &"throw": "throw", &"fall": "fall",
	&"toy_chicken": "toy_chicken_big", &"toy_ice": "toy_ice_hit", &"toy_bowl": "toy_bowl_hit",
	&"toy_glove": "toy_glove_hit", &"toy_rocket": "toy_rocket_bang", &"toy_mallet": "toy_mallet_hit",
}

## The lead sound follows the camera's subject. Many chapter shots celebrate
## a skill or a close shave, without anyone getting hit at all.
const CHAPTER := {
	&"buddy_up": "buddy_up", &"service_bell": "service_bell", &"heart_biscuit": "heart_biscuit",
	&"bake_theft": "bake_theft", &"bake_relay": "king_catch", &"butter_block": "parry",
	&"butter_hit": "bonk", &"bakery": "cake_in",
	&"last_train": "jump", &"semaphore": "signal_parry", &"express": "ticket_punched",
	&"gun_save": "powder_save", &"sea_parry": "powder_save", &"seal_done": "seal_done", &"bay": "all_hands",
	&"double_dutch": "rope_skip", &"stamp_hit": "stamp_hit", &"switch_hit": "switch_hit",
	&"crate_star": "crate_star", &"claw_save": "claw_free", &"claw_free": "claw_free",
	&"claw_drop": "claw_drop", &"factory": "motor_stop",
	&"king_parry": "royal_block", &"royal_leap": "royal_skip", &"wish_caught": "wish_caught",
	&"heart_together": "heart_together", &"heart_break": "heart_break", &"throne": "king_unravels", &"globe": "king_unravels",
}
## Secondary sounds land on the recorded picture, including variable flight
## times. Keep machinery in unrelated lanes out of a close-up.
const BACKING := {
	&"king_pass": [&"bake_relay", &"bakery"], &"bake_roll": [&"butter_block", &"butter_hit"],
	&"signal_sweep": [&"semaphore"], &"car_detached": [&"last_train"], &"last_train": [&"last_train"],
	&"deck_gun": [&"gun_save"], &"shark_leap": [&"sea_parry", &"gun_save"],
	&"pump_stroke": [&"seal_done"], &"claw_catch": [&"claw_free", &"claw_save", &"claw_drop"],
	&"ram_rope": [&"double_dutch"], &"king_sweep": [&"royal_leap", &"king_parry"],
	&"king_slam": [&"king_parry"], &"wish_returned": [&"wish_caught"], &"candle_lit": [&"wish_caught"],
	&"royal_spin": [&"throne"], &"bobbin_small": [&"throne"], &"flurry_happy": [&"globe"], &"flurry_ouch": [&"heart_break", &"heart_together", &"globe"],
	&"snow_burst": [&"heart_break"], &"crown_drops": [&"throne"],
}
## A knock from the scenery is recorded as "prop". The supper roll and
## swinging arm can start moving well before the actual impact.
const HAZARDS := [
	&"bake_roll", &"signal_sweep", &"chomp", &"deck_hit", &"rope_trip", &"stamp_hit",
	&"royal_bow", &"king_slam", &"king_sweep", &"royal_roar", &"wish_fall", &"snow_splat", &"flurry_slide",
]

class Note:
	var at: float
	var family: String
	var volume: float
	var pitch: float
	var bus: StringName

var score: Array[Note] = []
var _next := 0
## Optional sink for an offline movie. Only events on this tape go to it.
var record: Callable


func _add(at: float, family: String, volume: float, pitch := 1.0, bus := &"impact") -> void:
	var note := Note.new()
	note.at = at
	note.family = family
	note.volume = volume
	note.pitch = pitch
	note.bus = bus
	score.append(note)


func plan(play: ReplayMoment, tape: ReplayTape, begin: float) -> void:
	score.clear()
	if play.move in CHAPTER:
		_chapter(play, tape)
	else:
		_party(play, tape)
	score.sort_custom(func(a: Note, b: Note) -> bool: return a.at < b.at)
	_next = 0
	while _next < score.size() and score[_next].at < begin:
		_next += 1


func _chapter(play: ReplayMoment, tape: ReplayTape) -> void:
	var move := play.move
	var at := play.at
	var lead: String = CHAPTER[move]
	var comic := move in [&"stamp_hit", &"claw_drop"]
	var save := move in [&"claw_save", &"buddy_up", &"sea_parry", &"bake_relay", &"seal_done", &"last_train"]
	var delayed := move == &"throne"
	match move:
		&"gun_save", &"sea_parry":
			if play.subject is Chomper:
				lead = "shark_away"
			if move == &"sea_parry":
				_add(at, "parry", .48, .86)
		&"express":
			if play.finale:
				lead = "engine_bell"
		&"semaphore":
			if play.by >= 0:
				lead = "bell_toll"
		&"heart_together", &"heart_break", &"throne", &"globe":
			_add(at - .148, "swing", .34, .84)
			_add(at, "heart_strike", .41, .81)
		&"claw_save", &"buddy_up":
			_add(at + .058, "squeak", .29, 1.12)
	_add(at, lead, .73, .82 if comic else .96)
	var last := {}
	for event in tape.events:
		if event[1] != &"foley" or event[0] < at - play.lead or event[0] > play.window_end():
			continue
		var id: StringName = event[2][0]
		if id not in BACKING or move not in BACKING[id] or event[0] - last.get(id, -1.) < .11:
			continue
		last[id] = event[0]
		_add(event[0], String(id), event[2][2] * (.69 if delayed else .51), .97)
	var celebrate := at + 2.186 if delayed else at
	if play.victim >= 0 and play.victim < tape.fighters.size():
		var animal := tape.fighters[play.victim].animal
		var reaction := "ouch" if comic else "cheer"
		_add(celebrate + .108, "v_%s_%s" % [Roster.ANIMALS[animal].voice, reaction], .34, Sound.PITCH[animal] * .94, &"voice")
	var crowd := "crowd_laugh" if comic else ("crowd_catch" if save else "crowd_goal")
	_add(celebrate + .18, crowd, .27, 1., &"crowd")


func _scenery(play: ReplayMoment, tape: ReplayTape) -> String:
	# Use only the nearest matching event preceding this blow. In the
	# factory another machine might be stamping on the other side.
	for i in range(tape.events.size() - 1, -1, -1):
		var event := tape.events[i]
		if event[0] < play.at - play.lead:
			break
		if event[1] != &"foley" or event[0] > play.at + .012 or event[2][0] not in HAZARDS:
			continue
		var id: StringName = event[2][0]
		if id in [&"rope_trip", &"stamp_hit", &"wish_fall"] and play.point.distance_to(event[2][1]) > 3.1:
			continue
		if event[0] >= play.at - .06:
			return String(id)
		_add(event[0], String(id), .55, .89)
		return "bonk"
	return ""


func _party(play: ReplayMoment, tape: ReplayTape) -> void:
	var move := play.move
	var at := play.at
	var hazard := _scenery(play, tape) if move == &"prop" else ""
	var impact: String = hazard if hazard else CONTACT.get(move, "punch_big")
	var tap := play.family == &"hit" and play.power < Tuning.KO_POWER
	if tap and impact == "punch_big":
		impact = "punch_heavy" if play.power > 7.0 else "punch_light"
	var hard := not tap and (play.power >= Tuning.KO_POWER or move in [&"bomb", &"shot", &"throw", &"bell", &"wall", &"haymaker", &"dropkick"])
	var victory := move in [&"goal", &"shot", &"save", &"delivery", &"crown_win", &"nose"]
	var comic := move in [&"jelly", &"fall", &"swim", &"burp", &"toy_chicken"]
	match move:
		&"bomb":
			for i in 3:
				_add(at - 0.68 + i * 0.22, "bomb_tick", 0.41 + i * 0.10, 0.91 + i * 0.13)
		&"catch": _add(at - 0.68, "king_pass", 0.47, 0.89)
		&"launch":
			_add(at - 0.43, "catapult_ready", 0.4, 0.88)
			_add(at + 0.39, "king_fly" if play.caption == "Royal air mail" else "whiff", 0.48, 0.86)
		&"tick": _add(at - 0.48, "bomb_tick", 0.5)
		&"parry", &"shot", &"nose", &"button": _add(at - 0.15, "swing", 0.31, 0.83)
		_:
			if tap and not hazard:
				_add(at - 0.12, "whiff", 0.25, 1.06)
				_add(at + 0.052, "squeak", 0.38, 1.23)
			elif hard and not hazard:
				_add(at - 0.17, "swing", 0.36, 0.78)
	_add(at, impact, 0.72 if tap else 0.78, 0.77 if hard else 0.93)
	if hard:
		_add(at, "thud", 0.58, 0.64)
	if move == &"shot":
		_add(play.out_at, "goal", 0.48, 0.95)
	if play.victim >= 0 and play.victim < tape.fighters.size() and (victory or hard or comic or move in [&"lift", &"catch", &"launch", &"crown"]):
		var animal := tape.fighters[play.victim].animal
		var reaction := "cheer" if victory or move in [&"catch", &"crown"] else ("grunt" if move in [&"lift", &"launch"] else "ouch")
		_add(at + 0.074, "v_%s_%s" % [Roster.ANIMALS[animal].voice, reaction], 0.46, Sound.PITCH[animal] * 0.90, &"voice")
	var when := play.out_at if move == &"shot" else at
	var crowd := "crowd_goal" if victory else ("crowd_laugh" if comic else "crowd_gasp")
	if tap:
		crowd = "crowd_laugh"
	if move in [&"catch", &"ledge", &"parry"]:
		crowd = "crowd_catch"
	_add(when + 0.13, crowd, 0.22 if tap else 0.34, 1.0, &"crowd")


func advance(at: float, sound: Sound) -> void:
	while _next < score.size() and score[_next].at <= at:
		var note := score[_next]
		_next += 1
		if record.is_valid():
			record.call(note)
		elif sound:
			sound.mixer.play(note.family, note.volume, note.bus, Vector3.INF, note.pitch, 0.02)
