class_name Sound
extends Node
## Decides what is heard. Fights are followed through Bus; menus call the ui_ functions.

const VOICE_GAP := 0.55
const ChapterFoley = preload("res://front/sound/chapter_foley.gd")
## How each animal shifts its voice family, so two with the same family still differ.
const PITCH := [0.98, 1.05, 1.04, 0.95, 1.0, 0.86, 0.92, 0.98, 1.08, 1.13, 1.0, 0.9]
## Moments that come in bursts, and the least time between two of the same. The rest may follow at once.
const GAPS := {
	"ball_nudge": 0.4, "ball_save": 0.25, "crowd_catch": 1.6, "crowd_goal": 2.0, "crowd_laugh": 2.0, "gate_warn": 0.8,
	"boss_tug": 0.42, "boss_clink": 0.14, "boss_mouse": 0.55, "boss_mouse_pop": 0.12, "boss_mouse_bite": 0.3, "boss_tell": 0.3, "boss_crank": 0.5, "boss_pant": 1.0, "boss_hurt": 0.12,
	"toy_land": 0.15, "toy_bubble": 0.15, "toy_bubble_bat": 0.15, "toy_bubble_pop": 0.12, "toy_cushion_leak": 0.4,
	"toy_magnet_hum": 1.0, "toy_magnet_snatch": 0.2, "toy_skate_roll": 0.3, "toy_ice_hit": 0.1, "toy_bowl_roll": 0.5, "toy_bowl_drop": 0.15, "toy_strike": 0.5,
	"cloud_throw": 0.06, "cloud_fish_down": 0.25, "cloud_peel_down": 0.12,
	"king_grab": 0.6, "king_fly": 1.2, "king_stolen": 1.5, "king_point": 1.5, "jelly": 0.15, "cake_grow": 0.5, "catapult_on": 0.3, "catapult_ready": 0.2, "pumpkin_lit": 0.15,
	"wafer_rattle": 1.0, "wafer_break": 0.28, "wafer_crack": 0.12, "cream_splat": 0.1,
	"sky_fish_down": 0.16, "cloud_slap": 0.12, "sky_duck_squeak": 0.22, "sky_pinata_hit": 0.1, "sky_candy": 0.09,
}
## What the announcer says about what is thrown from the clouds and done with toys, and how many seconds at least until he does again.
const REMARKS := {"cloud_return": 10.0, "cloud_slap": 45.0, "cloud_slip": 45.0, "cloud_up": 120.0,
	"toy_strike": 6.0, "toy_freeze_catch": 45.0, "toy_rocket_fly": 45.0, "toy_magnet_snatch": 45.0,
	"sky_duck_squash": 20.0, "sky_pinata_burst": 6.0,
	"cloud_big_ready": 60.0, "cloud_rally": 15.0, "cloud_party": 20.0,
	"claw_turn": 45.0, "claw_catch": 40.0, "claw_save": 15.0, "claw_drop": 20.0, "claw_free": 30.0}
## What falls from the sky once a round. The announcer says what is coming in every mode.
const SKY := ["sky_fish", "sky_duck", "sky_pinata"]

var mixer := Mixer.new()
var music := Bed.new(&"Music")
var ambience := Bed.new(&"Ambience")
var announcer := Announcer.new(mixer)
var chapter_calls := preload("res://front/sound/chapter_calls.gd").new(announcer)
var game: Match
var _race_explained := false

var _now := 0.0
var _spoke: Dictionary[Fighter, float] = {}
var _any_voice := -9.0
var _crowd := -9.0
var _chatter := -9.0
var _called := -9.0
var _outs: Array[float] = []
var _step_side := 0
var _moments: Dictionary[String, float] = {}
## Seconds until a king who is being carried off complains again, by side.
var _whines: Array[float] = [0.0, 0.0]


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	for part: Node in [mixer, music, ambience, announcer]:
		add_child(part)
	Bus.hit.connect(_on_hit)
	Bus.blocked.connect(_on_blocked)
	Bus.knocked_out.connect(_on_knocked_out)
	Bus.woke.connect(func(fighter: Fighter) -> void:
		mixer.play("wake", 0.45, &"voice", fighter.center(), Mixer.vary()))
	Bus.swung.connect(_on_swung)
	Bus.charging.connect(_on_charging)
	Bus.grabbed.connect(_on_grabbed)
	Bus.thrown.connect(_on_thrown)
	Bus.jumped.connect(_on_jumped)
	Bus.landed.connect(_on_landed)
	Bus.stepped.connect(_on_stepped)
	Bus.ledge_caught.connect(func(fighter: Fighter) -> void:
		mixer.play("climb", 0.6, &"move", fighter.center(), Mixer.vary(), 0.3)
		if not fighter.is_bot:
			crowd("crowd_gasp", 0.35))
	Bus.emoted.connect(_on_emoted)
	Bus.fell_out.connect(_on_fell_out)
	Bus.arena_warning.connect(_on_arena_warning)
	Bus.arena_moment.connect(_on_arena_moment)
	Bus.mode_moment.connect(_on_mode_moment)
	Bus.round_ended.connect(_on_round_ended)
	Bus.match_ended.connect(_on_match_ended)


