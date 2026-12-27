extends SceneTree
## A tour can change scenery several times before the podium. Check that
## only the selected sets stay in memory and each film returns to its own.

var kit: RefCounted
var main: Node
var game: Node
var show: Node
var out := ""
var sets := ["water", "earth", "gravity", "fire", "wind"]
var early_exit := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		if word.begins_with("places="):
			sets = Array(word.trim_prefix("places=").split(","))
		if word == "exit":
			early_exit = true
	kit = load("res://tests/front_kit.gd").new(self, "tour_reel_%s" % sets[0])
	await kit.open_game()
	main = kit.main
	var setup: GDScript = load("res://front/match/match_setup.gd")
	var order: Array[int] = []
	for name in sets:
		order.append(setup.level_named(StringName(name)))
	order.reverse()
	var first: int = order.pop_back()
	setup._bag.assign(order)
	kit.check(await kit.fight([9, 11], [], {mode = &"stand", tour = true, wins = 3, arena = first, toys = false}), "tour")
	game = main.game
	show = main._replay_show
	var stages: Array[WeakRef] = []
	var peak := 0
	var first_memory := OS.get_static_memory_usage()
	for round in sets.size():
		var expected := round + 1
		if not await kit.until(func() -> bool: return game.phase == 3 and game.round_number == expected and not main.wipe.busy, 15.0):
			kit.check(false, "round %d never started" % expected)
			await kit.finish()
			return
		var level: Node3D = game.arena
		stages.append(weakref(level))
		kit.check(game.setup.place().id == StringName(sets[round]) and level.is_inside_tree(), "arrived at " + sets[round])
		await kit.frames(68)
		# Give the selector known, evenly spaced choices. The regular
		# blooper test checks live game signals and judging.
		show.reel._action(game.fighters[round % 2], &"parry", "Take %d" % expected, StringName("round_%d" % expected), 4.0 + round)
		await kit.frames(90)
		var dropped: Node3D = game.fighters[1 - round % 2]
		dropped.fall_out()
		await kit.until(func() -> bool: return game.phase != 3)
		if show.state == 0 and not show.is_wanted():
			game.hurry()
		peak = maxi(peak, OS.get_static_memory_usage())
		print("SET ", sets[round], " clips ", show.reel.clips.size(), " stages ", show.reel._stages.size(), " static ", OS.get_static_memory_usage(), " vram ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
	if not await kit.until(func() -> bool: return kit.page() == "results" and not main.wipe.busy, 18.0):
		kit.check(false, "never got to the podium")
		await kit.finish()
		return
	print("Peak increase ", peak - first_memory)
	var clips: Array = show.reel.clips
	kit.check(clips.size() == 4 and show.reel._stages.size() <= 3, "kept a bounded set and a maximum of three other maps")
	kit.check(stages[0].get_ref() == null, "a displaced cut lets go of its scenery")
	var final_set: Node3D = game.arena
	await kit.seconds(1.0)
	await kit.pad(JOY_BUTTON_Y)
	if not await kit.until(func() -> bool: return kit.page() == "reel" and not main.wipe.busy, 7.0):
		kit.check(false, "no reel")
		await kit.finish()
		return
	for i in clips.size():
		var clip: Node = clips[i]
		var scene: Node = stages[clip.round_no - 1].get_ref()
		kit.check(show.cut == clip and game.arena == scene and scene.is_inside_tree() and scene.visible, "round %d is back in %s" % [clip.round_no, scene.title if scene else "-"])
		var active := 0
		for stage in stages:
			if stage.get_ref() and stage.get_ref().is_inside_tree():
				active += 1
		kit.check(active == 1 and not game.arena.can_process() and show._camera.current, "one visible set and no live simulation")
		await kit.frames(42)
		if out:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("set_%02d.jpg" % i), 0.95)
		if early_exit:
			main.close_game()
			return
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	kit.check(game.arena != final_set, "wrap back to an earlier stop")
	await kit.pad(JOY_BUTTON_B)
	await kit.until(func() -> bool: return kit.page() == "results" and not main.wipe.busy)
	kit.check(game.arena == final_set and final_set.is_inside_tree() and not game.visible, "back to the true final set")
	main.go(&"home")
	await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy)
	await kit.frames(5)
	kit.check(stages.all(func(stage: WeakRef) -> bool: return stage.get_ref() == null), "all five arenas released on leaving the match")
	kit.check(Engine.time_scale == 1.0 and main.stage.camera.current, "playing time and Home restored")
	await kit.finish()
