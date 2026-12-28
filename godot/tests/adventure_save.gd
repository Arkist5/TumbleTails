extends SceneTree
## Six trips across the real save boundary, including substituted seats,
## collected-on-different-visits stars and deliberately torn writes.

var kit: RefCounted
var book: RefCounted
var path := ""


func _initialize() -> void:
	_run.call_deferred()


func _read() -> RefCounted:
	var result: RefCounted = load("res://adventure/passport.gd").new()
	result.read()
	return result


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "journey")
	await kit.open_game()
	book = _read()
	path = book.file.path
	kit.check(path.ends_with("front_test_journey_adventure.json") and not FileAccess.file_exists(path), "visiting home creates no save")
	kit.check(book.clears() == 0 and book.stars() == 0 and book.next_stop() == 0, "fresh map")
	kit.check(book.unlocked(0) and not book.unlocked(0, true) and not book.unlocked(1), "normal heist comes first")
	kit.check(not book.stamp(0, true, 1, 7, 50000) and not book.stamp(1, false, 1, 7, 50000), "can't skip a stop")
	var trail: GDScript = load("res://adventure/trail.gd")
	var modes: GDScript = load("res://modes/modes.gd")
	kit.check(not modes.ready_modes().any(func(row: Dictionary) -> bool: return row.id == &"adventure"), "regular mode picker is unchanged")
	var pieces := {}
	for i in trail.STOPS.size():
		var stop: Dictionary = trail.STOPS[i]
		kit.check(stop.stars.size() == 3 and stop.pieces.size() == 2, "three goals and a costume for " + stop.short)
		for piece: StringName in stop.pieces:
			kit.check(not pieces.has(piece) and not Closet.still_wrapped().has(piece), str(piece) + " is exclusive")
			pieces[piece] = true
		for hard: bool in [true, false]:
			var animals: Array[int] = [0]
			for count: int in [1, 2]:
				var plan: RefCounted = trail.setup(i, hard, animals)
				kit.check(plan.people.size() == count and plan.level == (2 if hard else 1), "the right crew")
				kit.check(plan.teams and not plan.toys and plan.size() <= 8 and plan.place().id == stop.id, "party rules stay home")
				animals.append(3)
	var report: Dictionary = book.stamp(0, false, 1, 1, 43001)
	kit.check(report.first and report.new_stars == 1 and report.record, "first chapter clear")
	kit.check(report.gift and Closet.is_fresh(&"shortcake") and Closet.is_fresh(&"roulade") and Closet.adventures_left() == 5, "both pieces of exactly one costume")
	Closet.put(0, &"head", &"shortcake")
	Settings.write()
	Settings.read()
	kit.check(Closet.outfit(0).head == &"shortcake" and not Closet.is_fresh(&"shortcake") and Closet.is_fresh(&"roulade"), "one piece worn, one still new after reload")
	if not FileAccess.file_exists(path):
		kit.check(false, "first clear is on disk")
		await kit.finish()
		return
	var old := _read()
	kit.check(old.clears() == 1 and old.unlocked(0, true) and old.unlocked(1) and old.next_stop() == 1, "unlock the hard heist and the train")
	report = book.stamp(0, false, 1, 3, 53000)
	kit.check(not report.record and report.new_stars == 2 and not report.first and not report.gift, "keep both stars and the faster time")
	report = book.stamp(0, false, 2, 0, 33000, true)
	kit.check(not report.record and not book.best(0, false, 2), "substitute cannot set a duo record")
	book.stamp(0, false, 2, 1, 34000)
	report = book.stamp(0, true, 2, 4, 46000)
	kit.check(report.hard and report.record and not report.first, "first hard clear")
	book = _read()
	kit.check(book.stars() == 3 and book.clears(true) == 1, "combined all stars")
	kit.check(book.best(0, false, 1) == 43001 and book.best(0, false, 2) == 34000 and book.best(0, true, 2) == 46000, "separate records")
	kit.check(trail.time_text(book.best(0, false, 1)) == "0:43.01", "don't round 43.001 down")
	old.stamp(0, false, 1, 7, 10000)
	kit.check(old.file.read_only and old.note() and _read().best(0, false, 1) == 43001, "running copy cannot overwrite")
	for i in range(1, trail.STOPS.size()):
		var hull: bool = trail.STOPS[i].get("hull", false)
		book.stamp(i, false, 1, 7, 62 if hull else 52000)
		if hull:
			book.stamp(i, false, 1, 7, 82)
			book.stamp(i, false, 1, 7, 72)
			kit.check(book.best(i, false, 1) == 82, "the ship wants more hull")
		book.stamp(i, true, 1, 7, 78 if hull else 55000)
	kit.check(trail.duration(3,true,2)==76 and trail.duration(3,true,1)==99,"Hard gives a solo operator the longer shift")
	kit.check(book.stamp(3,true,2,6,79424).is_empty() and not book.stamp(3,true,2,6,75999).is_empty(),
			"only new duo times inside their clock count")
	book = _read()
	kit.check(book.best(3,true,2)==75999,"duo shift saved to the right column")
	kit.check(book.clears(true) == 6 and book.stars() == 18 and book.next_stop() == 5, "whole journey")
	kit.check(Closet.adventures_left() == 0 and Closet.is_open(&"mantle") and Closet.is_open(&"snowdome"), "all six sets")
	Settings.wardrobe = Closet.tidy({})
	book = _read()
	kit.check(Closet.adventures_left() == 0 and Settings.wardrobe.won.size() == 12, "restore clothes from passport")
	var honours: RefCounted = kit.main.honours
	honours.travelled(book)
	kit.check(honours.earned("adventure") and honours.earned("summit"), "both trophies")
	_faults()
	_older_family()
	await kit.finish()


