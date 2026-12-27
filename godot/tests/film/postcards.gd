extends SceneTree
## One unbroken holiday. Start on Home, play with sticks and buttons, earn
## every stamp through the same results page as a person and read the
## same household back from disk. No warps, fixture scores or direct starts.
## -- [solo] [shared] [hard] [seed=317] [attempts=4] [out=...] [reel]

const STYLES := ["stars","stars","watch","charge","read"]
var args := OS.get_cmdline_user_args()
var kit: RefCounted
var main: Node
var solo := false
var folder := ""
var count := 0
var retries := 0
var plays := 0
var record: Array = []
var snaps := 0
var limit := 4
var leg := 0
var advanced := false
var _seen: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _option(key: String, fallback: String) -> String:
	for arg in args:
		if arg.begins_with(key+"="):
			return arg.trim_prefix(key+"=")
	return fallback


func _run() -> void:
	solo = "solo" in args
	count = 1 if solo else 2
	folder = _option("out","")
	if folder:
		DirAccess.make_dir_recursive_absolute(folder)
	limit = clampi(int(_option("attempts","4")),1,12)
	kit = load("res://tests/front_kit.gd").new(self,"postcards_%s_%s"%[OS.get_process_id(),Time.get_ticks_usec()])
	await kit.open_game()
	seed(int(_option("seed","317")))
	await _open()
	kit.check(main.passport.clears()==0 and main.passport.stars()==0,"blank test passport")
	if await _crew(0):
		await _tour()
	print("POSTCARDS ",JSON.stringify({people=count,retries=retries,rounds=plays,route=record,normal=main.passport.clears(),
			hard=main.passport.clears(true),stars=main.passport.stars(),joint=main.honours.joint,results=main.honours.together}))
	await kit.finish()


func _open() -> void:
	main = kit.main
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(_option("width","1920")),int(_option("height","1080")))
	await kit.frames(60)
	await _photo("home")


func _photo(label: String) -> void:
	if not folder:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder.path_join("%03d_%d_%s.jpg"%[snaps,leg,label]),.952)
	snaps += 1


func _at(page: String, after := 28) -> bool:
	var ok: bool = await kit.until(func()->bool: return kit.page()==page and not main.wipe.busy,13.)
	kit.check(ok,"at "+page+" from the pad")
	if ok:
		await kit.frames(after)
	else:
		print("Expected ",page," saw ",kit.page())
	return ok


func _crew(stop: int) -> bool:
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_A)
	if not await _at("lineup",52):
		return false
	if not solo:
		await kit.pad(JOY_BUTTON_A,1)
		await kit.pad(JOY_BUTTON_A,1)
	await kit.pad(JOY_BUTTON_A)
	kit.check(main.page.everyone_ready(),"crew ready")
	await kit.frames(19)
	await _photo("ready")
	await kit.pad(JOY_BUTTON_A)
	if not await _at("chart"):
		return false
	kit.check(main.page.crew.size()==count and main.page.chapter==stop,"continue on the right chapter")
	if Settings.lineup.camera != int("shared" in args):
		await kit.pad(JOY_BUTTON_Y)
	kit.check(Settings.lineup.camera==int("shared" in args),"requested camera on chart")
	return true


func _tour() -> void:
	for lap in 2 if "hard" in args else 1:
		advanced = lap==1
		for i in 5:
			leg = i
			if kit.page()!="chart":
				kit.check(false,"no chart before %d"%i)
				return
			if advanced:
				if i==0:
					await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
				if not main.page.hard:
					await kit.pad(JOY_BUTTON_X)
				await kit.frames(20)
			kit.check(main.page.chapter==i and main.page.hard==advanced and not main.page._go.disabled,"correct departure card")
			await _photo("chart")
			var cleared := false
			for attempt in limit:
				if attempt>0:
					retries+=1
				if not await _travel(attempt):
					return
				if main.page.trip.success:
					cleared = true
					break
				kit.check(not main.passport.cleared(i,advanced),"failed attempt didn't earn the stamp")
			kit.check(cleared,"earned chapter %d within %d attempts"%[i,limit])
			if not cleared or not await _keep():
				return
			if i==4:
				await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,count-1)
				await kit.frames(126)
				await _photo("wish")
				kit.check(main.stage.feast and main.stage.feast.wishes==1,"wish accepted on a live win")
			await kit.pad(JOY_BUTTON_A)
			if not await _at("chart",35):
				return
			kit.check(main.game==null and main.stage.feast==null and main.page.crew.size()==count,"free the scene and keep the crew")
			kit.check(_seen.all(func(ref: WeakRef)->bool: return ref.get_ref()==null),"no prior arena or actor held by the chart")
			if advanced and i<4 and main.page.chapter==i:
				await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
				await kit.frames(26)
			if i==4 and advanced:
				kit.check(main.passport.clears(true)==5,"all Hard chapters banked")
		if not await _reload():
			return
		if not advanced and "hard" in args:
			if not await _crew(4):
				return


