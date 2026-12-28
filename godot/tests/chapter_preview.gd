extends SceneTree
## A preview unlocks exactly one chapter, in a save of its own.
## The runner passes no arguments, so this checks both halves by hand.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "chapter_preview")
	await kit.open_game()
	var preview: GDScript = load("res://front/app/preview.gd")
	kit.check(preview.wanted() == (5 if "preview=globe" in OS.get_cmdline_user_args() else -1), "only when asked")
	if preview.wanted() == 5:
		var passport: RefCounted = kit.main.passport
		kit.check(passport.unlocked(5) and not passport.cleared(5) and passport.next_stop() == 5 and passport.clears() == 5, "opens at the snow globe")
	else:
		kit.check(not kit.main.passport.unlocked(1), "a normal start is still a new trip")
	await kit.finish()
