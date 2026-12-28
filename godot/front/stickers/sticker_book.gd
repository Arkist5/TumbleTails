class_name StickerBook
extends Node
## Stickers for daring things, earned by people (never bots) and kept between evenings.
## It only listens: to Bus, and to the match it is told to follow.

signal earned_one(id: StringName, seat: int)

## Twelve to a page, two pages at a time.
const ALL := [
	{id = &"top_dog", title = "Top Dog", how = "Win a match", hue = "ffcf36"},
	{id = &"delivery", title = "Special Delivery", how = "Carry somebody to the edge and throw them off", hue = "30dbd1"},
	{id = &"goodnight", title = "Good Night", how = "Knock somebody out with a haymaker", hue = "a966eb"},
	{id = &"flying_kick", title = "Flying Kick", how = "Send somebody over the edge with a drop kick", hue = "ff8b2f"},
	{id = &"no_thanks", title = "No, Thank You", how = "Make 3 perfect blocks in one match", hue = "2584ff"},
	{id = &"not_today", title = "Not Today", how = "Catch the ledge, climb back and win the round", hue = "5dc94f"},
	{id = &"two_for_one", title = "Two for One", how = "Get two rivals out within 4 seconds", hue = "ff4f70"},
	{id = &"clean_sweep", title = "Clean Sweep", how = "Get 4 rivals out in one round", hue = "30dbd1"},
	{id = &"not_a_scratch", title = "Not a Scratch", how = "Win a round against 3 or more without being hit once", hue = "ffcf36"},
	{id = &"never_give_up", title = "Never Give Up", how = "Be two rounds behind and still win the match", hue = "2584ff"},
	{id = &"too_rowdy", title = "Too Rowdy", how = "Win a match against 4 or more Rowdy bots", hue = "fb4560"},
	{id = &"world_tour", title = "World Tour", how = "Win a match on the grand tour", hue = "5dc94f"},
	{id = &"at_ruins", title = "Bell of the Ball", how = "Win a match in Mossbell Ruins", hue = "e8a65a"},
	{id = &"at_earth", title = "Rock Star", how = "Win a match on Rumblestone Rise", hue = "8fbf5a"},
	{id = &"at_wind", title = "Second Wind", how = "Win a match on Galesail Peaks", hue = "8fd8f0"},
	{id = &"at_fire", title = "Hot Paws", how = "Win a match in Emberforge", hue = "f26b3a"},
	{id = &"at_water", title = "Big Splash", how = "Win a match in Tidewhirl Temple", hue = "3f9fe0"},
	{id = &"at_gravity", title = "Star Player", how = "Win a match in Starfall Observatory", hue = "9a7be8"},
	{id = &"crowned", title = "Crowned", how = "Win a match of Crown Rush", hue = "ffcf36"},
	{id = &"crown_thief", title = "Crown Thief", how = "Knock the crown off with 5 seconds or less to go", hue = "fb4560"},
	{id = &"tick_tock", title = "Steady Nerves", how = "Win a match of Tick-Tock Tail", hue = "ff8b2f"},
	{id = &"last_second", title = "Last Second", how = "Pass the bomb on in its last second and a half", hue = "a966eb"},
	{id = &"paw_ball", title = "Paw of the Match", how = "Win a match of Paw Ball", hue = "5dc94f"},
	{id = &"boss_down", title = "Toy Breaker", how = "Beat Grumblegear in Boss Bash", hue = "a966eb"},
	{id = &"pancake", title = "Pancake", how = "Flatten somebody with the squeaky mallet", hue = "ffcf36"},
	{id = &"long_reach", title = "Long Reach", how = "Get somebody out with the spring glove", hue = "fb4560"},
	{id = &"bubble_wrap", title = "Bubble Wrap", how = "Catch somebody in a bubble", hue = "8fd8f0"},
	{id = &"rainy_day", title = "Rainy Day", how = "Get somebody out with the umbrella", hue = "30dbd1"},
	{id = &"fowl_play", title = "Fowl Play", how = "Land all five slaps with the rubber chicken", hue = "ff8b2f"},
	{id = &"pie_face", title = "Pie Face", how = "Hit somebody with a cream pie", hue = "ff8fb8"},
	{id = &"excuse_me", title = "Excuse Me!", how = "Step on a whoopee cushion", hue = "a966eb"},
	{id = &"toy_box", title = "Toy Tester", how = "Try seven different toys", hue = "5dc94f"},
	{id = &"party_win", title = "Life of the Party", how = "Win a party mix", hue = "ffcf36"},
	{id = &"party_five", title = "Runaway Winner", how = "Win a party mix by 5 stars or more", hue = "2584ff"},
	{id = &"dream_team", title = "Dream Team", how = "Win a match together, two people on one team", hue = "ff4f70"},
	{id = &"hat_trick", title = "Hat Trick", how = "Score 3 goals in one game of Paw Ball", hue = "5dc94f"},
	{id = &"big_heart", title = "Big Heart", how = "Beat Grumblegear with 4 hearts or more left", hue = "ff4f70"},
	{id = &"grumble_more", title = "Grumble No More", how = "Beat Grumblegear when he is Rowdy", hue = "a966eb"},
	{id = &"long_reign", title = "Long May You Reign", how = "Keep the crown for 10 seconds without losing it", hue = "ffcf36"},
	{id = &"photo_finish", title = "Photo Finish", how = "Win a round in sudden death", hue = "ff8b2f"},
	{id = &"ding_dong", title = "Ding Dong", how = "Swing the big bell into somebody", hue = "e8a65a"},
	{id = &"bullseye", title = "Bullseye", how = "Hit somebody with something you threw", hue = "fb4560"},
	{id = &"sandman", title = "Sandman", how = "Knock out 5 rivals in one match", hue = "9a7be8"},
	{id = &"flawless", title = "Flawless", how = "Win a match of 2 rounds or more and lose none, against 3 or more", hue = "30dbd1"},
	{id = &"full_house", title = "Full House", how = "Win a match against 6 rivals or more", hue = "8fbf5a"},
	{id = &"regular", title = "Regular", how = "Win 10 matches", hue = "3f9fe0"},
	{id = &"legend", title = "Living Legend", how = "Win 50 matches", hue = "f26b3a"},
	{id = &"menagerie", title = "Menagerie", how = "Win a match with every one of the 12 animals", hue = "5dc94f"},
	{id = &"castle_win", title = "King of the Castle", how = "Win a match of Royal Rumpus", hue = "ffcf36"},
	{id = &"castle_deliver", title = "Royal Delivery", how = "Bring their king to your cushion", hue = "3f9fe0"},
	{id = &"castle_three", title = "Three Kings", how = "Bring in 3 kings in one match", hue = "a966eb"},
	{id = &"castle_heavy", title = "Heavy Lifting", how = "Bring in a king with 3 cakes or more in his belly", hue = "ff8b2f"},
	{id = &"castle_air", title = "Air Mail", how = "Take off from a catapult with their king in your arms", hue = "8fd8f0"},
	{id = &"castle_shot", title = "Furry Cannonball", how = "Fly out of a catapult", hue = "fb4560"},
	{id = &"castle_cake", title = "Let Him Eat Cake", how = "Feed your king until he is completely full", hue = "ff8fb8"},
	{id = &"castle_bomb", title = "Pumpkin Pie", how = "Hit a rival with a pumpkin from the catapult", hue = "5dc94f"},
	{id = &"castle_jelly", title = "Wobble Wobble", how = "Bounce over their castle wall on the jelly", hue = "30dbd1"},
	{id = &"castle_choc", title = "Chocolate Coated", how = "Fall into the chocolate river", hue = "e8a65a"},
	{id = &"castle_guard", title = "Royal Guard", how = "Carry your own king back to his throne", hue = "2584ff"},
	{id = &"castle_heave", title = "Heave Ho", how = "Carry a king together with a teammate", hue = "ff4f70"},
	{id = &"sky_duck", title = "Duck Bouncer", how = "Bounce on the giant duck 3 times in a row", hue = "3f9fe0"},
	{id = &"sky_bowl", title = "Rubber Ducky Derby", how = "Shove the giant duck into a rival", hue = "ff8b2f"},
	{id = &"sky_pinata", title = "Party Popper", how = "Land the blow that bursts the piñata", hue = "ff4f70"},
	{id = &"sky_bat", title = "Catch of the Day", how = "Hit a falling fish back into the fight", hue = "5dc94f"},
	{id = &"snow_rolled", title = "Snowman", how = "Get rolled up in a big snowball in The Big Shake", hue = "8fd8f0"},
	{id = &"snow_return", title = "Return to Sender", how = "Block one of Flurry's snowballs just as it lands", hue = "fb4560"},
	{id = &"snow_mail", title = "Snow Express", how = "Hit Flurry with a snowball that has a friend inside", hue = "ffcf36"},
	{id = &"snow_boop", title = "Boop!", how = "Win The Big Shake with a punch on Flurry's nose", hue = "a966eb"},
	{id = &"at_claw", title = "Top Shelf", how = "Win a match in the Claw Machine", hue = "ff5fa8"},
	{id = &"claw_loose", title = "Slippery Customer", how = "Wriggle out of the claw", hue = "30dbd1"},
	{id = &"claw_friend", title = "Not for Sale", how = "Pull a teammate out of the claw", hue = "5dc94f"},
	{id = &"claw_winner", title = "Grand Prize", how = "Steer the claw and drop a rival down a hole", hue = "ffcf36"},
]
const PERFECTS := 3
const SWEEP := 4
const TOGETHER := 4.0
const GOALS := 3
const REIGN := 10.0
const NAPS := 5
const TOYS := 7
const RUNAWAY := 5

