extends SceneTree
## Repeatable real-time chapter route. Both local seats use simulated pad
## events. No writes to fighter state. Run with --fixed-fps 60. Options after
## -- include chapter=0, seed=317, solo, hard, out=FOLDER and verbose.
## Add "reel movies" with a real GPU and out=FOLDER to save each clip.

var kit: RefCounted
var main: Node
var trip: Node
var pilots: Array[RefCounted] = []
var args := OS.get_cmdline_user_args()
var folder := ""
var chapter_id := ""
var stop := 0
var frames := 0
var snaps := 0
var last := ""
var changes := []
var marks := {}
var runs := {}
var folks: Array[int] = []
var _next := 0.0
var _log := 0.0
var _shot := ""
var _started := 0


func _initialize() -> void:
	_go.call_deferred()


func _option(key: String, fallback := "") -> String:
	for word in args:
		if word.begins_with(key + "="):
			return word.trim_prefix(key + "=")
	return fallback


func _go() -> void:
	stop = int(_option("chapter", "0"))
	folder = _option("out")
	if folder:
		DirAccess.make_dir_recursive_absolute(folder)
	var dice := int(_option("seed", "317"))
	var participants := 1 if "solo" in args else 2
	var hard := "hard" in args
	var style := _option("style", "full")
	kit = load("res://tests/front_kit.gd").new(self, "voyage_%s_%s_%d_%d" % [stop, style, dice, OS.get_process_id()])
	await kit.open_game()
	# Headless Godot otherwise gives each player a 32 x 64 portrait
	# pane. Keep that stress case, but default to the actual TV shape.
	if folder or ("measure" in args and "tiny" not in args):
		root.mode = Window.MODE_WINDOWED
		var w := int(_option("width", "1920"))
		root.size = Vector2i(w, int(_option("height", "1080")))
	main = kit.main
	Settings.lineup.camera = 1 if "shared" in args else 0
	if "subtitles" in args:
		Settings.values.subtitles = 2
		Settings.values.announcer = 0
		main.sound.mixer.apply()
	await kit.seconds(0.88)
	for i in participants:
		main.players.sit(i, main.players._pad(i))
		folks.append(int(_option("p%d" % (i + 1), "2" if not i else "3")))
	seed(dice)
	var trail: GDScript = load("res://adventure/trail.gd")
	# Set up the preceding chapters only. A direct level launch otherwise
	# cannot legitimately stamp a locked chapter in a new save.
	for preceding in stop + int(hard):
		var area: Dictionary = trail.STOPS[preceding]
		var example := 71 if area.get("hull", false) else int(area.seconds[0]) * 1000
		kit.check(not main.passport.stamp(preceding,false,1,0,example).is_empty(), "previous stamp %s" % preceding)
	var plan: RefCounted = trail.setup(stop, hard, folks)
	chapter_id = trail.STOPS[stop].id
	runs = {name = chapter_id, seed = dice, players = participants, hard = hard, style = style, defenders = plan.bots}
	if "dress" in args:
		for piece in trail.STOPS[clampi(stop - 1, 0, 4)].pieces:
			Closet.grant([piece])
			Closet.put(0, Wardrobe.PIECES[piece].slot, piece)
	var radio: RefCounted = load("res://tests/film/radio.gd").new()
	radio.listen(kit)
	main.start_match(plan)
	if not await kit.until(func() -> bool: return main.game != null and main.game.phase > 0):
		kit.check(false, "chapter opens")
		radio.close()
		await kit.finish()
		return
	trip = main.game.mode
	if not trip:
		kit.check(false, "chapter present")
		radio.close()
		await kit.finish()
		return
	var intro := 0
	while main.game.phase < 3 and intro < 720:
		intro += 1
		if intro in [34, 81, 156, 208]:
			await _snap("intro_%03d" % intro)
		await process_frame
	if main.game.phase != 3:
		kit.check(false, "arrived")
		radio.close()
		await kit.finish()
		return
	for animal: Node3D in trip.team:
		if "bots" in args or ("sub" in args and animal.seat == 1):
			main.game.hand_to_bot(animal.seat)
			continue
		var pilot: RefCounted = load("res://tests/drivers/" + chapter_id + ".gd").new()
		pilot.start(kit, animal, style)
		pilots.append(pilot)
	root.get_node("Bus").mode_moment.connect(_event)
	root.get_node("Bus").hit.connect(_hit)
	root.get_node("Bus").knocked_out.connect(func(who: Node, _by: Node, _s: float) -> void:
		var key := "team_ko" if who.team == 0 else "guard_ko"
		marks[key] = marks.get(key, 0) + 1)
	root.get_node("Bus").thrown.connect(func(who: Node, _item: Node, _p: float) -> void:
		var key := "team_throw" if who.team == 0 else "guard_throw"
		marks[key] = marks.get(key, 0) + 1
		_shot = key)
	if "verbose" in args and chapter_id == "bakery":
		trip.cake.spilled.connect(_spill)
		root.get_node("Bus").released.connect(_release)
	var limit := float(_option("seconds", "240"))
	var every := float(_option("every", "0.48"))
	var trace := _option("trace","").split(",",false)
	var was := false
	var watch: RefCounted
	if "measure" in args:
		watch = load("res://tests/film/seat_check.gd").new()
	var solver: RefCounted
	var called := ""
	if "limbs" in args:
		solver = load("res://tests/film/limb_check.gd").new()
		solver.open(main.game)
	_started = Time.get_ticks_msec()
	print("departure ", JSON.stringify(runs))
	while main.game.phase == 3 and not trip.settled and trip.elapsed < limit and frames < 30000:
		frames += 1
		if solver:
			solver.frame = frames
		for hand in pilots:
			hand.tick()
		if last != trip.job:
			last = trip.job
			changes.append([snappedf(trip.elapsed, 0.01), last, trip.tally])
			_shot = "task"
		if "verbose" in args and trip.elapsed >= _log:
			_log += float(_option("step", "0.8"))
			_print_state()
		if watch:
			var note: String = watch.tick(main,frames)
			if note:
				_shot = note
		if "record_splits" in args and main.split and not main.split.always:
			if main.split.amount > 0.0 and main.split.amount < 1.0:
				if frames % 4 == 0:
					_shot = "slide%02d" % int(main.split.amount * 100.)
			if was != main.split.is_split():
				was = main.split.is_split()
				_shot = "open" if was else "join"
		if trace.has(str(frames)):
			_shot = "sample"
		if "subtitles" in args and main.subtitles.visible and called != main.subtitles.words:
			called = main.subtitles.words
			_shot = "line_" + main.sound.announcer.said.back()
		if folder and (trip.elapsed >= _next or _shot) and snaps < 160:
			await _snap(_shot if _shot else "run")
			_shot = ""
			_next = trip.elapsed + every
		await process_frame
	var elapsed_ms := Time.get_ticks_msec() - _started
	if solver:
		solver.close()
		runs.solver = solver.report
	for pilot in pilots:
		pilot.stop()
	var details := []
	for pilot in pilots:
		details.append(pilot.summary())
	runs.merge({result = trip.result, cleared = trip.success, flags = trip.medal_bits,
			seconds = snappedf(trip.elapsed, 0.01), clock = snappedf(main.game.clock, 0.01),
			elapsed_real = elapsed_ms, falls = trip.falls, helpers = trip.revivals, pilots = details,
			marks = marks, phases = changes, frames = frames})
	if chapter_id == "bay":
		runs.ship = {hull=snappedf(trip.hull,.01),low=snappedf(trip.worst,.01),leaks=trip.leaks,
				hits=trip.impacts,shots=trip.shots,stops=trip.guns,parries=trip.parries,patches=trip.patches,
				both=trip.assisted,kos=trip.kos,tossed=trip.thrown,launched=trip.book.launched}
	if chapter_id == "factory":
		runs.floor = {lamps=trip.lights,stopped=trip.machines,stamped=trip.stamped,guards=trip.guard_stamps,
				crates=trip.crates,caught=trip.grabbed,saves=trip.rescued,escapes=trip.escapes,
				trips=trip.trips,skips=trip.skips,braces=trip.braces}
	if chapter_id=="throne":
		runs.reign = {act=trip.plan.act+1,remaining=trip.plan.stitches,hits=trip.plan.strikes,
				openings=trip.plan.openings,linked=trip.plan.pairings,returned=trip.plan.parries,
				candles=trip.candles.lit,restored=trip.candles.saved,
				torn=trip.plan.torn,rings=trip.hits.wave_hits,jumps=trip.hits.skipped,
				perfect=trip.hits.perfect,blocked=trip.hits.blocked,slapped=trip.hits.slapped,
				swept=trip.hits.swept,crushed=trip.hits.flattened,stars=trip.hits.hit_stars}
	if chapter_id=="globe":
		runs.snow = {act=trip.plan.act+1,left=trip.plan.grit,giants=trip.plan.giants,tally=trip.tally_of}
	if watch:
		runs.camera = watch.result
	print("VOYAGE ", JSON.stringify(runs))
	if folder:
		var log := FileAccess.open(folder.path_join("summary.json"), FileAccess.WRITE)
		log.store_string(JSON.stringify(runs, "  "))
		log.close()
		await _snap("end")
		if chapter_id=="throne" and "curtain" in args and trip.success:
			for n in 9:
				await kit.frames(15)
				await _snap("wave%d"%n)
	if ("podium" in args or "reel" in args) and trip.settled:
		if await kit.until(func() -> bool: return kit.page() == "chapter_end", 15.0):
			await kit.seconds(1.3)
			if trip.success and not pilots.is_empty():
				kit.check(main.passport.cleared(stop,hard) and not trip.report.is_empty(),"chapter result entered the passport")
			await _snap("podium")
			if "reel" in args:
				await _visit_reel()
		else:
			kit.check(false, "both players reached the results page")
	if "expect" in args:
		kit.check(trip.success, "mission accomplished with controllers")
	radio.close()
	await kit.finish()


