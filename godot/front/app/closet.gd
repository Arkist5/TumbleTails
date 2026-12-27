class_name Closet
## What the players own and wear. Everybody shares one closet; what each person has on is their own.
## Kept in Settings.wardrobe, so it lands in the same file as everything else.

## One bot in this many comes dressed up.
const BOTS_DRESSED := 3

# Its own dice, so clothes never change how a fight with a fixed seed goes.
static var _dice := RandomNumberGenerator.new()


static func outfit(seat: int) -> Dictionary:
	return Settings.wardrobe.worn[seat] if seat < Settings.wardrobe.worn.size() else {}


## Put a piece in its slot, or take the slot's piece off with an empty name.
static func put(seat: int, slot: StringName, id: StringName) -> void:
	var on := outfit(seat)
	if id:
		on[slot] = id
	else:
		on.erase(slot)
	Settings.wardrobe.fresh.erase(id)


static func is_open(id: StringName) -> bool:
	return Wardrobe.has(id) and (Wardrobe.PIECES[id].get("open", false) or Settings.wardrobe.won.has(id))


static func open_in(slot: StringName) -> Array[StringName]:
	return Wardrobe.of_slot(slot).filter(is_open)


static func still_wrapped() -> Array[StringName]:
	var left: Array[StringName] = []
	for id: StringName in Wardrobe.PIECES:
		if not is_open(id) and not Wardrobe.PIECES[id].get("adventure", false):
			left.append(id)
	return left


## Adventure outfits come as sets. Opening an already-owned costume never
## sends the "New!" sticker back or changes what somebody is wearing.
static func grant(pieces: Array) -> bool:
	var added := false
	for id: StringName in pieces:
		if Wardrobe.has(id) and Wardrobe.PIECES[id].get("adventure", false) and not is_open(id):
			Settings.wardrobe.won.append(id)
			Settings.wardrobe.fresh.append(id)
			added = true
	return added


## Won, but nobody has tried it on yet.
static func is_fresh(id: StringName) -> bool:
	return Settings.wardrobe.fresh.has(id)


static func anything_fresh() -> bool:
	return not Settings.wardrobe.fresh.is_empty()


static func adventures_left() -> int:
	var count := 0
	for id in Wardrobe.of_slot(&"head"):
		if Wardrobe.PIECES[id].get("adventure", false) and not is_open(id):
			count += 1
	return count


## The present after a match: a piece nobody had yet, or an empty name once the closet is full.
static func unwrap() -> StringName:
	var left := still_wrapped()
	if left.is_empty():
		return &""
	var id: StringName = left[_dice.randi() % left.size()]
	Settings.wardrobe.won.append(id)
	Settings.wardrobe.fresh.append(id)
	Settings.write()
	return id


## Something on the head most of the time, and never what they have on already.
static func surprise(seat: int) -> void:
	var before := outfit(seat).duplicate()
	for attempt in 8:
		for slot in Wardrobe.SLOTS:
			var choice := open_in(slot)
			var bare := _dice.randf() < (0.1 if slot == &"head" else 0.35)
			put(seat, slot, &"" if bare or choice.is_empty() else choice[_dice.randi() % choice.size()])
		if outfit(seat) != before:
			return


## Bots show off pieces from the whole wardrobe, also ones still in their box: something to look forward to.
static func for_bot() -> Dictionary:
	return Wardrobe.surprise(_dice) if _dice.randi_range(1, BOTS_DRESSED) == 1 else {}


## Whatever was in the file, made safe.
static func tidy(saved: Dictionary) -> Dictionary:
	var clean := {worn = [{}, {}], won = [], fresh = []}
	for key: String in ["won", "fresh"]:
		var list: Variant = saved.get(key)
		if list is Array:
			for entry: Variant in list:
				var id := StringName(str(entry))
				if Wardrobe.has(id) and not Wardrobe.PIECES[id].get("open", false) and not clean[key].has(id):
					clean[key].append(id)
	clean.fresh = clean.fresh.filter(func(id: StringName) -> bool: return clean.won.has(id))
	var worn: Variant = saved.get("worn")
	if worn is Array:
		for seat in mini(2, worn.size()):
			var outfit := Wardrobe.tidy(worn[seat])
			for slot: StringName in outfit.keys():
				if not Wardrobe.PIECES[outfit[slot]].get("open", false) and not clean.won.has(outfit[slot]):
					outfit.erase(slot)
			clean.worn[seat] = outfit
	return clean