var earned: Dictionary[StringName, bool] = {}
## Earned since somebody last opened the book.
var fresh: Array[StringName] = []
var game: Match
## Things that add up over many evenings.
var wins := 0
var won_with: Array[int] = []
var toys_tried: Array[String] = []

## Kept, so that nothing has to be loaded in the middle of a fight.
static var _pictures: Dictionary[StringName, Texture2D] = {}

var _clock := 0.0
## By seat, for this match.
var _perfects: Dictionary[int, int] = {}
## By seat, for this round: when they got each rival out, and whether they were hit or saved themselves.
var _outs: Dictionary[int, Array] = {}
var _touched: Dictionary[int, bool] = {}
var _saved: Dictionary[int, bool] = {}
## The last blow each animal took and the last throw: [by, move, when].
var _blows: Dictionary[Fighter, Array] = {}
var _throws: Dictionary[Fighter, Array] = {}
## Knock-outs by seat, for this match.
var _naps: Dictionary[int, int] = {}
var _king: Fighter
var _reign := 0.0


static func named(id: StringName) -> Dictionary:
	for entry: Dictionary in ALL:
		if entry.id == id:
			return entry
	return {}


static func picture(id: StringName) -> Texture2D:
	if not _pictures.has(id):
		_pictures[id] = load("res://front/stickers/art/%s.png" % id)
	return _pictures[id]