func _event(id: StringName, _point: Vector3, _power: float) -> void:
	marks[id] = marks.get(id, 0) + 1
	if marks[id] <= 4:
		_shot = String(id)


func _hit(who: Node3D, by: Node3D, _move: StringName, _power: float, _at: Vector3, _dir: Vector3) -> void:
	var tag := "environment" if not by else "enemy_paws" if who.team == 0 else "hero_paws"
	marks[tag] = marks.get(tag, 0) + 1


func _spill() -> void:
	var contacts: PackedStringArray = []
	for body in trip.cake.get_colliding_bodies():
		contacts.append(body.name + "/" + body.get_class())
	print("spill ", snappedf(trip.elapsed, .01), " ", trip.cake.position, " touches ", contacts)


func _release(who: Node3D, item: Node3D) -> void:
	if item == trip.cake:
		print("release ", snappedf(trip.elapsed, .01), " P", who.seat + 1, " stamina ", snappedf(who.stamina, .01))


func _print_state() -> void:
	var words := "%5.1f %s " % [trip.elapsed, trip.tally]
	for hand in pilots:
		var who: Node3D = hand.who
		var p := who.global_position
		words += " [%s %.1f %.1f %.1f -> %.1f %.1f s%d] " % [hand.path, p.x, p.y, p.z, hand.aim.x, hand.aim.z, who.state]
	for who in trip.team:
		if main.game.bot_drives(who):
			words += " bot%d%s" % [who.seat, who.global_position.snapped(Vector3.ONE * .1)]
	if chapter_id == "bakery":
		var cake: Vector3 = trip.cake.position
		words += "cake %.1f %.1f %.1f" % [cake.x, cake.y, cake.z]
	if chapter_id == "bay":
		words += " leaks"
		for pump: Node3D in trip.bay.pumps:
			if pump.broken:
				words += " %d(%.1f)"%[pump.id,pump.work]
		for danger: RefCounted in trip.bay.attacks:
			if danger.incoming():
				words += " >%d:%.2f"%[danger.pump,danger.due]
		words += " KO %d. %d shots, %d scores, %d repairs."%[trip.kos,trip.shots,trip.guns,trip.patches]
	if chapter_id == "factory":
		for press: Node3D in trip.works.presses:
			words += " %s%d s%d(%.2f)"%[press.label,press.lamps,press.stroke,press.due]
		words += " wood %d hit %d lift %d" % [trip.crates,trip.stamped,trip.grabbed]
	if chapter_id == "throne":
		var m: RefCounted = trip.plan.cue
		words += " %s %.2f/%.2f aim(%.1f %.1f) gaps %d" % [m.Kind.keys()[m.kind],trip.plan.clock,
				m.due,m.goal.x,m.goal.z,trip.stage.court.gone]
	if chapter_id == "globe":
		var m: RefCounted = trip.plan.move
		words += " %s %.1f/%.1f act %d left %d balls" % [m.Kind.keys()[m.kind],trip.plan.clock,m.due,trip.plan.act+1,trip.plan.grit]
		for ball: Node3D in trip.stage.balls:
			if ball.state == ball.State.FREE:
				words += " %.2f(%.0f %.0f)%s" % [ball.radius,ball.position.x,ball.position.z,"*" if ball.hot > .0 else ""]
	if chapter_id == "express":
		for guard: Node3D in trip.guards:
			if trip.active(guard):
				words += " g%d(%.1f %.1f s%d)" % [guard.seat,guard.global_position.x,guard.global_position.z,guard.state]
	print(words)


