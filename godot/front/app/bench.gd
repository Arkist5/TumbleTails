class_name Bench
extends Node
## A performance check inside the finished game: Tumble Tails -- bench [seconds=8] [window] [levels=wind,fire]
## Eight animals fight in every arena while frames are timed. Prints a table, saves it as user://bench.txt, quits.
## With "stalls" it also names every frame that took over 45 ms.
## With "split" two people never share one picture where there is a choice.
## With "clouds" five of the eight are out at once and throw things.
## With "toys" everybody keeps getting the busiest toys, and somebody is always frozen.
## Add "finale" to time the warning, flood and collapsing towers in Royal Rumpus.
## With "parts" it says instead what each part of the picture costs: the same moment, drawn without it.
## Add "counters" for live cost per tick and draw. "detail=0", 1 or 2 locks the picture.
## "highlights" runs a full eight-way round, plays the podium reel and
## writes one local video in a separate bench profile.
## "trail" runs each chapter with the controller stand-ins in the
## release game. Add "solo", "hard" or e.g. "levels=express,bay".
## Pass "seed=123" to give each arena the same initial random seed for comparison.

var main: Main
var _spans: PackedFloat32Array = []
var _timing := false
var _lines: PackedStringArray = []
## With "stalls": every frame longer than 45 ms from the title on, and what was going on.
var _stalls := false
var _first_usec := 0
var _last_usec := 0
var _handing_out := false
var _next_toy := 0.0
var _seed := -1


static func wanted() -> bool:
	return OS.get_cmdline_user_args().has("bench")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _process(delta: float) -> void:
	if _stalls:
		var now := Time.get_ticks_usec()
		if _first_usec == 0:
			_first_usec = now
		elif now - _last_usec > 45000:
			var game := main.game
			_say("stall %5.0f ms at %6.2f s  %s" % [(now - _last_usec) * 0.001, (now - _first_usec) * 0.000001, "%s, %s, %.1f s left" % [game.arena.title if game.arena else "loading", Match.Phase.find_key(game.phase), game.clock] if game else "menus"])
		_last_usec = now
	if _timing:
		_spans.append(Tempo.real(delta) * 1000.0)


## One toy a second into the next empty paw, and ice round somebody, and ice on the floor.
func _physics_process(delta: float) -> void:
	_next_toy -= delta
	if not _handing_out or _next_toy > 0.0 or main.game == null or main.game.phase != Match.Phase.FIGHT:
		return
	_next_toy = 0.6
	var awake := main.game.living().filter(func(who: Fighter) -> bool: return who.state == Fighter.State.ACTIVE and who.hand.toy == null)
	if awake.is_empty():
		return
	var one: Fighter = awake.pick_random()
	if randf() < 0.3 and one.is_grounded():
		main.game.add_child(ToyIce.new(null, one, Vector3.ZERO))
		main.game.add_child(ToySlick.new({collider = main.game.arena, position = one.global_position + Vector3.RIGHT, normal = Vector3.UP}))
		return
	var toy := Toy.make([&"magnet", &"rocket", &"freezer", &"bowl", &"skates"].pick_random())
	toy.position = one.center()
	main.game.add_child(toy)
	one.hand.take(toy)