## Stickers for modes that are not in this build stay out of the book.
static func in_book() -> Array[Dictionary]:
	var modes := {&"crowned": &"crown", &"crown_thief": &"crown", &"tick_tock": &"tick", &"last_second": &"tick", &"paw_ball": &"ball", &"boss_down": &"boss", &"hat_trick": &"ball", &"big_heart": &"boss", &"grumble_more": &"boss", &"long_reign": &"crown"}
	var ready := Modes.ready_modes().map(func(entry: Dictionary) -> StringName: return entry.id)
	var out: Array[Dictionary] = []
	for entry: Dictionary in ALL:
		var mode: StringName = &"castle" if String(entry.id).begins_with("castle_") else modes.get(entry.id, &"")
		if mode == &"" or ready.has(mode):
			out.append(entry)
	return out


func _ready() -> void:
	_read()
	for entry: Dictionary in ALL:
		picture(entry.id)
	Bus.hit.connect(_on_hit)
	Bus.blocked.connect(_on_blocked)
	Bus.knocked_out.connect(_on_knocked_out)
	Bus.thrown.connect(func(fighter: Fighter, target: Node3D, _power: float) -> void:
		if target is Fighter:
			_throws[target as Fighter] = [fighter, &"throw", _clock])
	Bus.grabbed.connect(_on_grabbed)
	Bus.ledge_caught.connect(func(fighter: Fighter) -> void: _saved[fighter.seat] = true)
	Bus.fell_out.connect(_on_fell_out)
	Bus.round_started.connect(func(_number: int) -> void: _new_round())
	Bus.round_ended.connect(_on_round_ended)
	Bus.dared.connect(func(fighter: Fighter, sticker: StringName) -> void:
		if _person(fighter):
			give(sticker, fighter.seat))
	Bus.match_ended.connect(_on_match_ended)


