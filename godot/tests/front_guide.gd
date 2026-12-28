extends SceneTree
## Exercise the guide through the same inputs as the rest of the menus.
## Optional out=dir saves the whole book, including frames over a paused match.

var out := ""
var width := 1920
var kit: RefCounted
var main: Node
var book: Node
var film: VideoStreamPlayer
var chapters: RefCounted
var keys := false
var brief := false
var all_shots := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.trim_prefix("out=")
		if arg.begins_with("width="): width = int(arg.trim_prefix("width="))
		if arg=="keys": keys=true
		if arg=="brief": brief=true
		if arg=="all": all_shots=true
	_run.call_deferred()


func _run() -> void:
	kit=load("res://tests/front_kit.gd").new(self,"handbook")
	await kit.open_game()
	if out:
		DirAccess.make_dir_recursive_absolute(out)
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(width,1080)
	main=kit.main
	chapters=main.passport
	await kit.frames(39)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_A)
	if kit.page()!="guide":
		kit.check(false,"could not open the book")
		await kit.finish()
		return
	book=main.page
	film=book.film
	kit.check(book.tab==0 and not film.stream,"control sheet opens without a decoder")
	await kit.frames(23)
	await _photo("00_buttons")
	await kit.key(KEY_W)
	await _photo("01_left")
	await kit.key(KEY_DOWN)
	await _photo("02_right")
	await _movies()
	await _entries()
	await _travel()
	if not brief:
		await _pause()
		await _adventure()
	await kit.finish()


func _movies() -> void:
	await kit.key(KEY_P)
	kit.check(book.tab==1 and book.lesson()==0,"P turns the page")
	await kit.frames(20)
	kit.check(film.visible and film.stream and film.is_playing(),"lesson player starts")
	if not film.stream:return
	await _photo("10_jab")
	await kit.pad(JOY_BUTTON_A)
	var frame: int=film.frame()
	await kit.frames(17)
	kit.check(film.paused and film.frame()==frame,"A pauses only the lesson")
	await _photo("11_paused")
	await _click(Vector2(985,598))
	kit.check(not film.paused,"clicking the film resumes it")
	var advanced := true
	var loaded := true
	for i in 6:
		if i>0:
			if keys:await kit.key(KEY_DOWN)
			else:await kit.pad(JOY_BUTTON_DPAD_DOWN)
		var before: int=film.frame()
		await kit.frames(17)
		advanced = advanced and film.frame()>before
		loaded = loaded and book.lesson()==i and film.index==i and film.spans().size()>0 and film.mark()>0 and film.mark()<film.length_frames()
		if out:
			var wanted: int=film.spans()[-1][1]+2
			await kit.until(func()->bool:return film.frame()>=wanted,5.5)
			print("MOVIE ",i," beat ",film.frame()," / ",film.length_frames())
			await _photo("12_move%d"%i)
			if all_shots:
				await kit.frames(18)
				await _photo("14_land%d"%i)
	kit.check(advanced and loaded,"all six real clips advance, synchronized with their buttons")
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	kit.check(book.lesson()==6 and not film.visible and not film.stream,"free sparring lets go of the last clip")
	await _photo("15_free")
	await kit.pad(JOY_BUTTON_DPAD_UP)
	await kit.pad(JOY_BUTTON_X)
	await kit.until(func()->bool:return kit.page()=="practice" and not main.wipe.busy)
	kit.check(kit.page()=="practice" and main.page.choice==5 and not film.stream,"X opens the same move for practice")
	await _photo("16_practice")
	await kit.pad(JOY_BUTTON_B)
	await kit.until(func()->bool:return kit.page()=="guide" and not main.wipe.busy)
	kit.check(book.lesson()==5 and film.stream!=null,"the book returns to that lesson")


func _entries() -> void:
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	kit.check(book.tab==2 and not film.stream,"a shoulder changes page and stops the projector")
	for i in 7:
		if keys and i:await kit.key(KEY_DOWN)
		elif i:await kit.pad(JOY_BUTTON_DPAD_DOWN)
		kit.check(book.topics[2]==i,"game %d selected"%i)
		if out: await kit.frames(17)
		await _photo("20_game%d"%i)
	await _click(Vector2(1641,170))
	kit.check(book.tab==4,"click a tab")
	var rules=load("res://front/ui/guide/handbook.gd")
	kit.check(rules.topic_count(4,chapters)==8,"party keepsake is a surprise")
	for i in 8:
		if i:
			if keys:await kit.key(KEY_S)
			else:await kit.pad(JOY_BUTTON_DPAD_DOWN)
		if out:await kit.frames(14)
		await _photo("40_item%d"%i)
	await _click(Vector2(324,311))
	kit.check(book.topics[4]==0,"pointer changes topic")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	kit.check(book.tab==0,"wrap to controls")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	kit.check(book.tab==4,"wrap backwards")