func follow(match_node: Match) -> void:
	game = match_node
	_spoke.clear()
	game.counted.connect(_on_counted)
	game.sudden_death.connect(func() -> void:
		mixer.play("horn", 0.6, &"arena")
		announcer.say("sudden", 4, 1.0))


func menu_music(track := "music_menu") -> void:
	game = null
	music.play(track)
	ambience.play("")
	mixer.heat(0.0)
	mixer.muffle(false)


func arena_music(arena: Arena) -> void:
	music.play(arena.music)
	ambience.play(arena.ambience)


func ui(name: String, volume := 0.6, pitch := 1.0) -> void:
	mixer.play("ui_" + name, volume, &"ui", Vector3.INF, pitch, 0.03)


func _process(delta: float) -> void:
	_now += Tempo.real(delta)
	var rate := 1.0
	if game and game.phase == Match.Phase.FIGHT:
		var left := game.living().size()
		var late := 1.0 - clampf(game.clock / 25.0, 0.0, 1.0)
		var tense := maxf(late, 0.75 if left == 2 else 0.0)
		mixer.heat(maxf(tense, 0.6 if game.is_match_point() else 0.0))
		if game.mode is CastleMode:
			_kings(game.mode, delta)
			var storm := (game.mode as CastleMode).storm
			if storm:
				rate = storm.music_rate()
	music.speed(rate)


# ---- Fighting ---------------------------------------------------------------------------

func _on_hit(target: Fighter, by: Fighter, move: StringName, power: float, point: Vector3, _direction: Vector3) -> void:
	var s := clampf(power / 14.0, 0.15, 1.1)
	var level := _presence(point, target, by)
	var tune := Mixer.vary(70.0) * lerpf(1.08, 0.9, s)
	# Three layers: the smack says what hit, the body says how hard, the squeak says it is a toy.
	match move:
		&"kick", &"dropkick":
			mixer.play("kick", (0.35 + 0.35 * s) * level, &"impact", point, tune)
		&"headbutt":
			mixer.play("bonk", (0.55 + 0.35 * s) * level, &"impact", point, tune)
		&"bell":
			mixer.play("bell_toll", 0.85, &"arena", point, Mixer.vary(20.0), 0.5)
		_:
			if s < 0.62:
				mixer.play("punch_light", (0.45 + 0.5 * s) * level, &"impact", point, tune)
			else:
				mixer.play("punch_heavy", (0.5 + 0.45 * s) * level, &"impact", point, tune)
	if s > 0.4:
		mixer.play("thud", (0.2 + 0.4 * s) * level, &"impact", point, tune * 0.88, 0.05, 0.012)
	if s > 0.72:
		mixer.play("punch_big", 0.75 * s * level, &"impact", point, tune * 0.94, 0.12)
		mixer.duck(0.5, 0.28)
	if s > 0.55 and SoundBank.dice.randf() < 0.5:
		mixer.play("squeak", 0.22 * level, &"impact", point, _pitch(target) * Mixer.vary(), 0.4, 0.04)
	if SoundBank.dice.randf() < 0.35 + 0.5 * s:
		voice(target, "ouch", 0.5 + 0.35 * s)
	if s > 0.85 and (not target.is_bot or by and not by.is_bot):
		crowd("crowd_gasp", 0.4)


func _on_blocked(target: Fighter, by: Fighter, power: float, point: Vector3, perfect: bool) -> void:
	var level := _presence(point, target, by)
	if perfect:
		mixer.play("parry", 0.85 * level, &"impact", point, Mixer.vary())
		mixer.duck(0.55, 0.22)
		if not target.is_bot:
			_quip("parry")
	else:
		mixer.play("plush", (0.45 + power * 0.025) * level, &"impact", point, Mixer.vary(80.0))


