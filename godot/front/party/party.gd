class_name Party
extends RefCounted
## A party mix: five games in five places with the same animals, and stars that add up.
## First the crown, the bomb and the ball in any order, then everybody together against the boss,
## and last one standing to finish, where every star counts twice.

const LENGTH := 5
## Stars for first, second and third place when it is everybody for themselves.
const PRIZES: Array[int] = [3, 2, 1]
## Each, for the winning side of a team game or for beating the boss.
const SHARED := 2
## How long each game goes on: rounds to win, or goals.
const WINS := {&"stand": 2, &"crown": 1, &"tick": 2, &"ball": 2, &"boss": 1}

var people: Array[int] = []
var bots: Array[int] = []
## What the bots have on, the whole party long.
var bot_outfits: Array[Dictionary] = []
var level := 1
var toys := true
var same_team := false
## {mode, arena} of each game.
var games: Array[Dictionary] = []
## The game that is on, or comes next. LENGTH when it is all over.
var at := 0
var stars: Array[int] = []
## What the last game was worth, by seat.
var gains: Array[int] = []
## Who won each game so far: a seat, or -1 when it was a side or nobody.
var winners: Array[int] = []
## Seats from first to last in the last game. Settles ties.
var _latest: Array[int] = []


static func from_lineup(animals: Array[int]) -> Party:
	var party := Party.new()
	party.people = animals.duplicate()
	party.level = Settings.lineup.level
	party.toys = Settings.lineup.toys
	party.same_team = Settings.lineup.teams
	party.bots = MatchSetup.pick_bots(animals, clampi(Settings.lineup.bots, maxi(0, 2 - animals.size()), 8 - animals.size()))
	for bot in party.bots:
		party.bot_outfits.append(Closet.for_bot())
	party.deal()
	return party


## A new evening with the same animals.
func deal() -> void:
	at = 0
	stars.resize(people.size() + bots.size())
	stars.fill(0)
	gains = stars.duplicate()
	winners.clear()
	_latest.assign(range(stars.size()))
	games.clear()
	var there := Modes.ready_modes().map(func(entry: Dictionary) -> StringName: return entry.id)
	var middle: Array[StringName] = [&"crown", &"tick", &"ball"]
	middle.shuffle()
	for id: StringName in middle + ([&"boss", &"stand"] as Array[StringName]):
		if not there.has(id):
			id = &"stand"
		var own: Array = Modes.named(id).arenas
		games.append({mode = id, arena = 0 if own else MatchSetup.next_place()})


func over() -> bool:
	return at >= LENGTH


func is_finale() -> bool:
	return at == LENGTH - 1


## The game that comes next, as something a match understands.
func setup() -> MatchSetup:
	var out := MatchSetup.new()
	var next := games[at]
	out.people = people.duplicate()
	out.bot_outfits = bot_outfits.duplicate()
	out.mode = next.mode
	out.arena = next.arena
	out.level = level
	out.toys = toys
	out.wins = WINS[next.mode]
	var sides: String = Modes.named(next.mode).sides
	out.teams = sides == "teams" and same_team
	# The boss takes four friends at most. Seats stay the same, the others watch.
	var helpers := bots.duplicate()
	if sides == "together" and helpers.is_empty():
		helpers = MatchSetup.pick_bots(people, 1)
	out.bots.assign(helpers.slice(0, 4) if sides == "together" else helpers)
	return out


func place_of(game: int) -> Dictionary:
	var own: Array = Modes.named(games[game].mode).arenas
	return own[0] if own else MatchSetup.LEVELS[games[game].arena]


## Hands out the stars for a finished game and moves on to the next.
func score(game: Match) -> void:
	gains.fill(0)
	var twice := 2 if is_finale() else 1
	var order := game.standings().map(func(fighter: Fighter) -> int: return fighter.seat)
	var sides: String = Modes.named(game.setup.mode).sides
	var first := -1
	if sides == "together":
		if not game.lost:
			for seat: int in order:
				_give(seat, SHARED * twice)
	elif game.winner and game.winner.team >= 0:
		for fighter in game.fighters:
			if fighter.team == game.winner.team:
				_give(fighter.seat, SHARED * twice)
	else:
		first = order[0]
		for place in mini(PRIZES.size(), order.size()):
			_give(order[place], PRIZES[place] * twice)
	winners.append(first)
	# Whoever sat out keeps their place behind the ones who played.
	for seat in stars.size():
		if not order.has(seat):
			order.append(seat)
	_latest.assign(order)
	at += 1


func _give(seat: int, much: int) -> void:
	# A friend borrowed for the boss is not part of the party.
	if seat < stars.size():
		gains[seat] += much
		stars[seat] += much


## Seats from most stars to fewest. `before`: as it stood before the last game.
func standings(before := false) -> Array[int]:
	var order: Array[int] = []
	order.assign(range(stars.size()))
	order.sort_custom(func(a: int, b: int) -> bool:
		var one := stars[a] - (gains[a] if before else 0)
		var two := stars[b] - (gains[b] if before else 0)
		if one != two:
			return one > two
		return a < b if before else _latest.find(a) < _latest.find(b))
	return order


func animal(seat: int) -> int:
	return people[seat] if seat < people.size() else bots[seat - people.size()]


func outfit(seat: int) -> Dictionary:
	return Closet.outfit(seat) if seat < people.size() else bot_outfits[seat - people.size()]


func is_bot(seat: int) -> bool:
	return seat >= people.size()
