class_name Expedition
extends Mode
## The house team is always side zero. The chapter runs on the same clock,
## damage, throws, jumps and physical animals as a party match. A fall costs
## seconds, hull or a candle, never a seat on the sofa.

## Sent by a chapter when the orchestra should advance mid-match.
signal music_changed(track: String)

const RESCUE_TIME := 0.42
const RESCUE_DISTANCE := 2.25

var sparks := Bursts.new()
## Empty for a chapter which uses its arena theme throughout.
var score_track := ""
var chapter := 0
var hard := false
var stop: Dictionary
var team: Array[Fighter] = []
var guards: Array[Fighter] = []
var elapsed := 0.0
var penalties := 0.0
var falls := 0
var revivals := 0
var success := false
var settled := false
var result := ""
var advice := ""
var medal_bits := 0
## Gold outline while on pace, solid when the goal is complete.
var pending_bits := 0
var value := 0
var report: Dictionary = {}
## How far beyond the shared arena a personal view can follow a throw.
var follow_margin := 14.

## Headline objective, short live count and optional gauge.
var job := ""
var tally := ""
var icon := "compass"
var bar := -1.0
var alert := false
var help := ""
var progress_words: Array[String] = ["", "", ""]
var instant := ""
var instant_colour := Look.SUN
var instant_left := 0.0

var _rescue := 0.0
var _helper: Fighter
var _home: Dictionary[Fighter, Transform3D] = {}
var _recorded := false


func _init() -> void:
	roams = true
	own_score = true
	returns = true
	too_soon = 0.0
	away = 1.8
	headline_high = 0.27
	count_high = 0.32


func begin_match() -> void:
	chapter = game.setup.arena
	stop = Trail.STOPS[chapter]
	hard = game.setup.level >= 2
	for fighter in game.fighters:
		if fighter.team == 0:
			team.append(fighter)
		else:
			guards.append(fighter)
	round_time = float(Trail.duration(chapter, hard, team.size()))
	Bus.knocked_out.connect(_knocked)
	game.returned.connect(_returned)
	add_child(sparks)
	prepare()


func begin_round() -> void:
	sparks.wipe()
	forget_floor()
	_home.clear()
	falls = 0
	revivals = 0
	penalties = 0.0
	elapsed = 0.0
	success = false
	settled = false
	_recorded = false
	result = ""
	advice = ""
	report = {}
	medal_bits = 0
	pending_bits = 0
	value = 0
	instant = ""
	instant_left = 0.0
	job = ""
	tally = ""
	icon = "compass"
	bar = -1.0
	alert = false
	help = ""
	progress_words = ["", "", ""]
	_helper = null
	_rescue = 0.0
	start()


## Chapter hooks. Set up props once, reset them in place each attempt.
func prepare() -> void:
	pass


func start() -> void:
	pass


func advance(_dt: float) -> void:
	pass


func retired(_fighter: Fighter, _by: Fighter) -> void:
	pass


func danger(_victim: Fighter, _by: Fighter) -> void:
	pass


func objective(_fighter: Fighter) -> StringName:
	return &""


func beacons(_hud: Hud, _seat: int, _marks: RefCounted) -> void:
	pass


func aims(_fighter: Fighter) -> Vector3:
	return Vector3.INF


func tick(delta: float) -> void:
	if settled:
		return
	elapsed += delta
	instant_left = maxf(0.0, instant_left - delta)
	if team.size() == 2:
		_help_up(delta)
	advance(delta)


func active(fighter: Fighter) -> bool:
	return fighter and fighter.state != Fighter.State.OUT and not game.fallen.has(fighter)


func on_clock() -> bool:
	return game.phase == Match.Phase.FIGHT and not settled


func set_goal(words: String, picture: String, count := "", fill := -1.0, warning := false) -> void:
	job = words
	icon = picture
	tally = count
	bar = fill
	alert = warning


func notice(text: String, hue := Look.SUN, length := 1.65) -> void:
	instant = text
	instant_left = length
	instant_colour = hue


func cost() -> int:
	return 0 if stop.get("hull",false) else (5 if hard else 3)


func fall_rule() -> String:
	return "Falling overboard floods the hull." if stop.get("hull",false) else "A tumble costs %d seconds." % cost()