func _on_knocked_out(target: Fighter, by: Fighter, _seconds: float) -> void:
	mixer.play("stars", 0.5 * _presence(target.center(), target, by), &"arena", target.center(), Mixer.vary(), 0.5, 0.22)
	voice(target, "yawn", 0.45, 0.65)
	if by and not by.is_bot or not target.is_bot:
		_quip("ko")


func _on_swung(fighter: Fighter, move: StringName) -> void:
	var big := move in [&"haymaker", &"dropkick", &"dash"]
	mixer.play("whiff", (0.4 if big else 0.26) * _presence(fighter.center(), fighter), &"move", fighter.center(), Mixer.vary(90.0) * (0.78 if big else 1.0), 0.05)
	if big or SoundBank.dice.randf() < 0.18:
		voice(fighter, "grunt", 0.4)


func _on_charging(fighter: Fighter, full: bool) -> void:
	mixer.play("charge_full" if full else "charge", (0.5 if full else 0.28) * _presence(fighter.center(), fighter), &"move", fighter.center(), 1.0, 0.25)


func _on_grabbed(fighter: Fighter, target: Node3D) -> void:
	if target is CastleKing:
		mixer.play("king_grab", 0.8, &"voice", target.global_position, Mixer.vary(40.0), GAPS.king_grab)
		_whines[(target as CastleKing).side] = 1.3
	mixer.play("grab", 0.6 * _presence(fighter.center(), fighter, target as Fighter), &"move", fighter.center(), Mixer.vary())
	if target is Fighter and SoundBank.dice.randf() < 0.5:
		voice(target, "ouch", 0.4)


func _on_thrown(fighter: Fighter, target: Node3D, power: float) -> void:
	mixer.play("throw", 0.65 * _presence(fighter.center(), fighter, target as Fighter), &"impact", fighter.center(), Mixer.vary())
	voice(fighter, "grunt", 0.55)
	if target is Fighter and power > 9.0 and (not fighter.is_bot or not (target as Fighter).is_bot):
		_quip("throw")


func _on_jumped(fighter: Fighter) -> void:
	mixer.play("jump", 0.3 * _presence(fighter.center(), fighter), &"move", fighter.center(), _pitch(fighter) * Mixer.vary(), 0.06)
	if SoundBank.dice.randf() < 0.15:
		voice(fighter, "grunt", 0.28)


func _on_landed(fighter: Fighter, speed: float) -> void:
	if speed < 2.5:
		return
	var s := clampf(speed / 13.0, 0.15, 1.0)
	mixer.play("thud" if fighter.is_limp() else "land", (0.18 + 0.5 * s) * _presence(fighter.center(), fighter), &"move", fighter.center(), Mixer.vary(80.0) * lerpf(1.1, 0.9, s), 0.06)


func _on_stepped(fighter: Fighter, foot: Vector3, running: bool) -> void:
	# Bots' feet are felt more than heard, or eight animals sound like rain.
	var level := 0.34 if not fighter.is_bot else 0.13
	_step_side = 1 - _step_side
	mixer.play("step", level * (1.25 if running else 1.0), &"move", foot, Mixer.vary(110.0) * (1.05 if _step_side else 0.96), 0.045)


func _on_emoted(fighter: Fighter, emote: int) -> void:
	match emote:
		1:
			_call(fighter, 0.7)
		2:
			voice(fighter, "cheer", 0.6)
		3:
			voice(fighter, "giggle" if SoundBank.dice.randf() < 0.6 else "taunt", 0.65)
		4:
			voice(fighter, "snore", 0.55)


func _on_fell_out(fighter: Fighter, by: Fighter) -> void:
	mixer.play("fall", 0.42, &"arena", fighter.center(), _pitch(fighter), 0.4)
	mixer.duck(0.4, 0.7)
	if game and game.mode is Expedition:
		# An ally is coming back. No ring-out call or heckling on a rescue.
		if fighter.team != 0 and by and by.team == 0:
			crowd("crowd_cheer", 0.33)
		return
	_outs = _outs.filter(func(at: float) -> bool: return _now - at < 1.6)
	_outs.append(_now)
	# Bots shoving bots off get a word now and then. People always do.
	var ours := not fighter.is_bot or by != null and not by.is_bot
	if game and game.is_let_off(fighter):
		if not fighter.is_bot:
			_called = _now
			announcer.say("too_soon", 2, 0.4)
	elif ours or _now - _called > 6.0:
		if _outs.size() == 2:
			_called = _now
			announcer.say("double", 2, 0.85)
		elif _outs.size() == 1:
			_called = _now
			announcer.say("ringout", 2, 0.4)
	if by and by != fighter:
		crowd("crowd_cheer", 0.55 if not by.is_bot else 0.32)
	else:
		# Nobody pushed them: the crowd giggles.
		crowd("laugh", 0.45)


