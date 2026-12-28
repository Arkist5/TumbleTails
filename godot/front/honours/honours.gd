class_name Honours
extends RefCounted
## Local seats, never device IDs. Keep the whole score and a short scorecard.
## A team result belongs in a different column from a head-to-head win.

const PRIZES := [
	{id = "first", title = "First taste", how = "Win your first match.", goal = 1, hue = "ffb928", icon = "star"},
	{id = "double", title = "Partners in crime", how = "Win together as P1 and P2.", goal = 1, hue = "ff7296", icon = "hug"},
	{id = "rivalry", title = "Best of frenemies", how = "Finish 3 matches on opposite sides.", goal = 3, hue = "518bfa", icon = "bonk"},
	{id = "flight", title = "Please land soon", how = "Stay airborne for 2 seconds in one flight.", goal = 2000, hue = "35c3e8", icon = "fly"},
	{id = "menace", title = "Wake-up call", how = "Knock out 3 different rivals in one match.", goal = 3, hue = "f86554", icon = "bell"},
	{id = "crown", title = "Royal assent", how = "Win a match of Crown Rush.", goal = 1, hue = "b382f1", icon = "crown"},
	{id = "ball", title = "Net result", how = "Score 3 goals yourself in one Paw Ball match.", goal = 3, hue = "55ca95", icon = "ball"},
	{id = "king", title = "Cake smuggler", how = "Deliver a king in Royal Rumpus.", goal = 1, hue = "f5944d", icon = "crown"},
	{id = "boss", title = "Out of order", how = "Beat Grumblegear on Rowdy.", goal = 1, hue = "e66db4", icon = "boss"},
	{id = "stickers", title = "Cover to cover", how = "Collect 64 stickers.", goal = 64, hue = "30c8c0", icon = "book"},
	{id = "adventure", title = "There and back", how = "Clear 5 adventures.", goal = 5, hue = "49b2f2", icon = "paw"},
	{id = "summit", title = "Top of the world", how = "Earn 15 stars and 5 Hard clears.", goal = 20, hue = "ffa33e", icon = "star"},
]
const KEEP := 24
const TOTALS := ["p1", "p2", "other", "joint", "together", "run", "leader"]

var file: KeepsakeFile
var p1 := 0
var p2 := 0
var other := 0
var joint := 0
var together := 0
var leader := 0
var run := 0
var recent: Array[Dictionary] = []
var best := {}
var fresh: Array[String] = []
## Awarded on this visit to the podium. Going back from a replay must
## neither save the result again nor re-open the gift.
var just_won: Array[String] = []
var _book: StickerBook


func read(book: StickerBook) -> void:
	_book = book
	file = KeepsakeFile.new("honours", _valid)
	var kept := file.load_data()
	for key: String in TOTALS:
		set(key, int(kept.get(key, 0)))
	recent.clear()
	best.clear()
	fresh.clear()
	if kept:
		for item: Dictionary in kept.recent:
			recent.append(_line(item.mode, item.a, item.b, item.left, item.right, item.win, item.date))
		for id: String in kept.best:
			best[id] = int(kept.best[id])
		fresh.assign(kept.fresh)
	_from_book()
	just_won.clear()


func _from_book() -> void:
	if not _book:
		return
	if _book.wins > 0:
		_offer("first", 1)
	for entry: Dictionary in [
		{badge = &"dream_team", prize = "double"}, {badge = &"grumble_more", prize = "boss"},
		{badge = &"crowned", prize = "crown"}, {badge = &"hat_trick", prize = "ball"},
		{badge = &"castle_deliver", prize = "king"},
	]:
		if _book.earned.has(entry.badge):
			_offer(entry.prize, goal(entry.prize))
	_offer("stickers", _book.count())


static func index_of(id: String) -> int:
	for index in PRIZES.size():
		if PRIZES[index].id == id:
			return index
	return -1


static func goal(id: String) -> int:
	var index := index_of(id)
	return PRIZES[index].goal if index >= 0 else 0


func earned(id: String) -> bool:
	return best.has(id) and best[id] >= goal(id)


func count() -> int:
	var total := 0
	for prize: Dictionary in PRIZES:
		if earned(prize.id):
			total += 1
	return total


func progress(id: String) -> String:
	var number: int = best.get(id, 0)
	if id == "flight":
		return "%.2f s  /  2 s" % (float(number) / 1000.0)
	if goal(id) == 1:
		return "Earned" if number else "Still to win"
	return "%d  /  %d" % [number, goal(id)]


func played() -> int:
	return p1 + p2 + other


func _offer(id: String, number: int) -> void:
	if number <= best.get(id, 0):
		return
	var owned := earned(id)
	best[id] = number
	if not owned and earned(id):
		fresh.append(id)
		just_won.append(id)


func _won(game: Match, fighter: Fighter) -> bool:
	return not game.lost and (game.winner == fighter or game.allies(fighter, game.winner))


