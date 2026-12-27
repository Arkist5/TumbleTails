extends SceneTree
## Saved files that are old, damaged or full of nonsense: the game opens, every page opens, and a fight starts.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_files.gd

const NONSENSE := {
	"nonsense": """[settings]
master="loud"
quality=77
rung=-4
fps=99
shake=-3
[lineup]
animals=[]
bots=99
level=42
teams="yes"
wins=-3
arena="moon"
mode="chess"
[wardrobe]
worn=[5, {"head": 7}, "x"]
won="all"
fresh=[null, 3, "party"]
[records]
boss_1="fast"
boss_2=[1]
""",
	"strange lists": """[settings]
rung=400
[lineup]
animals=["pup", 400]
bots=-5
level=-1
wins=0
[wardrobe]
worn={}
won=[[], {}, "party", "party"]
[records]
boss_1={}
""",
	"one animal": """[lineup]
animals=[3]
""",
	"torn": "[settings]\nmaster=8\n[lineup]\nanimals=[0, ",
	"bytes": "\u0001\u0002\u0003 = = [[[",
	"empty": "",
}
const STICKERS := {
	"nonsense": "[earned]\ntop_dog=1\nnobody=true\n[fresh]\nnobody=true\n[so_far]\nwins=[]\nwon_with=7\ntoys={}\n",
	"strange lists": "[earned]\ntop_dog=true\n[so_far]\nwins=\"many\"\nwon_with=[99, -1, \"x\", 2, 2]\ntoys=[1, \"mallet\", \"mallet\", \"spoon\"]\n",
	"torn": "[earned]\ntop_dog=true\n[so_far]\nwon_with=[1,",
}

var kit: RefCounted
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "hunt_files")
	var settings: GDScript = load("res://front/app/settings.gd")
	var usual: Dictionary = settings.lineup.duplicate(true)
	for name: String in NONSENSE:
		settings.lineup = usual.duplicate(true)
		await _open(name, settings)
	await kit.finish()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _open(name: String, settings: GDScript) -> void:
	if main:
		main.queue_free()
		await kit.frames(3)
	settings.file = "user://front_test_hunt_files.cfg"
	_write(settings.file, NONSENSE[name])
	_write(settings.file.get_basename() + "_stickers.cfg", STICKERS.get(name, ""))
	main = (load("res://front/main.tscn") as PackedScene).instantiate()
	main.pause_when_away = false
	kit.main = main
	root.add_child(main)
	await kit.frames(4)
	var line: Dictionary = settings.lineup
	var good: bool = line.animals.size() == 2 and line.animals.all(func(animal: Variant) -> bool: return animal is int and animal >= 0 and animal < 12) and line.animals[0] != line.animals[1]
	kit.check(good, "%s: two animals: %s" % [name, line.animals])
	kit.check(line.level >= 0 and line.level <= 2 and line.wins >= 1 and line.wins <= 5 and line.bots >= 0 and line.bots <= 7, "%s: bots %d, level %d, wins %d" % [name, line.bots, line.level, line.wins])
	kit.check(settings.records.values().all(func(best: Variant) -> bool: return best is float and best > 0.0), "%s: records %s" % [name, settings.records])
	var values: Dictionary = settings.values
	kit.check(values.fps < 7 and values.shake >= 0 and values.master is int and values.quality <= 2, "%s: settings make sense" % name)
	var book: Node = main.book
	kit.check(book.wins >= 0 and book.toys_tried.all(func(kind: String) -> bool: return kind in ["mallet", "glove", "wand", "umbrella", "chicken", "pie", "cushion"]), "%s: stickers so far: %d wins, %s, %s" % [name, book.wins, book.won_with, book.toys_tried])
	for page: StringName in [&"stickers", &"settings", &"guide", &"home"]:
		main.go(page)
		await kit.frames(5)
		kit.check(kit.page() == String(page), "%s: %s opens" % [name, page])
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() == "lineup", 3.0)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A)
	await kit.until(func() -> bool: return kit.page() == "place", 3.0)
	await kit.frames(5)
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return main.game != null and main.game.phase == 3, 12.0), "%s: and a fight starts, %d animals" % [name, main.game.fighters.size() if main.game else 0])