func _on_arena_warning(id: StringName, _text: String) -> void:
	var name := String(id)
	# What is coming from the sky has a sound of its own.
	if name == "sky":
		return
	if "bell" in name:
		mixer.play("swing", 0.55, &"arena", Vector3.INF, 0.9, 0.8)
		mixer.play("chime", 0.3, &"arena", Vector3.INF, 1.0, 1.5)
	else:
		mixer.play("tick", 0.6, &"arena", Vector3.INF, 0.8, 0.3)
		mixer.play("tick", 0.6, &"arena", Vector3.INF, 0.8, 0.1, 0.16)


## Arenas name their moments; the first known word in the name picks the sound.
func _on_arena_moment(id: StringName, point: Vector3, power: float) -> void:
	var volume := clampf(0.4 + 0.5 * power, 0.2, 1.0)
	if SoundBank.has(String(id)):
		mixer.play(String(id), volume, &"arena", point, Mixer.vary(30.0), GAPS.get(String(id), 0.08))
		if id == &"toy_strike":
			crowd("crowd_cheer", 0.5)
		elif id == &"sky_duck_land":
			mixer.duck(0.45, 0.6)
		elif id == &"sky_pinata_burst":
			mixer.duck(0.45, 0.9)
			crowd("crowd_cheer", 0.5, 0.15)
		_remark(String(id), power)
		return
	# Only said: the thump of the landing is its sound.
	if id == &"sky_duck_squash":
		_remark(String(id), power, 1.5)
		return
	for entry: Array in [
		["bell", "bell_toll", 0.5], ["swing", "swing", 0.5], ["crack", "crack", 0.12], ["crumbl", "crumble", 0.2],
		["gust", "gust", 1.0], ["fan_chain", "updraft", 0.3], ["puff", "puff", 0.15], ["updraft", "updraft", 0.3], ["flame", "flame", 0.12], ["steam", "steam", 0.15], ["hammer", "hammer", 0.3],
		["lava", "lava", 0.2], ["jet", "jet", 0.2], ["whirl", "whirl", 0.8], ["tide", "tide", 1.0], ["warp_up", "warp_up", 0.5], ["warp_down", "warp_down", 0.5],
		["pull", "pull", 0.8], ["rumble", "rumble", 0.6], ["heave", "heave", 0.1], ["rune", "rune", 0.3],
		["croak", "croak", 0.25], ["yelp", "sizzle", 0.15], ["tell", "sizzle", 0.15], ["burst", "burst", 0.5], ["stomp", "heave", 0.3], ["squash", "plush", 0.2],
		["boing", "jump", 0.15], ["ball_bounce", "plush", 0.1], ["bubble", "bubble", 0.1], ["fall", "crumble", 0.2],
		["chime", "chime", 0.6], ["mist", "mist", 0.4], ["splash", "splash_big", 0.2], ["chain", "chime", 0.5], ["stone", "crumble", 0.2],
	]:
		if entry[0] in String(id):
			mixer.play(entry[1], volume, &"arena", point, Mixer.vary(30.0), entry[2])
			if entry[0] == "bell":
				mixer.duck(0.45, 1.0)
			return
	mixer.play("thud", volume * 0.7, &"arena", point, Mixer.vary(), 0.15)


func _remark(name: String, power: float, patience := 0.8) -> void:
	if not REMARKS.has(name) or power < 0.6 or _now - _moments.get(name, -999.0) <= REMARKS[name]:
		return
	if announcer.say(name, 1, patience) or announcer.is_waiting(name):
		_moments[name] = _now


