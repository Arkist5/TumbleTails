extends SceneTree
## Check changing aspect ratio while a controller is in charge. Take
## comparable shots, including both closet panels open at the same time.

var out := ""
var kit: RefCounted
var home: Node
var _sizes := [Vector2i(1440,1080),Vector2i(1728,1080),Vector2i(1920,1080),Vector2i(2520,1080)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
	if out:
		DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self,"fittings")
	await kit.open_game()
	home = kit.main
	root.mode = Window.MODE_WINDOWED
	await kit.seconds(1.31)
	await _look("home")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	await kit.pad(JOY_BUTTON_A)
	await kit.seconds(1.025)
	await kit.pad(JOY_BUTTON_A,1)
	await kit.seconds(.573)
	await _look("crew")
	await kit.pad(JOY_BUTTON_Y)
	await kit.pad(JOY_BUTTON_Y,1)
	await kit.seconds(.44)
	await _look("closet")
	await kit.pad(JOY_BUTTON_B,1)
	await kit.pad(JOY_BUTTON_B)
	await kit.pad(JOY_BUTTON_A,1)
	await kit.pad(JOY_BUTTON_A)
	await kit.frames(33)
	await _look("ready")
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func()->bool: return kit.page()=="chart" and not home.wipe.busy,4.),
			"chapter chart after the crew")
	await kit.frames(40)
	await _look("chart")
	await kit.finish()


func _look(label: String) -> void:
	for window: Vector2i in _sizes:
		root.size = window
		await kit.frames(13)
		print(label," ",kit.page()," ",home.page.size," ",root.size)
		if label in ["home","crew","closet","ready"]:
			_framed(label)
		if out:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("%s_%d.jpg"%[label,window.x]),.962)


func _framed(label: String) -> void:
	var screen: Vector2 = home.page.size
	var stage: Node3D = home.stage
	var eye: Camera3D = stage.camera
	var span := Rect2(Vector2.ZERO,screen).grow(-95.)
	if label=="home":
		for actor: Node3D in stage._home.cast.values():
			var p := eye.unproject_position(actor.global_position+Vector3.UP)
			kit.check(span.has_point(p),"home animal on screen at %s"%root.size)
		return
	for i in 2:
		var where: Vector3 = stage._picks[i].global_position+Vector3.UP
		var p := eye.unproject_position(where)
		var want := .5*screen.x+(-745. if i==0 else 745.)
		kit.check(span.has_point(p) and absf(p.x-want)<62.,"P%d over own name at %s"%[i+1,root.size])
		if label=="closet":
			var card: Control = home.page.picks[i].closet
			kit.check(card.visible and not card.get_rect().grow(126.).has_point(p),
					"can see the animal being dressed")