func _run() -> void:
	var seconds := 8.0
	var only: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seconds="):
			seconds = arg.trim_prefix("seconds=").to_float()
		elif arg.begins_with("levels="):
			only = arg.trim_prefix("levels=").split(",")
		elif arg.begins_with("seed="):
			_seed = arg.trim_prefix("seed=").to_int()
		elif arg.begins_with("detail="):
			Settings.values.auto = false
			Settings.values.quality = clampi(arg.trim_prefix("detail=").to_int(), 0, 2)
			Settings.apply_quality(get_viewport())
	_stalls = OS.get_cmdline_user_args().has("stalls")
	if OS.get_cmdline_user_args().has("shared"):
		Settings.lineup.camera = 1
	elif OS.get_cmdline_user_args().has("split"):
		Settings.lineup.camera = 0
	main.pause_when_away = false
	main.steady.always = true
	if OS.get_cmdline_user_args().has("window"):
		get_window().mode = Window.MODE_WINDOWED
	await get_tree().create_timer(2.5).timeout
	var window := get_window()
	_say("%s, %s, window %dx%d, screen %s at %.0f Hz" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), window.size.x, window.size.y, str(DisplayServer.screen_get_size()), DisplayServer.screen_get_refresh_rate()])
	if OS.get_cmdline_user_args().has("highlights"):
		var passed := await _highlights()
		_say("highlights: %s" % ("passed" if passed else "FAILED"))
		_finish()
		return
	if OS.get_cmdline_user_args().has("parts"):
		await _parts(only)
		_finish()
		return
	if OS.get_cmdline_user_args().has("trail"):
		for index in Trail.STOPS.size():
			var stop: Dictionary = Trail.STOPS[index]
			if (only and not only.has(String(stop.id))) or not ResourceLoader.exists(stop.scene) or not ResourceLoader.exists(stop.rules):
				continue
			await _time(&"adventure", index, stop, seconds)
		_say("steps: " + (", ".join(main.steady.history) if main.steady.history else "none"))
		_finish()
		return
	for entry: Dictionary in Modes.ready_modes():
		var setup := MatchSetup.new()
		setup.mode = entry.id
		for place in setup.places().size():
			var here: Dictionary = setup.places()[place]
			# The ordinary arenas once, in the plain game; modes with their own arena once each.
			if entry.id != &"stand" and entry.arenas.is_empty() or not ResourceLoader.exists(here.scene) or only and not only.has(String(here.id)):
				continue
			await _time(entry.id, place, here, seconds)
	_say("steps: " + (", ".join(main.steady.history) if main.steady.history else "none"))
	_finish()


