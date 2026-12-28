class_name MatchSetup
extends RefCounted
## Everything chosen before a match starts.

## `tip` is shown while the first round counts down, so nobody has to guess what the place does.
const LEVELS := [
	{id = &"ruins", title = "Mossbell Ruins", scene = "res://arena/ruins.tscn", hue = "e8a65a", tip = "Hit the bell and it swings at somebody else"},
	{id = &"earth", title = "Rumblestone Rise", scene = "res://levels/earth/earth.tscn", hue = "8fbf5a", tip = "Land hard on a glowing paw to shake the ground"},
	{id = &"wind", title = "Galesail Peaks", scene = "res://levels/wind/wind.tscn", hue = "8fd8f0", tip = "When the wind comes, run with it or hide from it"},
	{id = &"fire", title = "Emberforge", scene = "res://levels/fire/fire.tscn", hue = "f26b3a", tip = "Grates that glow are about to roar"},
	{id = &"water", title = "Tidewhirl Temple", scene = "res://levels/water/water.tscn", hue = "3f9fe0", tip = "High tide pulls you to the waterfall. Get up high"},
	{id = &"gravity", title = "Starfall Observatory", scene = "res://levels/gravity/gravity.tscn", hue = "9a7be8", tip = "Hit the star dial to change gravity"},
	{id = &"claw", title = "Claw Machine", scene = "res://levels/claw/claw.tscn", hue = "ff5fa8", tip = "Get out of the light before the claw drops"},
]

## Animal of each person, in seat order.
var people: Array[int] = [0]
## Animal of each bot.
var bots: Array[int] = []
var level := 1
var teams := false
var wins := 3
## Place in the arenas of the mode: LEVELS, unless the mode has its own.
var arena := 0
## Which rules, an id in Modes.ALL.
var mode := &"stand"
## Do toys float down now and then?
var toys := true
## Somewhere new for every match, or for every round.
var surprise := false
var tour := false

## What each bot has on, by its place in `bots`. Kept for as long as the same bots play.
var bot_outfits: Array[Dictionary] = []

## Places still to visit before any comes round again.
static var _bag: Array[int] = []


## Levels whose scene is really there, as places in LEVELS.
static func ready_levels() -> Array[int]:
	var out: Array[int] = []
	for index in LEVELS.size():
		if ResourceLoader.exists(LEVELS[index].scene):
			out.append(index)
	return out


## The arenas this match can go to, in the shape of LEVELS.
func places() -> Array:
	var own: Array = Modes.named(mode).arenas
	return own if own else LEVELS


func place() -> Dictionary:
	var list := places()
	return list[arena % list.size()]


static func level_named(id: StringName) -> int:
	for index in LEVELS.size():
		if LEVELS[index].id == id:
			return index
	return 0


## One roster rule for the option arrows, the preview and the real game.
static func bot_limits(id: StringName, humans: int, same_side: bool) -> Vector2i:
	var rules := Modes.named(id)
	if rules.sides == "together":
		return Vector2i(1, 4)
	var least := maxi(0, int(rules.get("least", 2)) - humans)
	if same_side and rules.sides in ["teams", "any"]:
		least = maxi(1, least)
	return Vector2i(least, 8 - humans)


static func from_lineup(animals: Array[int]) -> MatchSetup:
	var setup := MatchSetup.new()
	setup.people = animals.duplicate()
	setup.level = Settings.lineup.level
	setup.mode = Modes.named(StringName(Settings.lineup.mode)).id
	if not Modes.ready_modes().any(func(entry: Dictionary) -> bool: return entry.id == setup.mode):
		setup.mode = &"stand"
	setup.teams = Settings.lineup.teams
	setup.toys = Settings.lineup.toys
	setup.wins = Settings.lineup.wins
	var own: Array = Modes.named(setup.mode).arenas
	setup.surprise = Settings.lineup.arena == "surprise" and own.is_empty()
	setup.tour = Settings.lineup.arena == "tour" and ready_levels().size() > 1 and own.is_empty()
	setup.arena = 0 if own else next_place() if setup.surprise or setup.tour else level_named(Settings.lineup.arena)
	if Modes.named(setup.mode).sides == "together":
		setup.wins = 1
		setup.teams = false
	var limits := bot_limits(setup.mode, animals.size(), setup.teams)
	setup.bots = pick_bots(animals, clampi(Settings.lineup.bots, limits.x, limits.y))
	return setup


## Every place gets its turn before one repeats.
static func next_place() -> int:
	if _bag.is_empty():
		_bag = ready_levels()
		_bag.shuffle()
	return _bag.pop_back()


static func pick_bots(taken: Array[int], count: int) -> Array[int]:
	var free: Array[int] = []
	for animal in Roster.ANIMALS.size():
		if not taken.has(animal):
			free.append(animal)
	free.shuffle()
	return free.slice(0, count)


func size() -> int:
	return people.size() + bots.size()


func animal(seat: int) -> int:
	return people[seat] if seat < people.size() else bots[seat - people.size()]


func outfit(seat: int) -> Dictionary:
	if seat < people.size():
		return Closet.outfit(seat)
	while bot_outfits.size() < bots.size():
		bot_outfits.append(Closet.for_bot())
	return bot_outfits[seat - people.size()]
