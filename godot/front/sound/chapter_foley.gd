extends RefCounted
## Readable cues across the TV. The crew shares the same instructions.
## The source of a blow, a leak or a motor stays in the world.

const SIGNALS := [
	&"bake_incoming", &"signal_ding", &"loose_car", &"shark_fin", &"light_fuse", &"shark_leap",
	&"stamp_warn", &"owl_echo", &"claw_lock", &"spring_ready", &"spring_twist", &"overbalance",
	&"king_inhale", &"royal_roar", &"star_shower", &"heart_opens",
	&"flurry_growl", &"globe_tip", &"globe_shake",
]
const SHARED := [
	&"buddy_up", &"chapter_clear", &"chapter_lost", &"cake_in", &"service_bell", &"cake_returned",
	&"return_ticket", &"engine_ready", &"engine_bell", &"all_hands", &"hull_low", &"hull_lost",
	&"candle_lit", &"candle_out", &"king_greet", &"king_unravels", &"royal_fury", &"royal_spin",
	&"bobbin_small", &"crown_drops", &"flurry_greet", &"flurry_happy", &"flurry_dizzy",
]
## Several machines are always going. Keep one at the far end of the
## room quieter than the one a player is using, even on a split screen.
const LOCAL := [
	&"stamp_down", &"stamp_warn", &"owl_echo", &"ram_rope", &"boar_rush", &"claw_lock",
	&"claw_miss", &"claw_catch", &"signal_ding", &"signal_sweep", &"car_detached", &"bake_roll",
]
const LEVEL := {
	&"chapter_clear": .62, &"chapter_lost": .82, &"engine_bell": .71, &"cake_in": .63, &"king_greet": .76,
	&"stamp_warn": .66, &"stamp_down": .81, &"boar_rush": .74, &"owl_echo": .75, &"rope_skip": .72,
	&"claw_lock": .79, &"motor_stop": .71, &"claw_miss": .55, &"deck_gun": .79, &"all_hands": .73,
	&"signal_ding": .68, &"car_detached": .89, &"bake_incoming": .72, &"bake_roll": .78,
	&"hull_lost": .75, &"hull_low": .87, &"light_fuse": .74, &"shark_leap": .86,
	&"royal_skip": .65, &"royal_roar": .81, &"drawer_fall": .75, &"royal_wish": .68, &"heart_opens": .87,
	&"heart_strike": .84, &"heart_break": .83, &"royal_tear": .84, &"star_shower": .73,
	&"spring_ready": .83, &"bobbin_small": .91, &"crown_drops": .87, &"royal_fury": .74,
}
const GAPS := {
	&"drawer_fall": .18, &"stamp_down": .11, &"stamp_warn": .16, &"signal_ding": .158,
	&"royal_skip": .23, &"royal_block": .104, &"heart_strike": .069, &"claw_lock": .17,
	&"claw_miss": .23, &"pump_stroke": .095, &"signal_sweep": .236, &"candle_out": .123,
	&"flurry_ouch": .34, &"snow_splat": .09, &"flurry_heave": .2,
}
const EMPHASIS := [&"buddy_up", &"chapter_lost", &"king_unravels", &"heart_break", &"engine_ready", &"hull_low"]


static func go(mixer: Mixer, trip: Expedition) -> void:
	# Bobbin and Flurry make their own noise, on the first frame of a salute.
	if trip.stop.id not in [&"throne", &"globe"]:
		mixer.play(String(trip.stop.id) + "_go", .58, &"cue", Vector3.INF, 1.0, .0, .088)


static func play(mixer: Mixer, trip: Expedition, id: StringName, at: Vector3, power: float) -> void:
	var level: float = power * LEVEL.get(id, .92)
	var signal_tone := id in SIGNALS
	if id in LOCAL:
		var distance := INF
		for fighter in trip.team:
			if trip.active(fighter):
				distance = minf(distance, at.distance_to(fighter.center()))
		level *= lerpf(1.0, .24, smoothstep(5., 14., distance))
	var group := &"arena"
	if signal_tone:
		group = &"warning"
		at = Vector3.INF
	elif id in SHARED:
		group = &"progress"
		at = Vector3.INF
	if id in EMPHASIS:
		mixer.duck(.643, .62)
	var pitch := 1. if signal_tone else Mixer.vary(29.)
	match id:
		&"heart_biscuit", &"ticket_punched":
			pitch = .891 if power < .773 else (1. if power < .921 else 1.189)
		&"service_bell": pitch = 1. if power < .95 else 1.335
		&"signal_ding": pitch = 1. if power < .92 else 1.189
		&"pump_stroke": pitch = 1. if power < .56 else 1.26
		&"heart_opens", &"candle_lit", &"heart_strike", &"heart_together", &"chapter_clear":
			pitch = 1.
	mixer.play(String(id), clampf(level, .058, 1.), group, at, pitch, GAPS.get(id, .055))
