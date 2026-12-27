extends SceneTree
## Drill failure paths use the same input events as ordinary play.
## Confirm it is also safe to leave via Menu, a disconnect or focus loss.

var kit: RefCounted
var main: Node
var screen: Node
var course: Node
var out := ""
var n := 0
var _size := 1920


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.trim_prefix("out=")
		if arg.begins_with("width="): _size = int(arg.trim_prefix("width="))
	_go.call_deferred()


func _go() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "practice_edges")
	await kit.open_game()
	main = kit.main
	if out:
		DirAccess.make_dir_recursive_absolute(out)
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(_size,1080)
	await kit.frames(31)
	main.go(&"guide")
	await kit.frames(26)
	await kit.key(KEY_J)
	if not await kit.until(func() -> bool: return kit.page()=="practice" and not main.wipe.busy):
		kit.check(false,"enter the practice page from right keys")
		await kit.finish()
		return
	screen = main.page
	course = screen.drill
	await kit.frames(16)
	await _pointer()
	await _misses()
	await _carry()
	await _pause()
	await kit.finish()


func _pointer() -> void:
	var c: float = screen.size.x*.5
	await _click(Vector2(c+256,77))
	kit.check(screen.choice==1,"title arrow works")
	await _click(Vector2(c-256,77))
	kit.check(screen.choice==0,"both arrows")
	await _button(&"next")
	kit.check(screen.choice==1,"lower arrow is also clickable")
	await _button(&"ok")
	kit.check(screen.stage==1 and main.players.seats[0]==main.players.halves[0],"mouse starts left keys")
	await kit.key(KEY_F)
	await _retry("Hold through","a jab needs more time")
	await _button(&"prev")
	kit.check(screen.stage==1 and course.elapsed<.15,"click reset while the note is visible")
	await kit.key(KEY_F,47)
	await _retry("sparkle","a partial haymaker needs the flash")
	await _button(&"pause")
	kit.check(screen.stage==0 and main.players.count()==0,"the same pointer can back out")


func _misses() -> void:
	await _choose(3)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	await kit.frames(10)
	await kit.pad(JOY_BUTTON_X)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
	await _retry("","early punch never strands the lesson")
	await kit.pad(JOY_BUTTON_LEFT_SHOULDER)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	await kit.frames(56)
	kit.check(course.you.holding()==course.pal and course.you.grip.is_overhead(),"a normal lift after the miss")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
	await _retry("holding grab","a drop without a throw")
	await kit.until(func()->bool:return screen.stage==1,2.3)
	kit.check(screen.stage==1 and not course.you.holding(),"automatic return to start")
	await _choose(5)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,true)
	await _retry("later","a regular block is different")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,false)
	await _choose(4)
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,true)
	await _retry("lift","holding guard through the grab")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER,false)
	await _choose(0)
	await kit.pad(JOY_BUTTON_X)
	await _retry("twice","a single tap will not pass")
	await _choose(2)
	await kit.pad(JOY_BUTTON_A)
	await _retry("Run first","standing kick never earns a patch")
	kit.check(screen.earned==0,"no reward from missed moves")


func _carry() -> void:
	await _choose(2)
	kit.axis(JOY_AXIS_LEFT_X,1.)
	kit.axis(JOY_AXIS_TRIGGER_LEFT,1.)
	await kit.frames(16)
	await kit.pad(JOY_BUTTON_A)
	await kit.frames(130)
	kit.check(screen.stage==3 and screen.choice==2,"lingering on the stick does not flip a result")
	kit.check(screen._salute and course.you.visible and course.pal.visible,"both friends return to celebrate")
	await _snap("win")
	kit.axis(JOY_AXIS_TRIGGER_LEFT,.0)
	kit.axis(JOY_AXIS_LEFT_X,.0)
	await kit.frames(4)
	await kit.pad(JOY_BUTTON_A)
	kit.check(screen.stage==1 and screen.choice==3 and not course.you.attack(),"continue starts throw without a kick")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	await kit.frames(48)
	kit.check(course.you.holding()==course.pal,"real grip before focus loss")
	main._away = true
	await kit.frames(4)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
	kit.check(screen.stage==0 and not course.pal.held_by() and main.players.count()==0,"focus loss releases both players")
	await _choose(6)
	await kit.pad(JOY_BUTTON_A,1)
	Input.joy_connection_changed.emit(1,false)
	await kit.frames(5)
	kit.check(screen.stage==0 and screen.note.contains("disconnected") and main.players.count()==0,"a lost partner pauses the drill")
	await _snap("disconnect")
	Input.joy_connection_changed.emit(1,true)
	await kit.pad(JOY_BUTTON_A,1)
	await kit.pad(JOY_BUTTON_A,0)
	kit.check(screen.pair() and main.players.seats[0].index==1,"reconnected pad can lead")
	await kit.pad(JOY_BUTTON_START,1)
	await kit.pad(JOY_BUTTON_B)
	await kit.until(func()->bool:return kit.page()=="guide" and not main.wipe.busy)
	await kit.key(KEY_ESCAPE)
	await kit.frames(30)


func _pause() -> void:
	var fighters: GDScript = load("res://fighter/fighter.gd")
	kit.check(kit.page()=="home" and fighters.all.is_empty(),"back with no ring bodies")
	if not await kit.fight([4,7],[1,9]):
		kit.check(false,"a regular game can follow practice")
		return
	main.pause()
	await kit.frames(7)
	main.go(&"guide")
	await kit.frames(19)
	await kit.pad(JOY_BUTTON_X)
	main.go(&"practice")
	await kit.frames(36)
	kit.check(kit.page()=="guide" and paused and main.game and fighters.all.size()==4,"no ring over a live match")
	await kit.pad(JOY_BUTTON_B)
	kit.check(kit.page()=="pause" and paused,"return to pause")
	await kit.pad(JOY_BUTTON_A)
	kit.check(not paused and not kit.page(),"the same two players can resume")
	main.go(&"home")
	await kit.until(func()->bool:return kit.page()=="home" and not main.wipe.busy)
	main.go(&"guide")
	await kit.frames(25)
	await kit.pad(JOY_BUTTON_X)
	await kit.until(func()->bool:return kit.page()=="practice" and not main.wipe.busy)
	kit.check(screen.earned==4 and fighters.all.size()==2 and not main.game,"one session patch survives leaving the room")
	await kit.pad(JOY_BUTTON_B)
	await kit.until(func()->bool:return kit.page()=="guide" and not main.wipe.busy)
	kit.check(fighters.all.is_empty(),"a second clean exit")


func _choose(i: int) -> void:
	if screen.stage!=0: await kit.pad(JOY_BUTTON_START)
	for _i in 8:
		if screen.choice==i: break
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.pad(JOY_BUTTON_A)
	await kit.frames(7)


func _retry(phrase: String,why: String) -> void:
	await kit.until(func()->bool:return screen.stage!=1,3.5)
	kit.check(screen.stage==2 and not screen.note.is_empty() and (not phrase or screen.note.contains(phrase)),why+"   "+screen.note)
	await _snap("retry")


func _button(action: StringName) -> void:
	for stop: Array in screen._labels.buttons:
		if stop[0]==action and stop[1].position.y>700.:
			await _click(stop[1].get_center())
			return
	kit.check(false,"missing "+action)


func _click(point: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = root.get_final_transform() * point
		e.global_position = e.position
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		await kit.frames(3)


func _snap(word: String) -> void:
	if not out:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("%02d_%s.jpg"%[n,word]),.968)
	n+=1