func _travel(attempt: int) -> bool:
	plays+=1
	print("Depart ",leg," hard ",advanced," attempt ",attempt+1)
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func()->bool: return main.game!=null and main.game.phase==3 and not main.wipe.busy,16.):
		kit.check(false,"start the next chapter from "+kit.page())
		return false
	var trip: Node = main.game.mode
	kit.check(trip.chapter==leg and trip.hard==advanced and trip.team.size()==count,"right arena, team and difficulty")
	# The entrance animates a second drop-in. An animal counted
	# out before this drop could be visible but unable to play.
	if not main.game.fallen.is_empty() or not trip.team.all(trip.active):
		kit.check(false,"active crew and opponents at chapter start")
		return false
	_seen.append(weakref(main.game.arena))
	for fighter in trip.team:
		_seen.append(weakref(fighter))
	var id: String = trip.stop.id
	var drivers: Array[RefCounted] = []
	var style := _option(id,STYLES[leg])
	for fighter in trip.team:
		var pilot: RefCounted = load("res://tests/drivers/"+id+".gd").new()
		pilot.start(kit,fighter,style)
		drivers.append(pilot)
	var watch: RefCounted = load("res://tests/film/seat_check.gd").new()
	var frames := 0
	var shots := [1.37,7.54,16.36,25.09,35.78,50.02,72.19,95.32]
	while main.game.phase==3 and not trip.settled and frames<14000:
		for pilot in drivers:
			pilot.tick()
		frames += 1
		var note: String = watch.tick(main,frames)
		if folder and note:
			await _photo(id+"_"+note)
		elif shots and trip.elapsed>=shots[0]:
			shots.pop_front()
			await _photo(id+"_play")
		await process_frame
	for pilot in drivers:
		pilot.stop()
	if not await _at("chapter_end",83):
		return false
	await _photo(id+"_won" if trip.success else id+"_retry")
	var row := {id=id,players=count,style=style,attempt=attempt+1,hard=advanced,won=trip.success,flags=trip.medal_bits,
			result=trip.result,value=trip.value,falls=trip.falls,seconds=snappedf(trip.elapsed,.01),clips=main._replay_show.reel.clips.size(),
			stars=main.passport.stars(),views=watch.result.views,lost=watch.result.offscreen,blind=watch.result.blind,summary=main.honours.together,objects=Performance.get_monitor(Performance.OBJECT_COUNT)}
	print("LAND ",JSON.stringify(row))
	record.append(row)
	return true


func _keep() -> bool:
	var end: Control = main.page
	var trip: Node = end.trip
	kit.check(main.passport.cleared(leg,advanced) and main.passport.best(leg,advanced,count)==trip.value,
			"earned record is visible on the right page")
	kit.check(main.passport.cleared(leg) and main.passport.unlocked(leg,true),"winning unlocks Hard")
	kit.check(main.honours.together==(0 if solo else plays),"each team attempt counted once")
	if not advanced:
		kit.check(end._gift and end._owned,"outfit earned on the first clear")
		for i in count:
			await kit.pad(JOY_BUTTON_X,i)
			kit.check(end._wearing[i] and main.stage._podium[i].skin.outfit==Closet.outfit(i),"wear P%d's reward"%(i+1))
		await kit.frames(32)
		await _photo("worn")
	if "reel" in args:
		if not main._ticket.visible:
			kit.check(false,"blooper reel on a clear")
			return false
		await kit.pad(JOY_BUTTON_Y)
		if not await _at("reel",35):
			return false
		await kit.pad(JOY_BUTTON_A)
		await _photo("film")
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
		await kit.frames(37)
		await kit.pad(JOY_BUTTON_B)
		if not await _at("chapter_end"):
			return false
		kit.check(main.page.trip==trip and main.honours.together==(0 if solo else plays),"one team record after the film")
	return true


func _reload() -> bool:
	var pages: Array = main.passport.pages.duplicate(true)
	var clothes: Array = Settings.wardrobe.worn.duplicate(true)
	var cups: Dictionary = main.honours.best.duplicate(true)
	await kit.close_game()
	await kit.resume_game()
	await _open()
	kit.check(main.passport.pages==pages,"chapter flags, stars and records survived re-launch")
	kit.check(Settings.wardrobe.worn==clothes and Closet.adventures_left()==0,"all ten pieces and current outfits reloaded")
	kit.check(main.honours.best==cups and main.honours.best.get("adventure",0)==5,"the adventure trophy survived re-launch")
	kit.check(main.honours.together==(0 if solo else plays) and main.honours.recent.is_empty(),"no false rivalry score")
	await _photo("reloaded")
	return kit.page()=="home"