func _write(name: String, data: String) -> void:
	var f := FileAccess.open(name, FileAccess.WRITE)
	f.store_string(data)
	f.close()


func _faults() -> void:
	var packed := FileAccess.get_file_as_string(path)
	var source: Dictionary = JSON.parse_string(packed)
	for bad: String in ["star", "rank", "record", "type", "hole", "future chapter", "partial"]:
		var next := source.duplicate(true)
		next.revision += 1
		match bad:
			"star": next.data.throne.stars = 8
			"rank": next.data.bakery.rank = -1
			"record": next.data.bay.best[2] = 101
			"type": next.data.express.best = "10"
			"hole": next.data.bay = {rank = 0, stars = 0, best = [0, 0, 0, 0]}
			"future chapter": next.data.unknown = next.data.bakery
			"partial": next.data.erase("throne")
		_write(path + ".new", JSON.stringify(next))
		kit.check(_read().file.revision == int(source.revision), "reject malformed data " + bad)
	_write(path, "torn")
	book = _read()
	kit.check(book.file.recovered and book.file.revision == int(source.revision) - 1 and book.note(), "recover previous")
	_write(path + ".new", packed)
	book = _read()
	kit.check(book.file.recovered and book.file.revision == int(source.revision), "finish interrupted write")
	book.stamp(0, false, 1, 7, 41000)
	kit.check(_read().best(0, false, 1) == 41000, "recovery sticks")
	source.version += 1
	_write(path, JSON.stringify(source))
	book = _read()
	book.stamp(0, false, 1, 7, 40000)
	kit.check(book.file.read_only and FileAccess.get_file_as_string(path) == JSON.stringify(source), "protect future save")


## A household that finished all five chapters before the snow globe came
## out keeps every star, record and trophy, and simply finds one more stop.
func _older_family() -> void:
	var page := {rank = 2, stars = 7, best = [40000, 0, 41000, 0]}
	var old := {}
	for id: String in ["bakery", "express", "bay", "factory", "throne"]:
		old[id] = page.duplicate(true)
	old.bay.best = [90, 0, 80, 0]
	for suffix: String in ["", ".prev", ".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	var writer: RefCounted = load("res://front/app/keepsake_file.gd").new("adventure", func(_data: Dictionary) -> bool: return true)
	writer.load_data()
	writer.save(old)
	book = _read()
	kit.check(not book.file.read_only and not book.note(), "a five-chapter save opens as normal")
	kit.check(book.clears() == 5 and book.stars() == 15 and book.best(4, true, 1) == 41000, "nothing lost")
	kit.check(book.perfect(), "the golden party stays golden")
	kit.check(book.next_stop() == 5 and book.unlocked(5) and not book.unlocked(5, true) and not book.cleared(5), "the globe is next")
	book.stamp(0, false, 1, 7, 39000)
	kit.check(not JSON.parse_string(FileAccess.get_file_as_string(path)).data.has("globe"), "an older copy of the game can still read it")
	kit.check(_read().best(0, false, 1) == 39000, "and it still saves")
	kit.check(not book.stamp(5, false, 1, 3, 70000).is_empty() and _read().cleared(5) and _read().stars() == 17, "first snow day is kept")
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	source.revision += 1
	source.data.throne = {rank = 0, stars = 0, best = [0, 0, 0, 0]}
	_write(path + ".new", JSON.stringify(source))
	kit.check(_read().file.revision == int(source.revision) - 1, "no globe without the throne")
