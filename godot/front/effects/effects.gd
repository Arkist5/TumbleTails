class_name Effects
extends Node3D
## Everything that flashes, puffs and sparkles in a fight. It only listens to Bus.

const GOLD: Array = [Color("ffd21f"), Color("fff2a8"), Color("ff9a2e")]
const HOT: Array = [Color("ffd21f"), Color("ff5a7a"), Color("fff6b8")]
const DUST: Array = [Color("e9dcc4"), Color("fbf3e2"), Color("d8c7a8")]
const PARTY: Array = [Color("ffd21f"), Color("ff5a7a"), Color("35dbe9"), Color("9be35a"), Color("b78cff"), Color("ff9a2e"), Color("ffffff")]
const WORDS := {
	&"punch": ["POW!", "BAM!"], &"haymaker": ["KAPOW!", "WHAM!"], &"dash": ["BAM!", "POW!"], &"kick": ["BOOT!", "WHACK!"],
	&"dropkick": ["WHAM!", "KABOOM!"], &"headbutt": ["BONK!", "CLONK!"], &"bell": ["DONG!", "BONG!"], &"throw": ["SPLAT!", "THUD!"], &"prop": ["CLONK!", "BONK!"],
	&"toy_mallet": ["SQUEAK!", "SQUASH!"], &"toy_glove": ["BOING!", "POW!"], &"toy_chicken": ["SQUAWK!", "BAWK!"],
	&"toy_magnet": ["BZOING!", "WHUMP!"], &"toy_rocket": ["KABOOM!", "ZOOM!"], &"toy_skates": ["CRASH!", "BUMP!"],
	&"toy_ice": ["CRACK!", "KLONK!"], &"toy_bowl": ["CLATTER!", "BONK!"],
}
const PAWS: Array[StringName] = [&"hand_L", &"hand_R"]
const FEET: Array[StringName] = [&"foot_L", &"foot_R"]
## Seconds between comic words.
const WORD_REST := 3.2

var tempo: Tempo
var bursts := Bursts.new()
var words_shown := 0
## Gives the places of the name tags on the screen.
var names := Callable()
var _words := CanvasLayer.new()

var _trails: Array[SwingTrail] = []
var _dizzy: Dictionary[Fighter, DizzyStars] = {}
var _word_in := 0.0
var _star := DizzyStars.star_mesh(Color("ffd21f"))
var _smoke: Dictionary[Fighter, float] = {}
var _wake: Dictionary[Fighter, Color] = {}


func _init(with: Tempo) -> void:
	tempo = with
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## No comic words over a menu.
func hush(quiet: bool) -> void:
	_words.visible = not quiet


func _ready() -> void:
	add_child(bursts)
	add_child(_words)
	for index in 8:
		var trail := SwingTrail.new()
		_trails.append(trail)
		add_child(trail)
	Bus.hit.connect(_on_hit)
	Bus.blocked.connect(_on_blocked)
	Bus.knocked_out.connect(_on_knocked_out)
	Bus.woke.connect(_on_woke)
	Bus.swung.connect(_on_swung)
	Bus.charging.connect(_on_charging)
	Bus.jumped.connect(func(fighter: Fighter) -> void: _puff(_feet(fighter), 3, 1.3, 0.2))
	Bus.landed.connect(_on_landed)
	Bus.stepped.connect(func(fighter: Fighter, foot: Vector3, running: bool) -> void:
		if running:
			bursts.spray(Bursts.Kind.PUFF, DUST, 1, foot + Vector3.UP * 0.08, -_way(fighter), 0.7, 0.5, 0.42, {size = 0.15, drag = 3.0, growth = 1.8}))
	Bus.grabbed.connect(func(fighter: Fighter, _target: Node3D) -> void:
		bursts.one(Bursts.Kind.RING, Color.WHITE, fighter.center() + _way(fighter) * 0.5, Vector3.ZERO, 0.2, {size = 0.2, growth = 2.4}))
	Bus.thrown.connect(_on_thrown)
	Bus.fell_out.connect(func(fighter: Fighter, _by: Fighter) -> void: _forget(fighter))
	Bus.arena_moment.connect(_on_arena_moment)


## Behind the curtain before a match.
func warm_up(names: String) -> void:
	var first := WarmUp.new(_star, names)
	add_child(first)
	_words.add_child(first.letters())