func _snap(hint: String) -> void:
	if not folder:
		return
	await RenderingServer.frame_post_draw
	var suffix := "%03d_%04d_%s.jpg" % [snaps, frames, hint]
	root.get_texture().get_image().save_jpg(folder.path_join(suffix), 0.96)
	snaps += 1


func _visit_reel() -> void:
	var show: Node = main._replay_show
	var clips: Array = show.reel.clips
	kit.check(main._ticket.visible and clips.size()>0, "ticket for a full chapter")
	if not clips:
		return
	await kit.pad(JOY_BUTTON_Y)
	if not await kit.until(func() -> bool: return kit.page() == "reel" and not main.wipe.busy, 5.0):
		kit.check(false, "Y opens the chapter reel")
		return
	var marker := [0.04,.23,.39,.51,.68,.84,.965]
	for i in clips.size():
		var clip: Node = clips[i]
		var shot: RefCounted = clip.shot
		var play: RefCounted = clip.moment
		kit.check(show.cut == clip and not main.game.arena.can_process(), "replaying %s" % play.caption)
		var sounds: Array = show.cues.score.map(func(note: RefCounted) -> String: return note.family)
		if play.family in [&"adventure", &"broadside"] or play.move == &"last_train":
			kit.check(play.move in show.cues.CHAPTER and "punch_big" not in sounds, "custom soundtrack for %s" % play.move)
		if play.move == &"throne":
			kit.check(play.score_track == "music_last_stand" and sounds.has("royal_spin")
					and sounds.has("bobbin_small") and sounds.has("crown_drops"), "act III, from the last stitch to the crown")
		if "listen" in args:
			print("CUES ",play.move," ",play.score_track," ",sounds)
		var bad := 0
		var count := 0
		var stamp := 0
		var key_shot := false
		var impact_margin := Vector2.ZERO
		var shot_margin := Vector2.ZERO
		var in_flight := 0
		var trace_duet: bool = play.family == &"broadside"
		var royal_final: bool = play.move == &"throne"
		var wish: bool = play.move == &"wish_caught"
		var royal_hit: bool = royal_final or play.move in [&"heart_break", &"heart_together"]
		var last_frames := 0
		var on_stone := 0
		var early := .0
		var waking: bool = royal_final and not clip.tape.is_seen(play.victim,clip.begin)
		if royal_final:
			print("CURTAIN lead=",snappedf(play.at-clip.begin,.001)," after=",snappedf(clip.end-play.at,.001)," return=",waking)
			kit.check(clip.end-play.at>3.22 and play.at-clip.begin>.34, "last blow through the landing")
			if waking:
				kit.check(clip.shot.arrive>clip.begin and clip.shot.arrive<=play.at and
						clip.tape.is_seen(play.victim,clip.shot.arrive),"return cut begins on the player's first visible pose")
		while not show.ended and count < 470 and show.cut == clip:
			var view: Camera3D = show._camera
			var here: Vector3 = clip.tape.middle(play.victim, show._at)
			var cut_away: bool = royal_final and show._at>=play.at+.26
			if waking and show._at<clip.shot.arrive:
				on_stone += 1
				var gem: Vector3 = view.to_local(clip.stage.king.heart())
				early = maxf(early,Vector2(gem.x,gem.y).length()/maxf(.01,-gem.z))
			if cut_away:
				# The king is the subject as soon as the crown flies off.
				here = clip.stage.king.head.global_transform * Vector3(.0,.86,.33)
				last_frames += 1
				var hat: Vector3 = view.global_transform.affine_inverse()*clip.stage.king.crown.global_position
				var border := maxf(.01,-hat.z*tan(deg_to_rad(view.fov)*.5))
				shot_margin = shot_margin.max(Vector2(hat.x*9./16.,hat.y).abs()/border)
			var pos: Vector3 = view.global_transform.affine_inverse() * here
			if play.team<0 and (cut_away or clip.tape.is_seen(play.victim,show._at)):
				var aperture := -pos.z * tan(deg_to_rad(view.fov) * .5)
				if pos.z > -.23 or absf(pos.x)>aperture*16./9. or absf(pos.y)>aperture:
					bad += 1
					if "shots" in args:
						print("OUT ",i," ",count," t=",snappedf(show._at-play.at,.001)," eye=",view.global_position,
								" hero=",here," view=",pos," half=",snappedf(aperture,.001))
						if bad in [1,4,10,21]:
							await _snap("cropped%d_%d"%[i,bad])
			count += 1
			if (trace_duet or wish) and is_instance_valid(play.tracer) and play.tracer.visible:
				in_flight += 1
				var object: Vector3 = view.global_transform.affine_inverse()*play.tracer.global_position
				var size_on_film := maxf(.01,-object.z*tan(deg_to_rad(view.fov)*.5))
				shot_margin = shot_margin.max(Vector2(object.x*9./16.,object.y).abs()/size_on_film)
			if (trace_duet or wish or royal_hit) and not key_shot and show._at >= play.at:
				key_shot = true
				var point: Vector3 = view.global_transform.affine_inverse()*play.point
				var full := maxf(.01,-point.z * tan(deg_to_rad(view.fov)*.5))
				impact_margin = Vector2(point.x*9./16.,point.y)/full
				print("DUET ",i," ",play.move," ",play.caption," crop=",impact_margin,
						" distance=",snappedf(-point.z,.1)," tracked=",is_instance_valid(play.subject))
				kit.check(point.z<-.3 and absf(impact_margin.x)<.93 and absf(impact_margin.y)<.81,"save fits between the reel bars")
				if "contact" in args:
					await _snap("impact%d_%s"%[i,play.move])
			if trace_duet and "shots" in args and count%5==0:
				print("PURSUE ",i," ",count," t=",snappedf(show._at-play.at,.01)," hero=",here,
						" actor=",play.subject.global_position if is_instance_valid(play.subject) else play.point, " eye=",view.global_position)
			if stamp < marker.size() and show.fraction() >= marker[stamp]:
				stamp += 1
				await _snap("clip%d_%s_%d" % [i, play.move, stamp])
			await process_frame
		if waking:
			print("WAKE ",on_stone," angle=",snappedf(early,.001))
			kit.check(early<.19 and on_stone>1,"king's heart is the subject before the return")
		if royal_final:
			print("ENCORE ",last_frames," crown=",shot_margin)
			kit.check(last_frames>100 and shot_margin.x<.97 and shot_margin.y<.872,"crown fits the finale")
		if wish:
			kit.check(is_instance_valid(play.tracer), "found the returned wish")
		if (trace_duet or wish) and is_instance_valid(play.tracer):
			print("FLIGHT ",i," ",play.caption," seen=",in_flight," crop=",shot_margin)
			kit.check(in_flight>0 and shot_margin.x<.99 and shot_margin.y<.87,"whole return flight in the frame")
		print("PROJECTION ", i, " ", play.caption, " ", play.move, " w=", clip.merit, " time=", snappedf(play.at,.01),
				" clear=", snappedf(shot.clear,.01), " frames=", count, " off=", bad)
		kit.check(show.ended and show.cut == clip, "reached the tail of clip %d" % (1+i))
		if "movies" in args and folder:
			main.page.destination = folder.path_join("movies")
			await kit.pad(JOY_BUTTON_X)
			if not await kit.until(func() -> bool: return not main.page.movie, 80.):
				kit.check(false, "chapter movie did not finish")
				await kit.pad(JOY_BUTTON_B)
				return
			kit.check(show.cut == clip and main.page._positive and FileAccess.file_exists(clip.movie_path),
					"saved %s in %s" % [play.move,clip.movie_path])
		if i + 1 < clips.size():
			await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.pad(JOY_BUTTON_B)
	kit.check(await kit.until(func() -> bool: return kit.page()=="chapter_end" and not main.wipe.busy, 5.0),
			"B returns to the chapter results")
	kit.check(main.page.trip==trip and not main.game.visible and Engine.time_scale==1.0,"no leaked time or scenery")