func fell(fighter: Fighter, by: Fighter) -> void:
	if not on_clock():
		return
	if fighter.team == 0:
		falls += 1
		var seconds := cost()
		if seconds>0:
			penalties += seconds
			game.clock = maxf(0.0, game.clock - seconds)
			notice("Tumble!   −%d s" % seconds, Color("ff9284"), 1.25)
	retired(fighter, by)
	_home[fighter] = checkpoint(fighter)


func _returned(who: Fighter) -> void:
	_home.erase(who)


func _knocked(victim: Fighter, by: Fighter, _length: float) -> void:
	if on_clock() and game.fighters.has(victim):
		danger(victim, by)


func checkpoint(fighter: Fighter) -> Transform3D:
	var all := game.arena.spawn_points()
	return all[fighter.seat % all.size()]


func return_spot(fighter: Fighter) -> Transform3D:
	if _home.has(fighter) and game.arena.is_safe(_home[fighter].origin, 0.9):
		return _home[fighter]
	return checkpoint(fighter)


func home_of(fighter: Fighter) -> Vector3:
	return return_spot(fighter).origin if game.fallen.has(fighter) else Vector3.INF


func return_look(who: Fighter) -> Vector3:
	var spot := return_spot(who)
	return spot.origin + spot.basis.z * 8.0


func watch_points() -> PackedVector3Array:
	return watch_from(null)


func watch_from(who: Fighter) -> PackedVector3Array:
	var list := PackedVector3Array()
	for animal in team:
		if who and who != animal:
			continue
		var find := aims(animal)
		if find.is_finite() and active(animal) and find.distance_squared_to(animal.center()) < 81.0:
			list.append(find)
	return list


## Hold guard within reach of a dizzy teammate. Let Hurt do its own get-up
## so a moving belt or a rolling deck stays underneath the same two feet.
func can_rescue(who: Fighter) -> bool:
	if team.size() != 2 or who.team != 0 or who.state != Fighter.State.ACTIVE or who.grip.is_busy():
		return false
	var pal := team[1 - who.seat]
	if pal.state != Fighter.State.KNOCKED_OUT or pal.hurt.ko_left <= 0.0 or pal.grip.holder:
		return false
	if who.center().distance_squared_to(pal.center()) > RESCUE_DISTANCE * RESCUE_DISTANCE:
		return false
	return who.driver.look(who.center(), pal.center()).is_empty()


## A stand-in only gets the controls when a pad is disconnected. It should
## still come to the aid of a nearby player, without trying to pick them up.
func assist(who: Fighter) -> Dictionary:
	if team.size() != 2 or who.team != 0 or who.grip.is_busy():
		return {}
	var pal := team[1 - who.seat]
	if not active(pal) or pal.state != Fighter.State.KNOCKED_OUT or pal.hurt.ko_left < 0.54 and _helper != who:
		return {}
	if pal.grip.holder:
		return {rival = pal.grip.holder}
	if who.center().distance_squared_to(pal.center()) > 36.0:
		return {}
	return {spot = pal.global_position, steer = _lend_a_paw}


func _lend_a_paw(bot: Bot, intent: Intent) -> Vector3:
	var pal := team[1 - bot.me.seat]
	if can_rescue(bot.me):
		intent.guard = true
		return Vector3.ZERO
	intent.run = true
	return bot._toward(pal.global_position)


func _help_up(dt: float) -> void:
	for who in team:
		if who.intent.guard and who.strikes.guarding and can_rescue(who):
			var pal := team[1 - who.seat]
			if _helper != who:
				_helper = who
				_rescue = 0.0
			_rescue += dt
			if _rescue >= RESCUE_TIME:
				pal.hurt.ko_left = 0.0
				pal.grace = maxf(pal.grace, 1.0)
				revivals += 1
				_rescue = 0.0
				notice("Back on your paws!", Look.TEAL_TOP)
				Bus.mode_moment.emit(&"buddy_up", pal.center(), 0.85)
				highlight(who, "A helping paw", &"buddy_up", 2.65, pal)
			return
	_rescue = 0.0
	_helper = null


func prompt(fighter: Fighter) -> StringName:
	if not on_clock() or fighter.team != 0:
		return &""
	if can_rescue(fighter):
		# The revive gauge already carries the guard glyph.
		return &""
	return objective(fighter)


