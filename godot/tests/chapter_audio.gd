extends SceneTree
## Entire expedition, including saves, the interactive ending, and a quiet
## commentary slider. Exercise the actual mix using the isolated test profile.

const CUES := [
	"buddy_up chapter_clear chapter_lost ui_prepare ui_blow ui_surprise ui_wick ui_shutter",
	"ui_paper ui_stamp",
	"bakery_go king_pass king_catch bake_incoming bake_roll cake_returned service_bell bake_theft",
	"bakery_reset cake_in heart_biscuit",
	"express_go return_ticket engine_ready guard_out engine_bell air_brakes ticket_punched",
	"last_train loose_car car_detached signal_ding signal_sweep signal_parry",
	"bay_go shark_leap all_hands hull_low shark_fin light_fuse bilge_bubble hull_lost pump_stroke",
	"seal_done deck_gun gun_smoke big_splash shark_away powder_save chomp deck_hit guard_out",
	"pirate_out",
	"factory_go owl_echo stamp_warn stamp_down ram_rope boar_rush rope_skip rope_trip stamp_hit",
	"switch_hit motor_stop crate_star claw_lock claw_miss claw_catch claw_free claw_drop",
	"shaft_fall",
	"royal_tear royal_block king_slam king_sweep royal_bow royal_skip royal_roar royal_wish",
	"wish_returned wish_caught wish_fall candle_out heart_opens king_unravels king_greet",
	"spring_ready spring_twist king_inhale star_shower overbalance king_rise royal_fury",
	"heart_together heart_strike heart_break candle_lit drawer_fall royal_spin bobbin_small",
	"crown_drops",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "chapter_audio")
	await kit.open_game()
	var sound: Node = kit.main.sound
	var bank: GDScript = load("res://front/sound/bank.gd")
	var talk: Node = sound.announcer
	var mixer: Node = sound.mixer
	talk.hush()
	await kit.seconds(1.4)
	var families := {}
	var missing := []
	for row: String in CUES:
		for family in row.split(" "):
			if not bank.has(family):
				missing.append(family)
				continue
			families[family] = true
			for take: String in bank._takes[family]:
				if bank.gain(take) <= 0.0 or bank.length(take) <= .05 or bank.info[take].end > bank.stream(take).get_length() + .05:
					missing.append(take)
	kit.check(missing.is_empty(), "%d cues trimmed inside real recordings, missing %s" % [families.size(), missing])
	var scenes := {}
	for stop: Dictionary in load("res://adventure/trail.gd").STOPS:
		var room: Node = (load(stop.scene) as PackedScene).instantiate()
		root.add_child(room)
		var air := String(room.ambience)
		kit.check(bank.has(air) and bank.length(air) >= 9.0 and not scenes.has(air), "dedicated ambience for " + stop.title)
		scenes[air] = true
		room.free()

	var trip: Node = load("res://adventure/expedition.gd").new()
	trip.add_child(trip.sparks)
	var foley: GDScript = load("res://front/sound/chapter_foley.gd")
	for cue: StringName in [&"shark_leap", &"stamp_warn", &"heart_opens"]:
		foley.play(mixer, trip, cue, Vector3.RIGHT * 7., 1.)
	kit.check(mixer.live(&"warning") == 3, "warnings cannot take each other's slots during a combo")
	for voice in mixer._voices:
		if voice.busy and voice.group == &"warning":
			kit.check(voice.flat.playing and voice.flat.pitch_scale == 1., "a steady signal from both halves of the TV")
	var before: int = mixer.played
	for i in 4:
		foley.play(mixer, trip, &"pump_stroke", Vector3.RIGHT, .48)
	kit.check(mixer.played == before + 1, "two pumps together do not double up")
	trip.free()
	await kit.seconds(1.6)
	await _check_voice(kit,talk,mixer)
	_check_reel(kit,bank)
	await kit.finish()


func _check_voice(kit: RefCounted, talk: Node, mixer: Node) -> void:
	var settings: GDScript = load("res://front/app/settings.gd")
	var base := _level(&"Music")
	var animal := _level(&"Voices")
	talk.say("trip_theft")
	await kit.frames(10)
	kit.check(_level(&"Music") < base * .6 and _level(&"Voices") < animal * .6, "character and score make space for the line")
	talk.hush()
	await kit.seconds(1.5)
	kit.check(absf(_level(&"Music") - base) < .001 and absf(_level(&"Voices") - animal) < .001, "ending a line restores both")
	settings.values.announcer = 0
	mixer.apply()
	talk.say("trip_theft", 2)
	await kit.frames(12)
	kit.check(_level(&"Announcer") < .001 and absf(_level(&"Music") - base) < .001
			and absf(_level(&"Voices") - animal) < .001, "no volume dip when commentary is muted")
	settings.values.announcer = 8
	settings.values.voices = 0
	settings.values.effects = 0
	mixer.apply()
	await kit.frames(11)
	kit.check(_level(&"Voices") < .001 and _level(&"Effects") < .001, "ducking respects muted voices and effects")


func _level(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))


func _check_reel(kit: RefCounted, bank: GDScript) -> void:
	var music: RefCounted = load("res://front/replay/cues.gd").new()
	var tape: Node = load("res://front/replay/tape.gd").new()
	var moment: GDScript = load("res://front/replay/moment.gd")
	var play: RefCounted
	var bad := []
	for move: StringName in music.CHAPTER:
		play = moment.beat(-1, 2., move, "", &"adventure", 3.)
		music.plan(play, tape, .0)
		if not music.score.any(func(n: RefCounted) -> bool: return n.family == music.CHAPTER[move] and n.at == play.at):
			bad.append(move)
		for note in music.score:
			if not bank.has(note.family):
				bad.append(note.family)
	kit.check(bad.is_empty(), "%d distinct chapter actions meet the picture, missing %s" % [music.CHAPTER.size(), bad])
	tape.running = true
	tape.now = 1.64
	tape.note(&"foley",[&"deck_gun",Vector3.ZERO,.99])
	tape.now = 1.72
	tape.note(&"foley",[&"pump_stroke",Vector3.RIGHT,.55])
	play = moment.beat(-1, 2., &"gun_save", "", &"broadside", 4.)
	music.plan(play, tape, 1.)
	var fired := []
	music.record = func(n: RefCounted) -> void: fired.append(n.family)
	music.advance(1.63,null)
	kit.check(fired.is_empty(), "wait for the actual firing frame")
	music.advance(1.97,null)
	music.advance(1.97,null)
	kit.check(fired == ["deck_gun"], "the shot sounds once, off-camera pump stays quiet")
	music.advance(2.01,null)
	kit.check(fired == ["deck_gun","powder_save"], "the answer at impact")
	tape.now = 2.34
	tape.note(&"foley",[&"king_sweep",Vector3.RIGHT,.93])
	play = moment.beat(-1, 2.74, &"prop", "", &"hit", 4.)
	play.power = 10.
	music.plan(play,tape,2.)
	kit.check(music.score[0].family == "king_sweep" and music.score[0].at == 2.34
			and music.score[1].at == 2.74, "the arm starts its swing before the knock")
	tape.free()