func clear() -> void:
	_smoke.clear()
	_wake.clear()
	# A cut can land while stars are already fading out, after _forget
	# has dropped the reference. Retire those as well as the active ones.
	_dizzy.clear()
	for child in get_children():
		if child is DizzyStars:
			child.hide()
			child.queue_free()
	for trail in _trails:
		trail.clear()
	for child in _words.get_children():
		if child is CallOut:
			child.hide()
			child.queue_free()
	_word_in = 0.0


## In the reel, let the picture drive the effects. A pause holds every
## spark still. An offline movie can take its time rendering each frame.
func on_tape(step: float) -> void:
	bursts._process(step)
	for child in get_children():
		if (child is SwingTrail or child is DizzyStars) and not child.is_queued_for_deletion():
			child._process(step)


## A puff where somebody leaves the arena.
func poof(at: Vector3) -> void:
	_puff(at, 10, 2.4, 0.42)
	bursts.spray(Bursts.Kind.STAR, GOLD, 5, at, Vector3.ZERO, 3.0, 3.0, 0.5, {size = 0.16, gravity = 8.0, spin = 6.0})


## Somebody is out: a fountain in their colour shoots up from where they went down.
func ring_out(at: Vector3, colour: Color, person: bool) -> void:
	var much := 1.0 if person else 0.65
	var colours: Array = [colour, colour.lerp(Color.WHITE, 0.4), Color("fff6d0")]
	bursts.one(Bursts.Kind.RING, colour, at, Vector3.ZERO, 0.5, {size = 0.6 * much, growth = 5.0})
	bursts.one(Bursts.Kind.RING, Color.WHITE, at, Vector3.ZERO, 0.6, {size = 0.4 * much, growth = 5.0, delay = 0.08})
	for index in int(16 * much):
		var lean := Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)) * 2.4
		bursts.one(Bursts.Kind.STREAK, colours[index % 3], at + lean * 0.12, lean + Vector3.UP * randf_range(8.0, 17.0) * much, randf_range(0.3, 0.55), {size = 0.1, drag = 2.2, stretch = 9.0, delay = randf_range(0.0, 0.08)})
	bursts.spray(Bursts.Kind.STAR, colours, int(14 * much), at, Vector3.ZERO, 4.0, 9.0 * much, 0.9, {size = 0.2 * much, gravity = 13.0, drag = 0.5, spin = 8.0})
	_puff(at, int(10 * much), 3.2, 0.4)


## Two paper cannons beside a winner. It goes up fast, hangs, and comes down slowly.
func cannons(at: Vector3, count: int) -> void:
	for index in count:
		var side := -1.0 if index % 2 else 1.0
		var up := Vector3(-side * randf_range(0.4, 4.2), randf_range(9.0, 17.0), randf_range(-1.8, 1.8))
		bursts.one(Bursts.Kind.CONFETTI, PARTY[index % PARTY.size()], at + Vector3(side * 2.2, -0.4, 0), up, randf_range(2.2, 3.6), {size = randf_range(0.1, 0.17), gravity = 1.7, drag = 2.6, spin = randf_range(-6.0, 6.0), delay = randf_range(0.0, 0.12)})
	for side: float in [-1.0, 1.0]:
		_puff(at + Vector3(side * 2.2, -0.4, 0), 4, 1.4, 0.24)


func confetti(at: Vector3, count := 110, spread := 5.0) -> void:
	for index in count:
		var from := at + Vector3(randf_range(-spread, spread), randf_range(0.0, 2.5), randf_range(-spread * 0.4, spread * 0.4))
		bursts.one(Bursts.Kind.CONFETTI, PARTY[index % PARTY.size()], from, Vector3(randf_range(-0.8, 0.8), randf_range(-0.6, 1.6), randf_range(-0.4, 0.4)), randf_range(2.6, 4.4), {size = randf_range(0.07, 0.13), gravity = 0.7, drag = 0.5, spin = randf_range(-6.0, 6.0), delay = randf_range(0.0, 1.1)})


func _process(delta: float) -> void:
	_word_in -= delta
	# A hard-hit animal leaves a wake until it slows down.
	for who: Variant in _smoke.keys():
		var fighter: Fighter = who if is_instance_valid(who) else null
		if fighter == null or not fighter.visible or fighter.velocity().length() < 6.0:
			_smoke.erase(who)
			_wake.erase(who)
			continue
		_smoke[fighter] -= delta
		if _smoke[fighter] <= 0.0:
			_smoke[fighter] = 0.035
			bursts.one(Bursts.Kind.PUFF, DUST[1], fighter.center(), fighter.velocity() * 0.08, 0.4, {size = 0.24, drag = 3.0, growth = 1.6})
			# The hardest hits also leave a streak in the animal's own colour.
			if _wake.has(fighter):
				var off := Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
				bursts.one(Bursts.Kind.STREAK, _wake[fighter], fighter.center() + off, fighter.velocity() * 0.12, 0.34, {size = 0.09, stretch = 8.0})