func follow(new_game: Match) -> void:
	game = new_game
	_perfects.clear()
	_naps.clear()
	_new_round()


## For stickers that take a while: [how far, how much], or nothing.
func progress(id: StringName) -> Array:
	match id:
		&"regular":
			return [wins, 10]
		&"legend":
			return [wins, 50]
		&"menagerie":
			return [won_with.size(), Roster.ANIMALS.size()]
		&"toy_box":
			return [toys_tried.size(), TOYS]
	return []


func count() -> int:
	return in_book().filter(func(entry: Dictionary) -> bool: return earned.has(entry.id)).size()


func seen() -> void:
	if fresh:
		fresh.clear()
		_write()


func give(id: StringName, seat := 0) -> void:
	# A speed check plays by itself and earns nothing.
	if earned.has(id) or named(id).is_empty() or Bench.wanted():
		return
	earned[id] = true
	fresh.append(id)
	_write()
	earned_one.emit(id, seat)


func _physics_process(delta: float) -> void:
	_clock += delta
	# Crown Rush: how long the same person has had it on.
	if game == null or not is_instance_valid(game) or game.setup == null or game.setup.mode != &"crown" or game.phase != Match.Phase.FIGHT:
		_king = null
		return
	var king: Fighter = (game.mode as CrownMode).crown.wearer
	_reign = _reign + delta if king != null and king == _king else 0.0
	_king = king
	if _reign >= REIGN and _person(king):
		give(&"long_reign", king.seat)


func _new_round() -> void:
	_outs.clear()
	_touched.clear()
	_saved.clear()
	_blows.clear()
	_throws.clear()
	if game and game.round_number <= 1:
		_perfects.clear()
		_naps.clear()


func _person(fighter: Fighter) -> bool:
	return game != null and is_instance_valid(fighter) and game.fighters.has(fighter) and not game.bot_drives(fighter)


func _rivals(a: Fighter, b: Fighter) -> bool:
	return a != b and not game.allies(a, b)


func _on_hit(target: Fighter, by: Fighter, move: StringName, power: float, _point: Vector3, _direction: Vector3) -> void:
	_blows[target] = [by, move, _clock]
	_touched[target.seat] = true
	if move == &"toy_cushion" and _person(target):
		give(&"excuse_me", target.seat)
	if by == null or not _person(by) or not game.fighters.has(target) or not _rivals(by, target):
		return
	match move:
		&"toy_mallet":
			give(&"pancake", by.seat)
		&"toy_bubble":
			give(&"bubble_wrap", by.seat)
		&"toy_pie":
			give(&"pie_face", by.seat)
		&"bell":
			give(&"ding_dong", by.seat)
		&"prop":
			give(&"bullseye", by.seat)
		&"toy_chicken":
			if power >= ToyTuning.CHICKEN.powers[-1] * 0.9:
				give(&"fowl_play", by.seat)


