class_name Passport
## The chapter map belongs to the household. A return trip may collect one
## missing star at a time. Fastest solo and fastest pair stay independent,
## with separate books for Normal and Hard. The ship measures hull instead.

const EMPTY := {rank = 0, stars = 0, best = [0, 0, 0, 0]}
## Stops added after families had saves. Left out of the file until won.
const ADDED := [&"globe"]

var pages: Array[Dictionary] = []
var file: KeepsakeFile


func read() -> void:
	file = KeepsakeFile.new("adventure", _valid)
	var data := file.load_data()
	pages.clear()
	for stop: Dictionary in Trail.STOPS:
		var page: Dictionary = data.get(String(stop.id), EMPTY)
		var best: Array[int] = []
		for number: Variant in page.best:
			best.append(int(number))
		pages.append({rank = int(page.rank), stars = int(page.stars), best = best})
	# Recover the outfits even if a power loss separated the two writes.
	# Loading a file alone never writes the player's settings.
	for index in pages.size():
		if cleared(index):
			Closet.grant(Trail.STOPS[index].pieces)


func cleared(chapter: int, hard := false) -> bool:
	return pages[chapter].rank >= (2 if hard else 1)


func unlocked(chapter: int, hard := false) -> bool:
	return cleared(chapter) if hard else chapter == 0 or cleared(chapter - 1)


func next_stop() -> int:
	return mini(Trail.STOPS.size() - 1, clears())


func clears(hard := false) -> int:
	var n := 0
	for index in pages.size():
		if cleared(index, hard):
			n += 1
	return n


func stars() -> int:
	var n := 0
	for page: Dictionary in pages:
		n += Trail.stars(page.stars)
	return n


## Everything on the road to the birthday. Later stops never take the gold back.
func perfect() -> bool:
	for index in Trail.PARTY + 1:
		if not cleared(index, true) or pages[index].stars != 7:
			return false
	return true


func best(chapter: int, hard: bool, count: int) -> int:
	return pages[chapter].best[(2 if hard else 0) + count - 1]


func note() -> String:
	if file.read_only or file.write_failed:
		return "Adventure progress only lasts this session"
	if file.recovered:
		return "Recovered your last good adventure save"
	return ""


## Called once on a win with at least one human left at the controls.
## A substitute may help finish the chapter, but cannot set a duo record.
func stamp(chapter: int, hard: bool, count: int, bits: int, score: int, substitute := false) -> Dictionary:
	if not unlocked(chapter, hard) or count < 1 or count > 2 or bits < 0 or bits > 7 or score <= 0:
		return {}
	var stop: Dictionary = Trail.STOPS[chapter]
	var hull: bool = stop.get("hull", false)
	if score > (100 if hull else Trail.duration(chapter,hard,count) * 1000 + 10):
		return {}
	var page := pages[chapter]
	var before := best(chapter, hard, count)
	var first := not cleared(chapter)
	var record := (not substitute and (not before or (score > before if hull else score < before)))
	var report := {
		first = first, hard = hard and not cleared(chapter, true), record = record, previous = before,
		new_stars = bits & ~int(page.stars), gift = false, substitute = substitute,
	}
	page.rank = maxi(int(page.rank), 2 if hard else 1)
	page.stars |= bits
	if record:
		page.best[(2 if hard else 0) + count - 1] = score
	var data := {}
	for index in pages.size():
		var id: StringName = Trail.STOPS[index].id
		if id not in ADDED or cleared(index):
			data[String(id)] = pages[index]
	file.save(data)
	report.gift = Closet.grant(stop.pieces)
	if report.gift:
		Settings.write()
	return report


## Require a contiguous route and exactly four bounded records. Recover a
## previous good copy when the newest one has only part of the route.
static func _valid(data: Dictionary) -> bool:
	var reached := true
	var known := 0
	for stop: Dictionary in Trail.STOPS:
		if stop.id in ADDED and not data.has(String(stop.id)):
			reached = false
			continue
		known += 1
		var raw: Variant = data.get(String(stop.id))
		if not raw is Dictionary:
			return false
		var page: Dictionary = raw
		if page.size() != 3 or not KeepsakeFile.whole(page.get("rank"), 2) or not KeepsakeFile.whole(page.get("stars"), 7):
			return false
		if not reached and page.rank > 0 or page.rank == 0 and page.stars != 0:
			return false
		if not page.get("best") is Array or page.best.size() != 4:
			return false
		for i in 4:
			# Keep the original upper bound on load. A shorter co-op
			# clock must never invalidate an existing household save.
			var cap := 100 if stop.get("hull", false) else int(stop.seconds[i / 2]) * 1000 + 10
			var value: Variant = page.best[i]
			if not KeepsakeFile.whole(value, cap) or value > 0 and page.rank <= i / 2:
				return false
		reached = page.rank > 0
	return data.size() == known
