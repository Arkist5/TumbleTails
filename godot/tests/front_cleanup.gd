extends SceneTree
## Quitting from the title should release every menu, including those nobody visited.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "front_cleanup")
	var initial := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	await kit.open_game()
	await kit.frames(78)
	var show_ref: WeakRef = weakref(kit.main.stage._home)
	kit.check(not kit.main.stage._home._script.is_empty(), "the first wave is still playing")
	await kit.close_game()
	kit.check(show_ref.get_ref() == null, "the title's unfinished cues are released")
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - initial
	kit.check(orphans == 0, "closing without opening a menu leaves %d extra nodes" % orphans)
	quit(0 if kit.failures == 0 else 1)
