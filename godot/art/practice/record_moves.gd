extends SceneTree
## Film the six actual lessons without their HUD for the pocket guide.
## Run in a separate data profile with --fixed-fps 60 --resolution 1152x648
## -s art/practice/record_moves.gd -- out=/path/to/frames
## See make_clips.py for the second half of the process.

var out := ""
var kit: RefCounted
var ring: Node
var course: Node
var frame := 0
var number := 0
var trigger := -1
var won_at := -1
var shot := {}
var previous := ""
var wide := 1152


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.trim_prefix("out=")
		if arg.begins_with("width="): wide = int(arg.trim_prefix("width="))
	_go.call_deferred()


func _go() -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless":
		push_error("Give out=DIR and use a rendering device.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	kit=load("res://tests/front_kit.gd").new(self,"record_moves")
	await kit.open_game()
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(wide,wide*9/16)
	root.msaa_3d=Viewport.MSAA_4X
	await kit.frames(40)
	kit.main.go(&"guide")
	await kit.frames(28)
	await kit.pad(JOY_BUTTON_X)
	if not await kit.until(func()->bool:return kit.page()=="practice" and not kit.main.wipe.busy):
		kit.check(false,"enter the ring")
		await kit.finish()
		return
	ring=kit.main.page
	course=ring.drill
	ring.modulate.a=0.
	kit.main.effects.hush(true)
	await kit.frames(28)
	var notes: Array[Dictionary]=[]
	for index in 6:
		number=index
		shot={take=number, spans=[], cues=[]}
		won_at=-1
		trigger=-1
		previous=""
		ring.choice=index
		ring.choices()
		await kit.frames(14)
		await kit.pad(JOY_BUTTON_A)
		for f in 205:
			frame=f
			_action()
			var cue: String = course.cue() if ring.stage==1 else ""
			if cue!=previous:
				shot.cues.append([frame,cue])
				previous=cue
			if ring.stage==3 and won_at<0:
				won_at=frame
			if ring.stage==2:
				kit.check(false,"missed %d at %d, %s"%[number,frame,ring.note])
				break
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.save_jpg(out.path_join("move_%d_%03d.jpg"%[number,frame]),.99)
			if won_at>=0 and frame>=won_at+22:
				break
			await process_frame
		kit.check(won_at>=0,"caught real move %d" % number)
		shot.frames=frame+1
		shot.landed=won_at
		notes.append(shot)
		print(shot)
		_clear()
		await kit.frames(4)
	var sheet := FileAccess.open(out.path_join("takes.json"), FileAccess.WRITE)
	sheet.store_string(JSON.stringify(notes,"  "))
	sheet.close()
	await kit.finish()


func _action() -> void:
	match number:
		0:
			_button("punch",JOY_BUTTON_X,22,5)
			_button("punch",JOY_BUTTON_X,36,5)
		1:
			_button("punch",JOY_BUTTON_X,18,75)
		2:
			if frame==23:
				kit.axis(JOY_AXIS_TRIGGER_LEFT,1.)
				kit.axis(JOY_AXIS_LEFT_X,1.)
				shot.spans.append(["run",23,46])
			if frame==46:
				kit.axis(JOY_AXIS_TRIGGER_LEFT,.0)
				kit.axis(JOY_AXIS_LEFT_X,.0)
			_button("kick",JOY_BUTTON_A,40,5)
		3:
			if frame==17:
				kit.axis(JOY_AXIS_TRIGGER_RIGHT,1.)
				shot.spans.append(["grab",17,78])
			if frame==78: kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
			_button("punch",JOY_BUTTON_X,72,5)
		4:
			if trigger<0 and course.you.grip.can_break():trigger=frame+8
			if trigger>=0: _button("guard",JOY_BUTTON_RIGHT_SHOULDER,trigger,6)
		5:
			if trigger<0 and course.pal.charge()>=1.:trigger=frame+12
			if trigger>=0: _button("guard",JOY_BUTTON_RIGHT_SHOULDER,trigger,7)


func _button(word: String,button: JoyButton,start: int,length: int) -> void:
	if frame==start:
		shot.spans.append([word,start,start+length])
		kit.pad_state(button,true)
	if frame==start+length: kit.pad_state(button,false)


func _clear() -> void:
	for button in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_RIGHT_SHOULDER]:
		kit.pad_state(button,false)
	kit.axis(JOY_AXIS_TRIGGER_LEFT,.0)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT,.0)
	kit.axis(JOY_AXIS_LEFT_X,.0)