## What to play for a moment of a mode that has no recording of its own yet.
const STAND_INS := {
	"crown_drop": "chime", "crown_get": "parry", "crown_loose": "stars", "crown_near": "tick", "bomb_tick": "tick", "bomb_pass": "bonk", "bomb_tie": "chime", "bomb_bang": "burst", "bomb_hiss": "sizzle",
}
## In the castles a pumpkin goes off, not a clock.
const CASTLE := {"bomb_bang": "pumpkin_bang"}
## What the announcer says there: how much it matters, and how many seconds at least until he says it again.
const CASTLE_REMARKS := {
	"king_stolen": [1, 20.0], "king_home": [1, 15.0], "king_point": [2, 0.0], "king_full": [1, 40.0],
	"golden": [4, 0.0], "castle_burp": [1, 55.0], "castle_teammate": [1, 36.0], "castle_pastry": [1, 65.0],
}


func _on_mode_moment(id: StringName, point: Vector3, power: float) -> void:
	var name := String(id)
	if game and game.mode is Expedition and SoundBank.has(name):
		ChapterFoley.play(mixer, game.mode, id, point, power)
		chapter_calls.moment(game.mode, id, power)
		return
	# Both halves should hear the bell clearly, even across the river.
	if id == &"castle_alarm":
		mixer.duck(0.55, 1.8)
		mixer.play("castle_alarm", 0.91, &"cue", Vector3.INF, 1.0, 1.5)
		if game and game.mode is CastleMode and game.clock >= 55.0 and not (game.mode as CastleMode).golden:
			announcer.say("castle_frenzy", 2, 0.95)
		return
	# The boss talks: his own voice untuned, one line at a time, and the music makes room.
	if name.begins_with("boss_v_"):
		mixer.duck(0.6, mixer.play(name, power, &"boss", point))
		return
	var castle := game.mode as CastleMode if game else null
	if castle:
		name = CASTLE.get(name, name)
	var family: String = name if SoundBank.has(name) else STAND_INS.get(name, "")
	if family:
		var group := &"crowd" if name.begins_with("crowd_") else &"arena"
		mixer.play(family, clampf(power, 0.1, 1.0), group, point, Mixer.vary(25.0), GAPS.get(name, 0.05))
	if name in SKY:
		# Above chatter, below the countdown and sudden death. News may wait for a line to end.
		mixer.duck(0.5, 1.6)
		announcer.say(name, 2, 1.5)
		return
	if castle:
		_castle_remark(castle, name, point)
		return
	if game and game.mode is Expedition:
		chapter_calls.moment(game.mode, id, power)
		return
	# Said once in a while, not at every pass.
	if SoundBank.has("say_" + name) and _now - _moments.get(name, -99.0) > 12.0:
		_moments[name] = _now
		announcer.say(name, 2, 0.5)


func _castle_remark(castle: CastleMode, name: String, point: Vector3) -> void:
	match name:
		"golden":
			if not _race_explained:
				announcer.drop_pending()
				_race_explained = announcer.say("castle_race", 4, 0.8)
				return
		"king_burp": name = "castle_burp"
		"king_catch": name = "castle_teammate"
		"wafer_break":
			if castle.storm and castle.storm.finale:
				return
			name = "castle_pastry"
		"king_eat":
			if not castle.kings.any(func(king: CastleKing) -> bool: return king.bites >= CastleKing.MOST and king.global_position.distance_to(point) < 0.5):
				return
			name = "king_full"
		"king_point":
			mixer.duck(0.35, 1.9)
			# The last one belongs to the winner.
			if castle.golden or castle.score.max() >= castle.target():
				return
	if CASTLE_REMARKS.has(name):
		var how: Array = CASTLE_REMARKS[name]
		announcer.remark("castle_golden" if name == "golden" else name, how[0], how[1], name == "golden")


## A king under a rival's arm squeaks all the way.
func _kings(castle: CastleMode, delta: float) -> void:
	for king in castle.kings:
		_whines[king.side] -= delta
		if _whines[king.side] <= 0.0 and king.is_stolen():
			_whines[king.side] = SoundBank.dice.randf_range(1.5, 2.6)
			mixer.play("king_carried", 0.65, &"voice", king.global_position, Mixer.vary(70.0), 0.6)


# ---- Rounds -----------------------------------------------------------------------------

func _on_counted(number: int) -> void:
	if number == 0:
		chapter_calls.begin()
		if game and game.mode is Expedition:
			ChapterFoley.go(mixer, game.mode)
		else:
			mixer.play("horn", 0.55, &"arena")
		announcer.say("go", 3)
		mixer.heat(0.0)
		return
	mixer.play("tick", 0.7, &"arena", Vector3.INF, 1.0 + 0.06 * (3 - number), 0.2)
	if game.round_number == 1:
		announcer.say(str(number), 3)
	elif game.is_match_point():
		announcer.say("final" if game.wins.count(game.setup.wins - 1) >= game.fighters.size() else "matchpoint", 2)
	elif game.round_number <= 5:
		announcer.say("round%d" % game.round_number, 2)