func _travel() -> void:
	await kit.key(KEY_Q)
	kit.check(book.tab==3,"Q opens Adventure from Extras")
	await _photo("30_map")
	for i in 6:
		await kit.key(KEY_S)
		if out:await kit.frames(16)
		await _photo("31_trip%d"%i)
		kit.check(book.can_see_stars()==(i==0),"locked chapters keep their goals hidden")
	# Only this isolated household sees the inside of the surprise.
	for i in 6:
		chapters.pages[i].rank=1
		chapters.pages[i].stars=5
		book.select(3,i+1)
		await kit.frames(17 if out else 2)
		await _photo("32_win%d"%i)
		await kit.key(KEY_SPACE)
		kit.check(book.show_stars and book.tab==3,"chapter star sheet")
		await _photo("33_stars%d"%i)
		await kit.key(KEY_SPACE)
	book.select(4,8)
	kit.check(book.topics[4]==8,"photos have their own guide once unlocked")
	await kit.frames(20)
	await _photo("43_photos")
	await kit.key(KEY_ESCAPE)
	kit.check(kit.page()=="home" and not film.stream,"Esc closes the book and playback")


func _pause() -> void:
	if not await kit.fight([0,1],[2,3,4,5],{mode=&"castle", wins=2}):
		kit.check(false,"castle match")
		return
	await kit.pad(JOY_BUTTON_START)
	await kit.frames(18)
	var menu: Node=main.page
	var played: float=main.game.mode.played
	await kit.pad(JOY_BUTTON_X,1)
	kit.check(kit.page()=="pause","a stray punch from the other station cannot open the guide")
	await kit.pad(JOY_BUTTON_Y)
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	kit.check(menu.plan_open and menu.at==1,"map and nondefault choice")
	await _photo("50_plan")
	await kit.pad(JOY_BUTTON_X)
	kit.check(kit.page()=="guide" and book.tab==2 and book.topics[2]==4,"pause opens the live mode’s instructions")
	await kit.frames(25)
	await _photo("51_help")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	await kit.frames(53)
	kit.check(paused and film.frame()>2 and is_equal_approx(main.game.mode.played,played),"only the film advances")
	await _photo("52_pause_film")
	await kit.pad(JOY_BUTTON_X)
	kit.check(paused and kit.page()=="guide" and main.game,"X cannot replace an active match with a lesson")
	await _click(Vector2(1556,64))
	kit.check(kit.page()=="pause" and menu.plan_open and menu.at==1 and not film.stream,"the same side of the pause card is restored")
	await kit.frames(34)
	await _click(menu._book().get_center()-(menu.size-Vector2(1920,1080))*.5)
	kit.check(kit.page()=="guide","pause link is clickable")
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_B)
	kit.check(kit.page()=="" and not paused,"return to the live match")


func _adventure() -> void:
	main.go(&"home")
	await kit.until(func()->bool:return kit.page()=="home" and not main.wipe.busy)
	main.players.sit(0,main.players._pad(0))
	main.players.sit(1,main.players._pad(1))
	var trip=load("res://adventure/trail.gd")
	main.start_match(trip.setup(2,true,[1,8] as Array[int]))
	if not await kit.until(func()->bool:return main.game!=null and main.game.phase==3):
		kit.check(false,"start co-op trip")
		return
	await kit.pad(JOY_BUTTON_START,1)
	await kit.frames(28)
	var menu: Node=main.page
	await kit.pad(JOY_BUTTON_Y,1)
	await kit.pad(JOY_BUTTON_X,1)
	await kit.frames(22)
	kit.check(book.visible and book.tab==3 and book.topics[3]==3 and not book.show_stars,"player two opens the chapter being played")
	await _photo("53_pause_bay")
	await kit.pad(JOY_BUTTON_A,1)
	kit.check(book.show_stars,"see carried stars over the live chapter")
	await _photo("54_pause_stars")
	await kit.pad(JOY_BUTTON_B,1)
	kit.check(kit.page()=="pause" and not menu.plan_open and menu.stops[4].text=="Chapter map","the controls side of the map comes back")
	await _photo("55_controls_bay")
	await kit.pad(JOY_BUTTON_B,1)
	kit.check(not paused and not main.page and main.game.mode.chapter==2,"crew can keep playing")


func _click(point: Vector2) -> void:
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		click.position=root.get_final_transform()*(point+(book.size-Vector2(1920,1080))*.5)
		click.global_position=click.position
		Input.parse_input_event(click)
		await kit.frames(3)


func _photo(label: String) -> void:
	if not out:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(label+".jpg"),.958)
