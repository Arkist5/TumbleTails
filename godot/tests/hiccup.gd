extends SceneTree
## Looks for single slow frames and says what went on in them. Not a pass/fail test.
## godot --path godot --resolution 1920x1080 -s tests/hiccup.gd -- [level=ruins] [seconds=60] [over=16] [mode=stand] [auto=1]
## Also lists every frame that had to compile a shader or make a texture, which is what counts on a busy computer.

const PIPES := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

var args := {level = "ruins", seconds = "60", over = "16", mode = "stand", wins = "9"}
var said: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "hiccup")
	await kit.open_game()
	var main: Node = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(0, true)
	if args.get("auto", "") == "":
		# The automatic picture has hitches of its own, by design.
		load("res://front/app/settings.gd").values.auto = false
		load("res://front/app/settings.gd").apply_quality(root)
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	setup.people.assign([0, 1])
	setup.bots.assign([2, 3, 4, 5, 6, 7])
	setup.wins = args.wins.to_int()
	setup.level = 2
	setup.mode = StringName(args.mode)
	setup.arena = setup.level_named(StringName(args.level))
	for seat in 2:
		main.players.sit(seat, main.players.call(&"_pad", seat))
	main.start_match(setup)
	await kit.until(func() -> bool: return main.game != null and main.game.phase == 3)
	for seat in 2:
		main.game.drive_seat(seat, 2)
	var bus := root.get_node("Bus")
	for signal_info in bus.get_signal_list():
		var name: String = signal_info.name
		if name in ["stepped", "swung", "child_entered_tree", "ready", "renamed"]:
			continue
		if (bus.get_script() as Script).has_script_signal(name):
			bus.connect(name, func(...given: Array) -> void: said.append("%s %s" % [name, given[2] if name == "hit" else given[0] if given and given[0] is StringName else ""]))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var last := Time.get_ticks_usec()
	var until: int = Time.get_ticks_msec() + args.seconds.to_int() * 1000
	var pipes := _pipes()
	var memory := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var frames: Array[float] = []
	var again: Array[float] = []
	var was: Array[String] = []
	var banner: String = main.hud._banner
	while Time.get_ticks_msec() < until and main.game:
		main.game._alone = 0.0
		await process_frame
		var now := Time.get_ticks_usec()
		var took := (now - last) / 1000.0
		last = now
		frames.append(took)
		if main._replay_show.state == 2:
			again.append(took)
		var fresh := _pipes()
		var held := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		if main.hud._banner != banner:
			banner = main.hud._banner
			said.append("banner '%s'" % banner)
		var on: Array[String] = []
		for node: Node in main.effects.get_children():
			if node is Node3D and node.get_script() and (node as Node).get_script().get_global_name() == &"DizzyStars":
				on.append("dizzy")
			elif "_points" in node and node._points.size() > 1:
				on.append("trail")
		if main.effects._words.get_child_count() > 0:
			on.append("word")
		for who in main._markers._on:
			if main._markers._on[who]:
				on.append("shade")
		var new: Array = on.filter(func(what: String) -> bool: return on.count(what) > was.count(what))
		was = on
		if took > args.over.to_float() or fresh != pipes or held != memory:
			var made: Array[String] = []
			for index in PIPES.size():
				if fresh[index] > pipes[index]:
					made.append("%s +%d" % [["canvas", "mesh", "surface", "draw", "special"][index], fresh[index] - pipes[index]])
			print("%6.1f s  %5.1f ms  process %.1f physics %.1f gpu %.1f  phase %d state %d  pipes %s  textures %+.0f kB  %s %s" % [now / 1e6, took, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), main.game.phase, main._replay_show.state, made, (held - memory) / 1024.0, said, new])
		pipes = fresh
		memory = held
		said.clear()
	frames.sort()
	var count := frames.size()
	print("%d frames: middle %.1f ms, 99 in 100 %.1f, 999 in 1000 %.1f, worst %.1f" % [count, frames[count / 2], frames[int(count * 0.99)], frames[int(count * 0.999)], frames[-1]])
	if again:
		again.sort()
		print("in replays, %d frames: middle %.1f ms, 99 in 100 %.1f" % [again.size(), again[again.size() / 2], again[int(again.size() * 0.99)]])
	quit()


func _pipes() -> Array:
	return PIPES.map(func(which: int) -> int: return int(Performance.get_monitor(which)))