func _on_grabbed(fighter: Fighter, what: Node3D) -> void:
	if not _person(fighter) or not what is Toy:
		return
	var kind := String((what as Toy).kind)
	if not toys_tried.has(kind):
		toys_tried.append(kind)
		_write()
		if toys_tried.size() >= TOYS:
			give(&"toy_box", fighter.seat)


func _on_blocked(target: Fighter, _by: Fighter, _power: float, _point: Vector3, perfect: bool) -> void:
	if perfect and _person(target):
		_perfects[target.seat] = _perfects.get(target.seat, 0) + 1
		if _perfects[target.seat] >= PERFECTS:
			give(&"no_thanks", target.seat)


func _on_knocked_out(target: Fighter, by: Fighter, _seconds: float) -> void:
	if not _person(by) or not _rivals(by, target):
		return
	_naps[by.seat] = _naps.get(by.seat, 0) + 1
	if _naps[by.seat] >= NAPS:
		give(&"sandman", by.seat)
	# The blow is announced in the same tick, before or after this.
	(func() -> void:
		var blow: Array = _blows.get(target, [])
		if blow and blow[0] == by and blow[1] == &"haymaker" and _clock - blow[2] < 0.2:
			give(&"goodnight", by.seat)).call_deferred()


func _on_fell_out(fighter: Fighter, by: Fighter) -> void:
	if game == null or not game.fighters.has(fighter) or game.phase != Match.Phase.FIGHT and game.phase != Match.Phase.ROUND_OVER:
		return
	if not _person(by) or not _rivals(by, fighter):
		return
	var thrown: Array = _throws.get(fighter, [])
	if thrown and thrown[0] == by and _clock - thrown[2] < 4.0:
		give(&"delivery", by.seat)
	var blow: Array = _blows.get(fighter, [])
	var by_blow := {&"dropkick": &"flying_kick", &"toy_glove": &"long_reach", &"toy_umbrella": &"rainy_day"}
	if blow and blow[0] == by and by_blow.has(blow[1]) and _clock - blow[2] < 4.0:
		give(by_blow[blow[1]], by.seat)
	var outs: Array = _outs.get_or_add(by.seat, [])
	outs.append(_clock)
	if outs.size() >= 2 and _clock - outs[-2] <= TOGETHER:
		give(&"two_for_one", by.seat)
	if outs.size() >= SWEEP:
		give(&"clean_sweep", by.seat)


func _on_round_ended(winner: Fighter) -> void:
	if game == null or winner == null:
		return
	for fighter in game.fighters:
		if not _person(fighter) or fighter != winner and not game.allies(fighter, winner) or game.fallen.has(fighter):
			continue
		if game.sudden and not game.mode.returns:
			give(&"photo_finish", fighter.seat)
		if _saved.has(fighter.seat):
			give(&"not_today", fighter.seat)
		var rivals := game.fighters.filter(func(other: Fighter) -> bool: return _rivals(fighter, other)).size()
		if rivals >= 3 and not _touched.has(fighter.seat) and not game.mode.returns:
			give(&"not_a_scratch", fighter.seat)


