extends SceneTree
## Visit the party after the ending. Every button, the actual PNG
## writer and re-entering the map. Never use the player's Pictures.
## Optional -- out=FOLDER gold solo size=2520x1080 save p1=7 p2=3.

const Shop = preload("res://adventure/chart/print_shop.gd")

var kit: RefCounted
var main: Node
var booth: Control
var folder := ""
var shoot := false
var gold := false
var crew: Array[int] = [7,3]
var args := OS.get_cmdline_user_args()
var dim := Vector2i(1920,1080)
var snaps := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in args:
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(folder)
		if arg.begins_with("size="):
			var pixels := arg.trim_prefix("size=").split("x")
			dim = Vector2i(int(pixels[0]),int(pixels[1]))
		if arg.begins_with("p1="):
			crew[0] = arg.trim_prefix("p1=").to_int()
		if arg.begins_with("p2="):
			crew[1] = arg.trim_prefix("p2=").to_int()
	gold = "gold" in args
	shoot = "save" in args and not folder.is_empty()
	if "solo" in args:
		crew.resize(1)
	kit = load("res://tests/front_kit.gd").new(self,"party_photos_%d"%OS.get_process_id())
	await kit.open_game()
	main = kit.main
	booth = main.pages[&"postcard"]
	booth.press_room.folder = folder.path_join("Pictures") if folder else ProjectSettings.globalize_path("user://test_prints")
	root.mode = Window.MODE_WINDOWED
	root.size = dim
	await kit.seconds(1.2)
	await _write()
	await _visit()
	await kit.finish()


func _write() -> void:
	var shot := Image.create(508,384,false,Image.FORMAT_RGBA8)
	shot.fill(Color("f8b234"))
	var sample: String = booth.press_room.folder.path_join("test_%d"%Time.get_ticks_usec())
	var first := Shop._print(shot,sample,"Birthday")
	shot.fill(Color("215196"))
	var again := Shop._print(shot,sample,"Birthday")
	if not first.has("path") or not again.has("path"):
		kit.check(false,"PNG writer")
		return
	kit.check(first.path!=again.path,"no clobber on two saves in a second")
	var photo := Image.load_from_file(first.path)
	kit.check(photo and photo.get_size()==Vector2i(496,279) and photo.get_pixel(0,0).r>.9,"first photo intact and 16:9")
	kit.check(Shop._print(shot,"not_absolute","Anything").has("why"),"an unavailable folder is reported")
	for name: String in [first.path,again.path]:
		DirAccess.remove_absolute(name)
	DirAccess.remove_absolute(sample)


func _at(target: String) -> bool:
	var arrived: bool = await kit.until(func()->bool: return kit.page()==target and not main.wipe.busy,6.)
	kit.check(arrived,"reached "+target)
	if arrived:
		await kit.frames(31)
	return arrived


func _visit() -> void:
	for n in crew.size():
		main.players.sit(n,main.players._pad(n))
	for i in 4:
		main.passport.stamp(i,false,crew.size(),7,100 if i==2 else 51500)
	var chart: Control = main.pages[&"chart"]
	chart.crew.assign(crew)
	chart.chapter = 4
	main.go(&"chart")
	if not await _at("chart"):
		return
	await kit.pad(JOY_BUTTON_BACK)
	kit.check(kit.page()=="chart" and not main.wipe.busy,"party stays sealed until victory")
	main.passport.stamp(4,false,crew.size(),7 if gold else 1,80225)
	if gold:
		for i in 5:
			main.passport.stamp(i,true,crew.size(),7,100 if i==2 else 52200)
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(24)
	var stars: int = main.passport.stars()
	var two: int = main.honours.together
	var first: Dictionary = Closet.outfit(0).duplicate()
	await _photo("invitation")
	await kit.pad(JOY_BUTTON_BACK,crew.size()-1)
	if not await _at("postcard"):
		return
	var guest: WeakRef = weakref(main.stage.feast)
	kit.check(main.game==null and main.stage.feast.gold==gold and main.stage._podium.size()==crew.size(),"current crew in the right edition")
	kit.check(main.stage._podium.all(func(actor: Node)->bool:
		return actor._puppet.motion.playing()==&"portrait"),"ready for the camera with no interruption on landing")
	await _photo("booth")
	await kit.pad(JOY_BUTTON_X,crew.size()-1)
	await kit.frames(32)
	var poses: Array = main.stage.feast.poses
	kit.check(poses.back()==1 and (crew.size()==1 or poses[0]==0),"pose only on the selected seat")
	await _photo("pose")
	await _save("first")
	await kit.pad(JOY_BUTTON_DPAD_RIGHT)
	kit.check(booth.style==(0 if gold else 1),"choose frame to the right")
	if gold:
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.pad(JOY_BUTTON_Y)
	await kit.frames(31)
	kit.check(main.stage.feast.wishes==1,"another visit can make a wish")
	await _photo("breath")
	await kit.frames(70)
	await _photo("jack")
	await _save("wish")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await kit.frames(27)
	kit.check(booth.style==2,"unframed picture")
	await _photo("clear")
	await _save("full")
	kit.check(poses.back()==1,"pose restored after the surprise")
	await kit.pad(JOY_BUTTON_B)
	if not await _at("chart"):
		return
	kit.check(not guest.get_ref() and not main.stage.feast and not main.stage.visible,"party completely put away")
	kit.check(main.passport.stars()==stars and main.honours.together==two and Closet.outfit(0)==first and chart.chapter==4 and chart.hard,"keep cursor, challenge, wardrobe and scores")
	await kit.key(KEY_C)
	if not await _at("postcard"):
		return
	kit.check(main.stage.feast.wishes==0,"C opens a fresh visit")
	kit.check(not main.players.latest.is_pad(),"C restores keyboard prompts")
	# Both inputs work repeatedly across non-16:9 windows.
	var centre: Vector2 = booth.size*.5
	await _click(centre+Vector2(-206,-77))
	kit.check(main.stage.feast.poses.front()==1,"click on the person at the left")
	await _click(centre+Vector2(-463,443))
	kit.check(booth.style==(0 if gold else 1),"mouse frame change")
	if "detail" in args:
		await _photo("keyboard")
		for i in 5:
			await kit.pad(JOY_BUTTON_X,0)
			await kit.frames(25)
			await _photo("move_%d"%i)
		kit.check(main.stage.feast.poses.front()==0,"all six poses")
	await _click(centre+Vector2(-308,443))
	if not await _at("chart"):
		return
	await _click(chart._offset+chart.PHOTO.get_center())
	if not await _at("postcard"):
		return
	await kit.key(KEY_ESCAPE)
	await _at("chart")


func _click(at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = root.get_final_transform()*at
		event.global_position = event.position
		Input.parse_input_event(event)
		await kit.frames(3)


func _save(label: String) -> void:
	if not shoot:
		return
	var previous: String = booth._print
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func()->bool: return not booth._capturing and not booth.press_room.pending(),10.),"printing finishes")
	var path: String = booth._print
	if path==previous or path.is_empty():
		kit.check(false,"new PNG "+booth.press_room.why)
		return
	var photo := Image.load_from_file(path)
	# The viewport texture reports a scaled size under canvas_items.
	# Our file comes from an actual readback in physical window pixels.
	var bounds := Shop.crop(root.size)
	kit.check(photo and photo.get_size()==bounds.size,"actual camera output "+label)
	print("PHOTO ",label," ",bounds.size," ",path)
	await kit.frames(32)
	await _photo(label+"_saved")


func _photo(label: String) -> void:
	if not folder:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder.path_join("%02d_%s.jpg"%[snaps,label]),.964)
	snaps += 1