func change_score(track: String) -> void:
	score_track = track
	music_changed.emit(track)


## A staged finish can land several seconds before the result.
func mark_clip(_play: ReplayMoment) -> void:
	pass


func highlight(who: Fighter, title: String, action: StringName, weight := 2.5, other: Fighter = null, decisive := false) -> void:
	if game.replay and who:
		game.replay.reel.expedition(who, title, action, weight, other, decisive)


func star(slot: int, earned: bool, words := "", pending := false) -> void:
	if pending and earned:
		pending_bits |= 1 << slot
	else:
		pending_bits &= ~(1 << slot)
	if earned:
		medal_bits |= 1 << slot
	else:
		medal_bits &= ~(1 << slot)
	progress_words[slot] = words


func flourish(point: Vector3, colour: Color, scale_by := 1.0) -> void:
	sparks.spray(Bursts.Kind.STAR, [colour, Look.SUN, Color("fffbf0")], ceili(12.0 * scale_by),
			point, Vector3.UP, 3.65 * scale_by, 2.5, 0.75, {size = 0.115, gravity = 8.0, spin = 7.2})
	sparks.one(Bursts.Kind.RING, colour, point, Vector3.ZERO, 0.38, {size = 0.43, growth = 3.5 * scale_by})


func time_star() -> void:
	star(2, milliseconds() <= int(stop.pace) * 1000, "%.1f s" % (milliseconds() / 1000.0), true)


func milliseconds() -> int:
	return maxi(1, roundi((elapsed + penalties) * 1000.0))


func front() -> Fighter:
	for member in team:
		if active(member) and not member.is_bot:
			return member
	for member in team:
		if active(member):
			return member
	return team[0]


func clear(text: String, hero: Fighter = null, score := 0) -> void:
	if not on_clock():
		return
	if hero == null or hero.team != 0:
		hero = front()
	highlight(hero, text, stop.id, 4.6, null, true)
	value = score if score > 0 else milliseconds()
	if not stop.get("hull", false):
		value = mini(value, roundi(1000.0 * round_time))
	pending_bits = 0
	success = true
	settled = true
	result = text
	Bus.mode_moment.emit(&"chapter_clear", hero.center(), 0.95)
	game.finish_round(hero)


func fail(text: String, clue: String) -> void:
	if not on_clock():
		return
	settled = true
	result = text
	advice = clue
	Bus.mode_moment.emit(&"chapter_lost", front().center(), 0.88)
	game.lose_to_mode(front())


func time_up() -> void:
	fail("Time’s up!", stop.tip)


func headline() -> String:
	return result


func small_print() -> String:
	if not success:
		return "Try again together" if team.size() == 2 else "Give it another go"
	var n := Trail.stars(medal_bits)
	return "%s   •   %d / 3 stars" % [Trail.result_text(chapter, value), n]


## Only human-driven completions go in the family album. Record once,
## including if the result page is later covered by a replay.
func record(passport: Passport) -> void:
	if _recorded:
		return
	_recorded = true
	if not success or not settled:
		return
	var players := 0
	for fighter in team:
		if not game.bot_drives(fighter):
			players += 1
	if players > 0 and not Bench.wanted():
		report = passport.stamp(chapter, hard, team.size(), medal_bits, value, players < team.size())


func show_tag(who: Fighter, seat: int) -> bool:
	if who.team == 0 or not guards.has(who):
		return true
	for hero in team:
		if (seat == -1 or hero.seat == seat) and active(hero) and hero.center().distance_squared_to(who.center()) < 16.5 * 16.5:
			return true
	return false


func draw(hud: Hud) -> void:
	if on_clock():
		TravelHud.score(hud, self)


func draw_in(hud: Hud, seat: int) -> void:
	if not on_clock():
		return
	var marks := preload("res://modes/waypoint.gd").new(hud)
	for hero in team:
		if active(hero):
			marks.protect(hero)
	beacons(hud, seat, marks)
	if team.size() == 2:
		for who in team:
			if (seat < 0 or seat == who.seat) and can_rescue(who):
				TravelHud.rescue(hud, marks, who, team[1 - who.seat], _rescue / RESCUE_TIME)