## Only at an actual finish, after mode scores and the sticker book have
## settled. A person can still earn their own feats when a pad drops out.
func record(game: Match, passport: Passport = null) -> void:
	if not game or not game.winner or game.tally.awarded or Bench.wanted():
		return
	game.tally.awarded = true
	just_won.clear()
	var people: Array[Fighter] = []
	for seat in game.setup.people.size():
		var fighter := game.fighters[seat]
		if game.bot_drives(fighter):
			continue
		people.append(fighter)
		if _won(game, fighter):
			_offer("first", 1)
			if game.setup.mode == &"crown":
				_offer("crown", 1)
			if game.setup.mode == &"boss" and game.setup.level >= 2:
				_offer("boss", 1)
		var tally := game.tally.counts[seat]
		_offer("flight", floori(float(tally.get("flight", 0.0)) * 1000.0 + 0.0001))
		_offer("menace", mini(3, int(tally.get("victims", 0))))
		_offer("ball", mini(3, int(tally.get("goals", 0))))
		_offer("king", mini(1, int(tally.get("kings", 0))))
	if not people:
		return
	if people.size() == 2:
		if game.allies(people[0], people[1]):
			together += 1
			if _won(game, people[0]):
				joint += 1
				_offer("double", 1)
		else:
			_face_off(game, people)
	_from_book()
	if passport:
		travelled(passport)
	_save()


func travelled(passport: Passport) -> void:
	_offer("adventure", mini(5, passport.clears()))
	_offer("summit", mini(15, passport.stars()) + mini(5, passport.clears(true)))


func _face_off(game: Match, people: Array[Fighter]) -> void:
	var win := 1 if _won(game, people[0]) else (2 if _won(game, people[1]) else 0)
	match win:
		1: p1 += 1
		2: p2 += 1
		_: other += 1
	run = (run + 1 if leader == win else 1) if win else 0
	leader = win
	var date := Time.get_date_dict_from_system()
	var day := int(date.year) * 10000 + int(date.month) * 100 + int(date.day)
	recent.push_front(_line(game.setup.mode, people[0].animal, people[1].animal, game.wins[0], game.wins[1], win, day))
	if recent.size() > KEEP:
		recent.pop_back()
	_offer("rivalry", mini(played(), 3))


static func _line(mode: String, a: int, b: int, left: int, right: int, win: int, date: int) -> Dictionary:
	return {mode = mode, a = a, b = b, left = left, right = right, win = win, date = date}


func seen() -> void:
	if fresh:
		fresh.clear()
		_save()


func _save() -> void:
	var data := {best = best, recent = recent, fresh = fresh}
	for key: String in TOTALS:
		data[key] = get(key)
	file.save(data)


# Accept only known fields, bounds and internally consistent results.
static func _valid(data: Dictionary) -> bool:
	for key: String in TOTALS:
		if not KeepsakeFile.whole(data.get(key)):
			return false
	if data.joint > data.together or data.leader > 2 or (data.run == 0) != (data.leader == 0):
		return false
	if data.run > (data.p1 if data.leader == 1 else data.p2):
		return false
	if not data.get("best") is Dictionary or not data.get("recent") is Array or not data.get("fresh") is Array:
		return false
	var seen_ids := {}
	for key: Variant in data.best:
		if not key is String or index_of(key) < 0 or not KeepsakeFile.whole(data.best[key]):
			return false
	for id: Variant in data.fresh:
		if not id is String or not data.best.has(id) or seen_ids.has(id) or data.best[id] < goal(id):
			return false
		seen_ids[id] = true
	var total := int(data.p1 + data.p2 + data.other)
	if data.recent.size() != mini(total, KEEP):
		return false
	var victories := [0, 0, 0]
	for index in data.recent.size():
		var item: Variant = data.recent[index]
		if not item is Dictionary or not _valid_line(item):
			return false
		var win := int(item.win)
		victories[win] += 1
		if index == 0 and win != data.leader:
			return false
		if index < data.run and win != data.leader:
			return false
		if index == data.run and win == data.leader and win != 0:
			return false
	return victories[0] <= data.other and victories[1] <= data.p1 and victories[2] <= data.p2


static func _valid_line(item: Dictionary) -> bool:
	if not item.get("mode") is String or not item.mode in ["stand", "tick", "crown", "ball", "castle"]:
		return false
	for who: String in ["a", "b"]:
		if not KeepsakeFile.whole(item.get(who), Roster.ANIMALS.size() - 1):
			return false
	for key: String in ["left", "right"]:
		if not KeepsakeFile.whole(item.get(key), 999):
			return false
	if not KeepsakeFile.whole(item.get("date"), 99991231) or item.date < 10000101:
		return false
	var day := int(item.date) % 100
	var month := int(item.date) / 100 % 100
	return month > 0 and month <= 12 and day > 0 and day <= 31 and KeepsakeFile.whole(item.get("win"), 2)