func _on_round_ended(winner: Fighter) -> void:
	if game and game.mode is Expedition:
		announcer.drop_pending()
		ambience.play("")
	else:
		announcer.hush()
	mixer.heat(0.0)
	if winner == null and game and game.lost:
		return
	if winner == null:
		announcer.say("draw", 4, 1.0)
		return
	mixer.duck(0.3, 1.4)
	mixer.play("confetti", 0.6, &"arena", Vector3.INF, 1.0, 0.3, 0.1)
	crowd("crowd_cheer", 0.75, 0.15, true)
	voice(winner, "cheer", 0.8, 0.45)
	if game and not game.winner:
		mixer.play("sting", 0.7, &"arena", Vector3.INF, 1.0, 1.0, 0.1)


func _on_match_ended(winner: Fighter) -> void:
	if game and game.mode is Expedition:
		mixer.duck(0.35, 2.1)
		announcer.say("trip_" + String((game.mode as Expedition).stop.id), 2, 2.4)
		return
	mixer.play("jingle", 0.8, &"arena", Vector3.INF, 1.0, 1.0, 0.1)
	mixer.duck(0.15, 3.0)
	if game and game.worst_gap[winner.seat] >= 2:
		announcer.say("comeback", 5, 1.5)
	announcer.say(("p%d" % (winner.seat + 1)) if not winner.is_bot and winner.team < 0 else "winner", 5, 2.5)


## Results screen: the crowd claps, the last-placed animal sighs.
func podium(first: int, last: int) -> void:
	crowd("applause", 0.6, 0.3, true)
	_animal_voice(first, "cheer", 0.75, 0.7)
	if last >= 0:
		_animal_voice(last, "yawn", 0.4, 2.6)


## An animal says its own word: picked in a menu, or waving in a fight.
func hello(animal: int) -> void:
	mixer.play("call_" + Roster.ANIMALS[animal].kind, 0.6, &"voice", Vector3.INF, PITCH[animal] * Mixer.vary(20.0), 0.08)


func crowd(family: String, volume: float, delay := 0.0, always := false) -> void:
	# One reaction at a time: a pile-up is one cheer, not a wall of noise.
	if not always and _now - _crowd < 1.7:
		return
	_crowd = _now
	mixer.play(family, volume, &"crowd", Vector3.INF, Mixer.vary(40.0), 0.8, delay)


func voice(fighter: Fighter, kind: String, volume: float, delay := 0.0) -> void:
	if fighter == null or _now - _spoke.get(fighter, -9.0) < VOICE_GAP or _now - _any_voice < 0.09:
		return
	_spoke[fighter] = _now + delay
	_any_voice = _now
	_animal_voice(fighter.animal, kind, volume * _presence(fighter.center(), fighter), delay, fighter.center())


func _call(fighter: Fighter, volume: float) -> void:
	mixer.play("call_" + Roster.ANIMALS[fighter.animal].kind, volume, &"voice", fighter.center(), _pitch(fighter), 0.2)


func _animal_voice(animal: int, kind: String, volume: float, delay := 0.0, at := Vector3.INF) -> void:
	var family := "v_%s_%s" % [Roster.ANIMALS[animal].voice, kind]
	mixer.play(family, volume, &"voice", at, PITCH[animal] * Mixer.vary(45.0), 0.12, delay)


func _pitch(fighter: Fighter) -> float:
	return PITCH[fighter.animal]


func _quip(line: String) -> void:
	if game and game.mode is Expedition:
		return
	if _now - _chatter > 6.0:
		_chatter = _now
		announcer.say(line, 1, 0.2)


## What people do is loud. Bots brawling far from everybody are a murmur.
func _presence(at: Vector3, a: Fighter = null, b: Fighter = null) -> float:
	if a and not a.is_bot or b and not b.is_bot:
		return 1.0
	if game == null:
		return 0.8
	var best := 99.0
	for fighter in game.living():
		if not fighter.is_bot:
			best = minf(best, fighter.center().distance_to(at))
	return 0.75 if best == 99.0 else clampf(0.95 - best / 22.0, 0.35, 0.8)