func _on_match_ended(winner: Fighter) -> void:
	if game == null or winner == null:
		return
	if game.setup.mode == &"ball":
		for fighter in game.fighters:
			if _person(fighter) and (game.mode as BallMode).goals_made.filter(func(goal: Dictionary) -> bool: return goal.by == fighter and not goal.own).size() >= GOALS:
				give(&"hat_trick", fighter.seat)
	var champions := game.fighters.filter(func(fighter: Fighter) -> bool: return _person(fighter) and (fighter == winner or game.allies(fighter, winner)))
	if champions.is_empty():
		return
	wins += 1
	for fighter: Fighter in champions:
		if not won_with.has(fighter.animal):
			won_with.append(fighter.animal)
	_write()
	if champions.size() > 1 and game.setup.mode != &"boss":
		give(&"dream_team", champions[0].seat)
	if wins >= 10:
		give(&"regular", champions[0].seat)
	if wins >= 50:
		give(&"legend", champions[0].seat)
	if won_with.size() >= Roster.ANIMALS.size():
		give(&"menagerie", champions[0].seat)
	if game.setup.mode == &"boss":
		if (game.mode as BossMode).hearts >= 4:
			give(&"big_heart", champions[0].seat)
		if game.setup.level >= 2:
			give(&"grumble_more", champions[0].seat)
	for fighter: Fighter in champions:
		var seat := fighter.seat
		var rivals := game.fighters.filter(func(other: Fighter) -> bool: return _rivals(fighter, other))
		if rivals.size() >= 6:
			give(&"full_house", seat)
		if rivals.size() >= 3 and game.setup.wins >= 2 and not game.mode.returns and game.setup.mode != &"boss" and rivals.all(func(other: Fighter) -> bool: return game.wins[other.seat] == 0):
			give(&"flawless", seat)
		give(&"top_dog", seat)
		var modes := {&"crown": &"crowned", &"tick": &"tick_tock", &"ball": &"paw_ball", &"boss": &"boss_down", &"castle": &"castle_win"}
		if modes.has(game.setup.mode):
			give(modes[game.setup.mode], seat)
		if game.setup.tour:
			give(&"world_tour", seat)
		elif not Modes.named(game.setup.mode).arenas:
			give(StringName("at_%s" % game.setup.place().id), seat)
		if game.worst_gap[seat] >= 2:
			give(&"never_give_up", seat)
		if game.setup.level >= 2 and game.fighters.filter(func(other: Fighter) -> bool: return other.is_bot and _rivals(fighter, other)).size() >= 4:
			give(&"too_rowdy", seat)


## The last board of a party mix is up.
func party_over(party: Party) -> void:
	var order := party.standings()
	if party.is_bot(order[0]):
		return
	give(&"party_win", order[0])
	if order.size() > 1 and party.stars[order[0]] - party.stars[order[1]] >= RUNAWAY:
		give(&"party_five", order[0])


# ---- Kept between evenings ---------------------------------------------------------------

## Beside the settings, so tests that move those away never touch the real book.
static func _file() -> String:
	return Settings.file.get_basename() + "_stickers.cfg"


func _read() -> void:
	earned.clear()
	fresh.clear()
	var config := ConfigFile.new()
	if not Settings.fetch(config, _file()):
		return
	# Whatever is in the file, only what makes sense.
	var so_far: Variant = config.get_value("so_far", "wins", 0)
	wins = maxi(0, so_far) if so_far is int else 0
	won_with.clear()
	var animals: Variant = config.get_value("so_far", "won_with", [])
	for animal: Variant in animals if animals is Array else []:
		if animal is int and animal >= 0 and animal < Roster.ANIMALS.size() and not won_with.has(animal):
			won_with.append(animal)
	toys_tried.clear()
	var toys: Variant = config.get_value("so_far", "toys", [])
	for kind: Variant in toys if toys is Array else []:
		if kind is String and Toy.KINDS.has(StringName(kind)) and not toys_tried.has(kind):
			toys_tried.append(kind)
	for entry: Dictionary in ALL:
		if is_same(config.get_value("earned", entry.id, false), true):
			earned[entry.id] = true
			if is_same(config.get_value("fresh", entry.id, false), true):
				fresh.append(entry.id)


func _write() -> void:
	if Bench.wanted():
		return
	var config := ConfigFile.new()
	for id: StringName in earned:
		config.set_value("earned", id, true)
	for id in fresh:
		config.set_value("fresh", id, true)
	config.set_value("so_far", "wins", wins)
	config.set_value("so_far", "won_with", Array(won_with))
	config.set_value("so_far", "toys", Array(toys_tried))
	Settings.keep(config, _file())