func _on_hit(target: Fighter, by: Fighter, move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	var s := clampf(power / 13.0, 0.2, 1.4)
	var ours := not target.is_bot or by != null and not by.is_bot
	var way := direction.normalized()
	if power < Tuning.KO_POWER:
		_tap(s, point, way)
	else:
		_smash(target, s, point, way)
	if tempo and ours and s > 0.6:
		tempo.hit_stop(0.04 if power < Tuning.KO_POWER else 0.03 + 0.05 * minf(1.1, s))
	if power >= Tuning.KO_POWER and _word_in <= 0.0 and WORDS.has(move) and (ours or move == &"bell"):
		var bodies: Array[Vector3] = [target.center(), target.center() + way * 1.6]
		if by:
			bodies.append(by.center())
		_say(WORDS[move].pick_random(), point, bodies, Color("ff4f70") if s > 1.0 else Color("ff9a2e"), 0.5 + 0.25 * s)


## An ordinary blow: a small pop and a few stars, so a flurry of them never hides anybody.
func _tap(s: float, point: Vector3, way: Vector3) -> void:
	bursts.one(Bursts.Kind.FLASH, Color("fff6d0"), point, Vector3.ZERO, 0.1, {size = 0.2 + 0.45 * s})
	bursts.spray(Bursts.Kind.STAR, GOLD, int(1 + 5 * s), point, way, 2.4 + 2.6 * s, 2.4, 0.26 + 0.14 * s, {size = 0.08 + 0.06 * s, gravity = 11.0, drag = 1.6, spin = 9.0})
	if s > 0.55:
		bursts.spray(Bursts.Kind.PUFF, DUST, 2, point, way, 2.2, 0.6, 0.35, {size = 0.16, drag = 3.0, growth = 1.6})


## A blow that knocks out: a wide star-shaped pop, a ring, stars thrown the way the victim goes, and a wake.
func _smash(target: Fighter, s: float, point: Vector3, way: Vector3) -> void:
	bursts.one(Bursts.Kind.FLASH, Color("ffd21f"), point, Vector3.ZERO, 0.2, {size = 0.8 + 0.9 * s, stretch = 2.0})
	bursts.one(Bursts.Kind.FLASH, Color("fffbe8"), point, Vector3.ZERO, 0.12, {size = 0.35 + 0.4 * s})
	bursts.one(Bursts.Kind.RING, Color.WHITE, point, Vector3.ZERO, 0.3, {size = 0.35, growth = 1.6 + 3.2 * s})
	if s > 0.95:
		bursts.one(Bursts.Kind.RING, HOT[1], point, Vector3.ZERO, 0.4, {size = 0.3, growth = 2.0 + 4.0 * s, delay = 0.05})
	bursts.spray(Bursts.Kind.STREAK, GOLD, int(3 + 8 * s), point, way, 11.0 * s, 2.0, 0.24, {size = 0.08, drag = 3.0, stretch = 7.0})
	bursts.spray(Bursts.Kind.STAR, HOT, int(4 + 9 * s), point, way, 4.0 + 5.0 * s, 3.2, 0.4 + 0.25 * s, {size = 0.13 + 0.09 * s, gravity = 10.0, drag = 1.6, spin = 9.0})
	bursts.spray(Bursts.Kind.PUFF, DUST, int(2 + 4 * s), point, way, 2.6, 0.8, 0.45, {size = 0.18 + 0.1 * s, drag = 3.0, growth = 1.7})
	_smoke[target] = 0.0
	if s > 0.95:
		_wake[target] = Look.of(target).lerp(Color.WHITE, 0.25)


func _on_blocked(_target: Fighter, _by: Fighter, _power: float, point: Vector3, perfect: bool) -> void:
	bursts.one(Bursts.Kind.RING, Color("8fe9ff") if perfect else Color.WHITE, point, Vector3.ZERO, 0.24, {size = 0.3, growth = 3.4 if perfect else 2.0})
	if perfect:
		bursts.spray(Bursts.Kind.STAR, [Color("8fe9ff"), Color.WHITE], 7, point, Vector3.ZERO, 4.5, 2.2, 0.4, {size = 0.13, gravity = 6.0, spin = 8.0})
		if tempo:
			tempo.hit_stop(0.05)
	else:
		_puff(point, 3, 1.4, 0.16)


func _on_knocked_out(target: Fighter, _by: Fighter, _seconds: float) -> void:
	if _dizzy.has(target) and is_instance_valid(_dizzy[target]):
		return
	var stars := DizzyStars.new(target, _star)
	_dizzy[target] = stars
	add_child(stars)


func _on_woke(fighter: Fighter) -> void:
	_forget(fighter)
	bursts.one(Bursts.Kind.RING, Color("fff6b8"), fighter.center(), Vector3.ZERO, 0.3, {size = 0.3, growth = 2.8})


func _on_swung(fighter: Fighter, move: StringName) -> void:
	var big := move in [&"haymaker", &"dropkick", &"dash"]
	if not big and move not in [&"kick", &"punch"]:
		return
	for trail in _trails:
		if trail.is_free():
			var colour := Color("ffe9a0", 0.95) if big else Color(1, 1, 1, 0.5)
			trail.follow(fighter, FEET if move in [&"kick", &"dropkick"] else PAWS, Tuning.ATTACKS[move].end + 0.05, colour)
			return


func _on_charging(fighter: Fighter, full: bool) -> void:
	if full:
		var at := Anatomy.at(fighter, &"hand_R")
		bursts.one(Bursts.Kind.FLASH, Color("ffe36b"), at, Vector3.ZERO, 0.2, {size = 0.7})
		bursts.spray(Bursts.Kind.STAR, GOLD, 4, at, Vector3.ZERO, 1.8, 1.8, 0.4, {size = 0.1, gravity = 3.0, spin = 8.0})
	else:
		_puff(_feet(fighter), 3, 1.0, 0.16)


func _on_landed(fighter: Fighter, speed: float) -> void:
	if speed < 3.0:
		return
	var s := clampf(speed / 12.0, 0.2, 1.2)
	var at := _feet(fighter)
	var count := int(4 + 7 * s)
	# A ring of dust that runs out along the floor.
	for index in count:
		var turn := index * TAU / count + randf() * 0.4
		bursts.one(Bursts.Kind.PUFF, DUST[index % DUST.size()], at, Vector3(sin(turn), 0.12, cos(turn)) * (1.6 + 2.2 * s), 0.34 + 0.2 * s, {size = 0.13 + 0.12 * s, drag = 4.0, growth = 1.9})


func _on_thrown(fighter: Fighter, target: Node3D, power: float) -> void:
	bursts.spray(Bursts.Kind.STREAK, [Color.WHITE], 6, fighter.center() + Vector3.UP * 0.5, _way(fighter), 8.0, 1.5, 0.22, {size = 0.06, drag = 2.0, stretch = 7.0})
	if target is Fighter and power > 7.0:
		_smoke[target as Fighter] = 0.0


func _on_arena_moment(id: StringName, point: Vector3, power: float) -> void:
	var name := String(id)
	if "bell" in name:
		bursts.one(Bursts.Kind.RING, Color("ffe7a0"), point, Vector3.ZERO, 0.6, {size = 0.8, growth = 5.0 * power})
		bursts.one(Bursts.Kind.RING, Color("ffe7a0"), point, Vector3.ZERO, 0.8, {size = 0.6, growth = 8.0 * power, delay = 0.1})
	elif not name.begins_with("toy_") and not name.begins_with("cloud_"):
		_puff(point, int(5 + 8 * power), 2.6 * power + 0.6, 0.35)


func _say(word: String, at: Vector3, bodies: Array[Vector3], colour: Color, size: float) -> void:
	_word_in = WORD_REST
	words_shown += 1
	_words.add_child(CallOut.new(word, colour, size, at, bodies, names.call() if names.is_valid() else [] as Array[Rect2]))


func _puff(at: Vector3, count: int, speed: float, size: float) -> void:
	bursts.spray(Bursts.Kind.PUFF, DUST, count, at, Vector3.ZERO, speed, 0.4, 0.45, {size = size, drag = 3.6, growth = 1.8})


func _forget(fighter: Fighter) -> void:
	if _dizzy.has(fighter):
		if is_instance_valid(_dizzy[fighter]):
			_dizzy[fighter].leave()
		_dizzy.erase(fighter)


static func _feet(fighter: Fighter) -> Vector3:
	return fighter.center() + Vector3.DOWN * (0.3 if fighter.is_limp() else 0.72)


static func _way(fighter: Fighter) -> Vector3:
	return Vector3(sin(fighter.facing), 0, cos(fighter.facing))