func _finish() -> void:
	var file := FileAccess.open("user://bench.txt", FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	main.close_game()


## Stops the fight and draws the same moment again and again, each time without one thing.
func _parts(only: PackedStringArray) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Settings.values.auto = false
	var view := get_viewport()
	for name in only if only else PackedStringArray(["ruins", "water"]):
		await _enter(&"stand", MatchSetup.level_named(StringName(name)))
		await get_tree().create_timer(3.0).timeout
		get_tree().paused = true
		main.hud.show()
		var world: Environment = main.game.arena.find_children("*", "WorldEnvironment", true, false)[0].environment
		var lights := main.game.arena.find_children("*", "Light3D", true, false)
		var all := func() -> void:
			Settings.apply_quality(view)
		var tries := {
			"everything": func() -> void: pass,
			"no fur": func() -> void: _bald(true),
			"no msaa": func() -> void: view.msaa_3d = Viewport.MSAA_DISABLED,
			"msaa 2x": func() -> void: view.msaa_3d = Viewport.MSAA_2X,
			"no ssao": func() -> void: world.ssao_enabled = false,
			"no volumetric fog": func() -> void: world.volumetric_fog_enabled = false,
			"no glow": func() -> void: world.glow_enabled = false,
			"no shadows": func() -> void:
				for light: Light3D in lights:
					light.shadow_enabled = false,
			"no fur, no msaa": func() -> void:
				_bald(true)
				view.msaa_3d = Viewport.MSAA_DISABLED,
			"no arena": func() -> void: main.game.arena.hide(),
			"no animals": func() -> void:
				for fighter in main.game.fighters:
					fighter.hide(),
			"no hud": func() -> void: main.hud.hide(),
			"detail 1": func() -> void: _detail(1, view),
			"detail 0": func() -> void: _detail(0, view),
			"3D at half": func() -> void: view.scaling_3d_scale *= 0.5,
		}
		var shadows := lights.map(func(light: Light3D) -> bool: return light.shadow_enabled)
		for what: String in tries:
			tries[what].call()
			await get_tree().create_timer(0.35, true, false, true).timeout
			_spans.clear()
			_timing = true
			await get_tree().create_timer(1.3, true, false, true).timeout
			_timing = false
			var total := 0.0
			for span in _spans:
				total += span
			_say("%-8s %-20s %5.1f ms   (3D %d lines)" % [name, what, total / _spans.size(), roundi(get_window().size.y * view.scaling_3d_scale)])
			_bald(false)
			main.game.arena.show()
			main.hud.show()
			for fighter in main.game.fighters:
				fighter.visible = not main.game.fallen.has(fighter)
			for index in lights.size():
				lights[index].shadow_enabled = shadows[index]
			Settings.values.quality = 2
			all.call()
		get_tree().paused = false
		main.go(&"home")
		while main.game != null or main.wipe.busy:
			await get_tree().process_frame


func _detail(level: int, view: Viewport) -> void:
	Settings.values.quality = level
	Settings.apply_quality(view)
	for fighter in main.game.fighters:
		fighter.skin._shells = AnimalSkin.SHELLS[level]


func _bald(yes: bool) -> void:
	AnimalSkin.bald = yes
	for fighter in main.game.fighters:
		fighter.skin._passes = -1
		fighter.skin._wear_fur(fighter.skin._shells)


func _time(mode: StringName, place: int, here: Dictionary, seconds: float) -> void:
	if _seed >= 0:
		seed(_seed)
	await _enter(mode, place)
	var built := _pipelines()
	if OS.get_cmdline_user_args().has("clouds") and main.game.clouds:
		main.game.mode.too_soon = 0.0
		for seat in [0, 2, 3, 4, 5]:
			main.game.fighters[seat].fall_out()
	_handing_out = OS.get_cmdline_user_args().has("toys")
	await get_tree().create_timer(2.0).timeout
	var storm := OS.get_cmdline_user_args().has("finale") and main.game.mode is CastleMode
	if storm:
		main.game.clock = 60.8
	_spans.clear()
	var counters: Node
	if OS.get_cmdline_user_args().has("counters"):
		counters = preload("res://front/app/bench_counters.gd").new()
		add_child(counters)
	var trip := main.game.mode as Expedition
	_timing = true
	if trip:
		# Only time live play. A fast team can reach the result screen
		# well before the requested interval ends.
		var until := Time.get_ticks_msec() + maxi(500, roundi(seconds*1000.))
		while not trip.settled and Time.get_ticks_msec()<until:
			await get_tree().process_frame
	else:
		await get_tree().create_timer(seconds).timeout
	_timing = false
	_handing_out = false
	if not _spans.is_empty():
		_report(here)
	if trip:
		_say("    %d crew, %d guards, %s. %.1f s played, %d falls. %s %s" % [
			trip.team.size(), trip.guards.size(), "Hard" if trip.hard else "Normal",
			trip.elapsed, trip.falls, trip.result if trip.settled else trip.job, trip.tally])
	if storm:
		var castle := main.game.mode as CastleMode
		_say("    final minute: %d alarm, %d floods, %d walls down, %d machines fired" % [castle.count("alarms"), castle.count("floods"), castle.count("crumbled") + castle.count("breaches"), castle.count("cannons") + castle.count("rams")])
	if counters:
		_say("    " + counters.frame_spacing())
		_say("    " + counters.report())
		counters.queue_free()
	if _stalls:
		var now := _pipelines()
		_say("    shaders built during the fight: %d ahead of time, %d while drawing" % [now[0] - built[0], now[1] - built[1]])
	if trip and trip.settled:
		var limit := Time.get_ticks_msec()+20000
		while not main.page is ChapterEnd and Time.get_ticks_msec()<limit:
			await get_tree().process_frame
	while main.wipe.busy:
		await get_tree().process_frame
	main.go(&"home")
	while main.game != null or main.wipe.busy:
		await get_tree().process_frame


## Shaders put together so far: before they were needed, and while the picture waited for them.
func _pipelines() -> Array[int]:
	return [
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
	]


## Check the release template itself, including the animation, JPEG and
## sound decoders. The temporary bench profile is set before Settings.read.
func _highlights() -> bool:
	if _seed >= 0:
		seed(_seed)
	await _enter(&"stand", 0, 1)
	var show := main._replay_show
	var stop_at := Time.get_ticks_msec() + 240000
	while main.place != Main.Place.PODIUM or main.wipe.busy:
		if Time.get_ticks_msec() >= stop_at:
			_say("No podium before the limit")
			return false
		await get_tree().process_frame
	var count := show.reel.clips.size()
	_say("replays %d, reel %d, candidates kept %d, slowest cut %.2f ms" % [show.shown, count, show.reel.kept, show.reel.peak_us * 0.001])
	if count == 0 or not main._ticket.visible:
		return false
	var standings := main.game.wins.duplicate()
	main.go(&"reel")
	while main.wipe.busy:
		await get_tree().process_frame
	var reel := main.page as ReelScreen
	if not reel:
		return false
	var begin := Time.get_ticks_msec()
	if count > 1:
		reel.press(&"prev", main.players.latest)
	reel.destination = ProjectSettings.globalize_path("user://bench-clips")
	reel.press(&"alt", main.players.latest)
	var movie := reel.movie
	if not movie:
		_say("Recording couldn't start. " + reel._status)
		return false
	while reel.movie:
		if Time.get_ticks_msec() - begin > 75000:
			reel.back(null)
			_say("No file before the video limit")
			return false
		await get_tree().process_frame
	if not movie.name or not FileAccess.file_exists(movie.name):
		_say("No video. " + movie.why)
		return false
	var file := FileAccess.open(movie.name, FileAccess.READ)
	_say("clip %s, %d frames %s, %d bytes, %d ms, %d frames queued" % [movie.name.get_file(), movie.frames, movie.size, file.get_length(), Time.get_ticks_msec() - begin, movie.peak_queue])
	file.close()
	reel.back(null)
	while main.wipe.busy:
		await get_tree().process_frame
	var good := main.game.wins == standings and main.place == Main.Place.PODIUM and is_equal_approx(Engine.time_scale, 1.0) and main._ticket.visible
	main.go(&"home")
	while main.game or main.wipe.busy:
		await get_tree().process_frame
	await get_tree().process_frame
	return good and main.place == Main.Place.MENU


func _enter(mode: StringName, place: int, wins := 9) -> void:
	var setup := MatchSetup.new()
	if mode == &"adventure":
		var crew: Array[int] = [0]
		if not OS.get_cmdline_user_args().has("solo"):
			crew.append(6)
		setup = Trail.setup(place, OS.get_cmdline_user_args().has("hard"), crew)
	else:
		setup.mode = mode
		setup.arena = place
		setup.people = [0, 1]
		setup.bots = [2, 3, 4, 5, 6, 7]
		setup.wins = wins
	for seat in setup.people.size():
		main.players.sit(seat, main.players.halves[seat])
	main.start_match(setup)
	while main.game == null or main.game.phase != Match.Phase.FIGHT:
		await get_tree().process_frame
	for seat in setup.people.size():
		main.game.drive_seat(seat, 1)


func _report(here: Dictionary) -> void:
	var sorted := Array(_spans)
	sorted.sort()
	var count := sorted.size()
	var total := 0.0
	for span: float in sorted:
		total += span
	var scale := get_viewport().scaling_3d_scale
	var card := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	for pane in Pane.now:
		card += RenderingServer.viewport_get_measured_render_time_gpu(pane.camera.get_viewport().get_viewport_rid())
	_say("%-24s %5.1f fps, middle %4.1f ms, slowest in 100 %5.1f ms, worst %5.1f ms, under 30 fps %4.1f%%, 3D at %d lines, detail %d, gpu %.1f ms, tick level %d" % [
		here.title, 1000.0 * count / maxf(total, 1.0), sorted[count / 2], sorted[int(count * 0.99)], sorted[-1],
		100.0 * sorted.filter(func(span: float) -> bool: return span > 33.4).size() / count,
		roundi(get_window().size.y * scale), Steady.detail(), card, Overload.level])


func _say(text: String) -> void:
	print("BENCH ", text)
	_lines.append(text)
