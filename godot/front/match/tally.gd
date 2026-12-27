class_name Tally
extends Node
## Keeps the match's numbers, from the action signals and a short flight
## sample. Only events in this match can earn an award.

const AWARDS := [
	# A very specific achievement should beat a more ordinary one.
	{key = "goals", title = "Golden Boots", icon = "ball", least = 1.0, text = "%d goals", one = "1 goal"},
	{key = "own_goals", title = "Worst Teammate", icon = "ring", least = 1.0, text = "%d own goals", one = "1 own goal", leader = true},
	{key = "giveaways", title = "Worst Teammate", icon = "hug", least = 1.0, text = "%d passes picked off", one = "passed to a rival", leader = true},
	{key = "robbed", title = "Absolutely Robbed", icon = "crown", least = 1.0, text = "lost the crown within 2 s of victory"},
	{key = "saved_against", title = "Absolutely Robbed", icon = "ball", least = 1.0, text = "%d shots saved at the line", one = "denied on the goal line"},
	{key = "picks", title = "Royal Thief", icon = "crown", least = 1.0, text = "%d passes intercepted", one = "intercepted the king"},
	{key = "kings", title = "Crown Courier", icon = "crown", least = 1.0, text = "%d kings captured", one = "1 king captured"},
	{key = "denied", title = "Absolutely Robbed", icon = "shield", least = 3.0, text = "had %d attacks parried"},
	{key = "victims", title = "Professional Menace", icon = "bonk", least = 3.0, text = "KO'd %d different rivals"},
	{key = "saves", title = "Safe Paws", icon = "shield", least = 2.0, text = "%d saves"},
	{key = "assists", title = "Special Delivery", icon = "hug", least = 2.0, text = "%d passes caught"},
	{key = "flight", title = "Most Airborne", icon = "fly", least = 1.15, text = "%.1f s in one flight", leader = true},
	{key = "shots", title = "Ball Hog", icon = "paw", least = 6.0, text = "%d shots"},
	{key = "ringouts", title = "Ring Master", icon = "ring", least = 1.0, text = "%d ring-outs", one = "1 ring-out"},
	{key = "bonk", title = "Big Bonk", icon = "bonk", least = 9.0, text = "hardest hit"},
	{key = "bells", title = "Bell Ringer", icon = "bell", least = 1.0, text = "%d bell bonks", one = "1 bell bonk"},
	{key = "parries", title = "Nice Try", icon = "shield", least = 2.0, text = "%d perfect blocks"},
	{key = "throws", title = "Hug Monster", icon = "hug", least = 2.0, text = "threw %d animals"},
	{key = "flights", title = "Frequent Flyer", icon = "fly", least = 2.0, text = "flew %d times"},
	{key = "nap", title = "Sleepyhead", icon = "nap", least = 4.0, text = "napped %d s"},
	{key = "knockouts", title = "Lights Out", icon = "bonk", least = 2.0, text = "%d knock-outs"},
	{key = "swings", title = "Busy Paws", icon = "paw", least = 12.0, text = "%d swings"},
	{key = "jumps", title = "Bounce Boss", icon = "hop", least = 8.0, text = "%d jumps"},
	{key = "emotes", title = "Show-off", icon = "star", least = 2.0, text = "%d emotes"},
	{key = "ledges", title = "Cliffhanger", icon = "hop", least = 2.0, text = "%d ledge saves"},
]

var counts: Array[Dictionary] = []
var awarded := false
var _floats := PackedFloat64Array()
var _victims := PackedInt32Array()
var _sample := 0.0
@onready var _game := get_parent() as Match
const SAMPLE := 1.0 / 20.0


func _ready() -> void:
	Bus.hit.connect(func(target: Fighter, by: Fighter, move: StringName, power: float, _p: Vector3, _d: Vector3) -> void:
		if by and by != target:
			_most(by, "bonk", power)
			if move == &"bell":
				_add(by, "bells"))
	Bus.blocked.connect(func(target: Fighter, by: Fighter, _power: float, _p: Vector3, perfect: bool) -> void:
		if perfect:
			_add(target, "parries")
			if by and by != target and not by.is_ally(target):
				_add(by, "denied"))
	Bus.knocked_out.connect(func(target: Fighter, by: Fighter, seconds: float) -> void:
		_add(target, "nap", seconds)
		if _member(by) and _member(target) and by != target and not by.is_ally(target):
			_add(by, "knockouts")
			var bit := 1 << target.seat
			if (_victims[by.seat] & bit) == 0:
				_victims[by.seat] |= bit
				_add(by, "victims"))
	Bus.swung.connect(func(fighter: Fighter, _move: StringName) -> void: _add(fighter, "swings"))
	Bus.thrown.connect(func(fighter: Fighter, target: Node3D, _power: float) -> void:
		if target is Fighter:
			_add(fighter, "throws")
			_add(target, "flights"))
	Bus.jumped.connect(func(fighter: Fighter) -> void: _add(fighter, "jumps"))
	Bus.ledge_caught.connect(func(fighter: Fighter) -> void: _add(fighter, "ledges"))
	Bus.emoted.connect(func(fighter: Fighter, _emote: int) -> void: _add(fighter, "emotes"))
	Bus.fell_out.connect(func(fighter: Fighter, by: Fighter) -> void:
		if by and by != fighter:
			_add(by, "ringouts"))
	Bus.round_started.connect(func(_number: int) -> void:
		_floats.fill(0.0)
		_sample = 0.0)


