extends SceneTree
## Use the actual face buttons, triggers and stick to pass each lesson.
## Check the entry and exit at the household boundary, including an escape
## from a live hold. Optional out=DIR records the TV at the key beats.

var kit: RefCounted
var main: Node
var screen: Node
var course: Node
var room: Node
var out := ""
var width := 1920
var count := 0
var verbose := false
var was := ""
var log_to := 0
var only := -1


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="): out = word.trim_prefix("out=")
		if word.begins_with("width="): width = int(word.trim_prefix("width="))
		if word.begins_with("only="): only = int(word.trim_prefix("only="))
	verbose = "verbose" in OS.get_cmdline_user_args()
	_test.call_deferred()


func _test() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"practice")
	await kit.open_game()
	if out:
		DirAccess.make_dir_recursive_absolute(out)
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(width,1080)
	main = kit.main
	var fighters: GDScript = load("res://fighter/fighter.gd")
	var journal := _records()
	await kit.frames(23)
	main.go(&"guide")
	await kit.frames(24)
	await kit.pad(JOY_BUTTON_X)
	if not await kit.until(func()->bool: return kit.page()=="practice" and not main.wipe.busy):
		kit.check(false,"could not open practice")
		await kit.finish()
		return
	screen = main.page
	room = screen.room
	course = screen.drill
	kit.check(main.game==null and fighters.all.size()==2,"two real fighters and no match")
	if verbose:
		var bus := root.get_node("Bus")
		bus.hit.connect(func(f: Node,by: Node,move: StringName,power:float,_a:Vector3,_b:Vector3)->void:print("HIT ",Engine.get_process_frames()," ", f.seat," <- ",by.seat if by else -1," ",move," ",power))
		bus.swung.connect(func(f: Node,move: StringName)->void: print("swing ",Engine.get_process_frames()," ",f.seat," ",move," combo ",f.strikes.combo))
		bus.blocked.connect(func(f: Node,_b:Node,_p:float,_a:Vector3,perfect:bool)->void:print("BLOCK ",Engine.get_process_frames()," ",f.seat," perfect ",perfect))
		bus.grabbed.connect(func(f: Node,_t:Node)->void: print("GRIP ",Engine.get_process_frames()," ",f.seat))
		bus.charging.connect(func(f:Node,full:bool)->void:print("WIND ",Engine.get_process_frames()," ",f.seat," ",full))
		process_frame.connect(_stamp)
	await kit.frames(12)
	await _snap("picks")
	for i in 6:
		if only>=0 and only!=i: continue
		await _choose(i)
		log_to = Engine.get_process_frames()+172
		await kit.pad(JOY_BUTTON_A)
		kit.check(screen.stage==1 and not course.you.attack(),"Start never also kicks")
		print("trying ",i," from ",Engine.get_process_frames())
		await kit.frames(8)
		match i:
			0:
				await kit.pad(JOY_BUTTON_X,0,3)
				await kit.pad(JOY_BUTTON_X,0,3)
				await kit.frames(7)
				await _snap("both")
			1:
				kit.pad_state(JOY_BUTTON_X,true)
				await kit.frames(65)
				await _snap("power")
				kit.pad_state(JOY_BUTTON_X,false)
				await kit.frames(16)
				await _snap("heavy")
			2:
				kit.axis(JOY_AXIS_TRIGGER_LEFT,1.)
				kit.axis(JOY_AXIS_LEFT_X,1.)
				await kit.frames(12)
				await kit.pad(JOY_BUTTON_A)
				kit.axis(JOY_AXIS_TRIGGER_LEFT,.0)
				kit.axis(JOY_AXIS_LEFT_X,.0)
				await _snap("flying")
			3:
				kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
				await kit.frames(47)
				await _snap("lift")
				await kit.pad(JOY_BUTTON_X)
				kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
				await _snap("throw")
			4:
				if await kit.until(func()->bool:return course.you.grip.can_break(),1.9):
					await _snap("escape")
					await kit.frames(4)
					await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
			5:
				if await kit.until(func()->bool:return course.pal.charge()>=1.,2.6):
					await kit.frames(12)
					await _snap("brace")
					await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
		await kit.until(func()->bool:return screen.stage!=1,1.26)
		kit.check(screen.stage==3 and (screen.earned & (1<<i))!=0,"earned patch %d   %s"%[i+1,screen.note])
		await kit.frames(97)
		await _snap("result%d"%i)
	if only<0:
		kit.check(screen.earned==63,"all six earned by play")
	await _choose(6)
	await kit.pad(JOY_BUTTON_A)
	await kit.pad(JOY_BUTTON_A,1)
	kit.check(screen.pair() and main.players.count()==2,"a second pad joins the open round")
	await kit.frames(10)
	await _snap("friends")
	await kit.pad(JOY_BUTTON_B,1)
	kit.check(course.pal.attack()==&"headbutt" and screen.stage==1,"B is still a headbutt")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER,1)
	kit.check(screen.pair() and screen.stage==1,"player two can reset the ring")
	await kit.pad(JOY_BUTTON_START,1)
	kit.check(screen.stage==0 and main.players.count()==0,"Menu brings both back to the lesson list")
	await kit.key(KEY_I)
	await kit.key(KEY_SPACE)
	kit.check(screen.pair() and main.players.seats[0]==main.players.halves[1],"the right and left keys can spar")
	await _snap("keys")
	await kit.key(KEY_ESCAPE)
	await _choose(3)
	await kit.pad(JOY_BUTTON_A)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	await kit.frames(32)
	kit.check(course.you.holding()==course.pal,"last live hold")
	await kit.pad(JOY_BUTTON_START)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
	await kit.pad(JOY_BUTTON_B)
	await kit.until(func()->bool:return kit.page()=="guide" and not main.wipe.busy)
	kit.check(fighters.all.is_empty() and not main.players.count() and not is_instance_valid(room),"no bodies or seats left behind")
	kit.check(_records()==journal,"sticker count, medals and rivalry untouched")
	await kit.pad(JOY_BUTTON_B)
	await kit.frames(32)
	kit.check(kit.page()=="home" and main.stage.camera.current,"return to the live show")
	await kit.finish()


func _records() -> String:
	var tally: RefCounted = main.honours
	return str([main.book.count(),tally.recent,tally.p1,tally.p2,tally.joint,tally.together,tally.best,main.passport.pages])


func _choose(i: int) -> void:
	if screen.stage!=0: await kit.pad(JOY_BUTTON_START)
	for _i in 8:
		if screen.choice==i: break
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.frames(5)


func _stamp() -> void:
	if not is_instance_valid(course) or Engine.get_process_frames()>log_to:
		return
	var f := Engine.get_process_frames()
	var a: Node = course.you
	var b: Node = course.pal
	var line := str([a.attack(),a.state,b.attack(),b.state,course.cue(),screen.stage])
	if line!=was or f%15==0:
		print("STEP ",f," %.3f "%course.elapsed,line," | ",a.center().snapped(Vector3.ONE*.01)," to ",b.center().snapped(Vector3.ONE*.01)," ",screen.note)
	was = line


func _snap(name_: String) -> void:
	if not out:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("%02d_%s.jpg"%[count,name_]),.966)
	count+=1
