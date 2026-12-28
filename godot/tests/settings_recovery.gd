extends SceneTree
## A power cut can leave a syntactically valid prefix of a settings file.
## Reopen the household at each boundary, including the separate sticker book.

var kit: RefCounted
var settings: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "recovery")
	settings = load("res://front/app/settings.gd")
	await kit.open_game()
	var path: String = ProjectSettings.globalize_path(settings.file)
	var stickers := path.get_basename() + "_stickers.cfg"
	kit.check(path.ends_with("front_test_recovery.cfg"), "a disposable household")
	await kit.close_game()
	# The previous release used unmarked ConfigFiles, including typed lists.
	var first := "[settings]\nmaster=5\n[records]\nboss_2=86.25\n"
	var page := "[earned]\ntop_dog=true\n[so_far]\nwins=8\nwon_with=Array[int]([1, 2])\n"
	_write(path, first)
	_write(stickers, page)
	await kit.resume_game()
	kit.check(settings.values.master == 5 and settings.record("boss_2") == 86.25, "old volume and best time")
	kit.check(kit.main.book.wins == 8 and kit.main.book.won_with == [1, 2], "old sticker counters")
	settings.put("master", 7)
	kit.main.book.wins = 9
	kit.main.book._write()
	await kit.close_game()
	var whole := FileAccess.get_file_as_string(path)
	var whole_book := FileAccess.get_file_as_string(stickers)
	kit.check(_text(path + ".prev") == first and _text(stickers + ".prev") == page, "keep the previous saves byte for byte")
	# Both prefixes are perfectly legal ConfigFiles. Neither is a complete save.
	_write(path, whole.get_slice("[lineup]", 0))
	_write(stickers, whole_book.get_slice("[so_far]", 0))
	await kit.resume_game()
	kit.check(settings.values.master == 5 and settings.record("boss_2") == 86.25, "no half-empty wardrobe or lost record")
	kit.check(kit.main.book.wins == 8 and kit.main.book.won_with == [1, 2], "recover scores as well as stickers")
	settings.put("master", 9)
	kit.main.book.wins = 10
	kit.main.book._write()
	await kit.close_game()
	kit.check(_text(path + ".prev") == first and _text(stickers + ".prev") == page, "a damaged file cannot replace a good backup")
	# Interrupted just after setting aside the old files.
	kit.check(DirAccess.rename_absolute(path, path + ".new") == OK, "stage the new settings")
	kit.check(DirAccess.rename_absolute(stickers, stickers + ".new") == OK, "stage the new book")
	await kit.resume_game()
	kit.check(settings.values.master == 9 and kit.main.book.wins == 10, "a complete staged file beats an older backup")
	settings.put("master", 3)
	kit.main.book.wins = 11
	kit.main.book._write()
	await kit.close_game()
	kit.check(_text(path + ".prev").contains("master=9") and _text(stickers + ".prev").contains("wins=10"), "preserve the recovered version before reusing its slot")
	_write(path, "")
	_write(stickers, "")
	_write(path + ".new", whole.get_slice("[lineup]", 0))
	_write(stickers + ".new", whole_book.get_slice("[so_far]", 0))
	await kit.resume_game()
	kit.check(settings.values.master == 9 and settings.record("boss_2") == 86.25, "recover when both current and staged settings are torn")
	kit.check(kit.main.book.wins == 10 and kit.main.book.earned.has(&"top_dog"), "recover when both current and staged books are torn")
	await kit.finish()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