func reset(size: int) -> void:
	awarded = false
	counts.clear()
	_floats.resize(size)
	_floats.fill(0.0)
	_victims.resize(size)
	_victims.fill(0)
	_sample = 0.0
	for seat in size:
		counts.append({})


## Standing jump, thrown body, catapult and wind all count. When the
## animal goes limp its driver switches off. Check for floor under the
## actual body so a long nap never turns into a record flight.
func advance(delta: float, fighters: Array[Fighter], fallen: Array[Fighter]) -> void:
	_sample += delta
	if _sample < SAMPLE:
		return
	for fighter in fighters:
		var seat := fighter.seat
		if fallen.has(fighter) or not _airborne(fighter):
			_floats[seat] = 0.0
			continue
		_floats[seat] += _sample
		_most(fighter, "flight", _floats[seat])
	_sample = 0.0


func _airborne(fighter: Fighter) -> bool:
	if fighter.state == Fighter.State.ACTIVE:
		return not fighter.driver.grounded
	if not fighter.is_limp():
		return false
	var at := fighter.center()
	var ray := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 0.72, 1)
	ray.hit_from_inside = true
	return fighter.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Up to `limit` awards. People come first and nobody gets a second one while others have none.
func awards(people: int, limit := 4) -> Array[Dictionary]:
	var given: Array[Dictionary] = []
	var used: Dictionary[int, bool] = {}
	var done: Dictionary[String, bool] = {}
	var give := func(kind: Dictionary, seat: int) -> void:
		var title: String = kind.title
		if title == "Worst Teammate" and not _has_teammate(seat):
			title = "Wrong Way"
		given.append({title = title, icon = kind.icon, seat = seat, text = _words(kind, counts[seat][kind.key])})
		used[seat] = true
		done[kind.title] = true
	for kind: Dictionary in AWARDS:
		var seat := _best(kind)
		if seat >= 0 and seat < people and not used.has(seat) and not done.has(kind.title) and given.size() < limit:
			give.call(kind, seat)
	# A person who led nothing still gets the thing they were nearest to leading.
	for seat in mini(people, counts.size()):
		if used.has(seat) or given.size() >= limit:
			continue
		var pick := {}
		var worth := 0.0
		for kind: Dictionary in AWARDS:
			var value: float = counts[seat].get(kind.key, 0.0)
			if not kind.get("leader", false) and not done.has(kind.title) and value >= kind.least and value / kind.least > worth:
				pick = kind
				worth = value / kind.least
		if pick:
			give.call(pick, seat)
	for repeats in [false, true]:
		for kind: Dictionary in AWARDS:
			var seat := _best(kind)
			if given.size() < limit and seat >= 0 and not done.has(kind.title) and (repeats or not used.has(seat)):
				give.call(kind, seat)
	return given


func _best(kind: Dictionary) -> int:
	var best := -1
	for seat in counts.size():
		var value: float = counts[seat].get(kind.key, 0.0)
		if value >= kind.least and (best < 0 or value > counts[best][kind.key]):
			best = seat
	return best


func _words(kind: Dictionary, value: float) -> String:
	if kind.has("one") and is_equal_approx(value, 1.0):
		return kind.one
	var text: String = kind.text
	if "%.1f" in text:
		return text % value
	return text % roundi(value) if "%d" in text else text


func _has_teammate(seat: int) -> bool:
	for other in _game.fighters:
		if other.seat != seat and _game.allies(_game.fighters[seat], other):
			return true
	return false


func _member(fighter: Fighter) -> bool:
	return fighter and fighter.seat >= 0 and fighter.seat < counts.size() and fighter == _game.fighters[fighter.seat]


func _add(fighter: Fighter, key: String, amount := 1.0) -> void:
	if _member(fighter):
		counts[fighter.seat][key] = counts[fighter.seat].get(key, 0.0) + amount


func _most(fighter: Fighter, key: String, value: float) -> void:
	if _member(fighter):
		counts[fighter.seat][key] = maxf(counts[fighter.seat].get(key, 0.0), value)
