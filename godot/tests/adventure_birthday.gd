extends SceneTree
## Credited vs bot-only endings, both controller seats and an interruption
## mid-wish. Optional -- out=... for a photo album, solo, gold, p1=#, p2=#.

var kit: RefCounted
var main: Node
var folder := ""
var gold := false
var solo := false
var pair := [0,5]
var event := 0
var feast: Node3D
var bots := false
var size := Vector2i(1920,1080)


func _initialize() -> void:
	_run.call_deferred()


func _photo(label: String) -> void:
	if not folder:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder.path_join("%02d_%s.jpg"%[event,label]),.97)
	event+=1


func _ready_to_party() -> bool:
	for k in 5 if gold else 4:
		main.passport.stamp(k,false,pair.size(),7 if gold else 0,97 if k==2 else 64520)
		if gold:
			main.passport.stamp(k,true,pair.size(),7,86 if k==2 else 57319)
	if gold:
		# Someone arrived in a custom outfit with just one matching piece.
		Closet.put(pair.size()-1,&"head",&"majesty")
		Closet.put(pair.size()-1,&"back",&"winch")
	if not await kit.fight(pair,[],{mode=&"adventure",arena=4,teams=true,wins=1,toys=false},bots):
		return false
	await kit.frames(62)
	var trip: Node = main.game.mode
	if bots:
		trip.clear("Long live the party!",trip.team[0])
	else:
		# Open the last heart and hit it so the win has a real clip.
		var moves: Script = load("res://adventure/throne/royal_move.gd")
		var plan: RefCounted = trip.plan
		main.game.arena.hide_marks()
		plan._begin(2)
		plan.stitches = 1
		plan.clock = .0
		plan.cue = moves.new(moves.Kind.BOW,2,false,Vector3.BACK*7.21,.0)
		plan.target = 0
		plan.lane = 0
		trip.hits.begin()
		trip._call()
		trip._score()
		for i in pair.size():
			trip.team[i].spawn(Vector3(4.83*i,.061,6.086),PI)
			trip.team[i].safe = .0
		await kit.until(func()->bool: return plan.exposed(),3.)
		await kit.pad(JOY_BUTTON_X)
	return await kit.until(func()->bool: return kit.page()=="chapter_end",16.)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(folder)
		if arg.begins_with("size="):
			var pixels := arg.trim_prefix("size=").split("x")
			size = Vector2i(int(pixels[0]),int(pixels[1]))
		if arg.begins_with("p1="): pair[0] = int(arg.trim_prefix("p1="))
		if arg.begins_with("p2="): pair[1] = int(arg.trim_prefix("p2="))
		gold = gold or arg=="gold"
		solo = solo or arg=="solo"
		bots = bots or arg=="bots"
	if solo:
		pair.resize(1)
	kit = load("res://tests/front_kit.gd").new(self,"birthday_%s"%Time.get_ticks_usec())
	await kit.open_game()
	if folder:
		root.mode = Window.MODE_WINDOWED
		root.size = size
		await kit.frames(3)
	main = kit.main
	var radio: RefCounted = load("res://tests/film/radio.gd").new()
	radio.listen(kit)
	if not await _ready_to_party():
		radio.close()
		kit.check(false,"reach the end of the last chapter")
		await kit.finish()
		return
	feast = main.stage.feast
	kit.check(main.sound.music.track==("music_chart" if bots else "music_wish"),"party music only for the birthday scene")
	kit.check((feast==null)==bots,"the table comes out only for a credited win")
	if not feast:
		radio.close()
		await kit.finish()
		return
	await _party()
	radio.close()
	await kit.finish()


func _party() -> void:
	kit.check(feast.gold==gold and feast.flames.size()==5,"the guest list and five candles")
	await _photo("arrival")
	await kit.frames(21)
	await _photo("entrance")
	await kit.frames(66)
	await _photo("party")
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,0)
	var t := 6
	for entry: Array in [[20,"breath"],[37,"blow"],[47,"snuff"],[58,"wish"],[75,"lid"],[91,"boing"],
			[110,"cheer"],[132,"smile"],[165,"guest"],[193,"box"],[211,"more"],[267,"ready"]]:
		await kit.frames(entry[0]-t)
		t = entry[0]
		await _photo(entry[1])
		if t==58:
			kit.check(feast.wishes==1 and _lights()==0,"RB blows out all five lights")
		if t==110:
			kit.check(feast.guests.shark.is_visible_in_tree(),"Chomper is in the box")
		if t==132:
			kit.check(feast.star.is_visible_in_tree(),"one of the king's shooting stars visits the table")
	kit.check(_lights()==5 and feast.ready_to_blow() and not feast.star.visible,"five trick candles relight, ready to try again")
	var seat := 0 if solo else 1
	kit.check(main.page._preview[seat]!=gold and not main.page._wearing[seat],
			"a new set starts as a preview, an owned set keeps the player's choice")
	var before := Closet.outfit(seat).duplicate()
	await kit.pad(JOY_BUTTON_X,seat)
	await kit.frames(35)
	kit.check(main.page._wearing[seat] and main.stage._podium[seat].skin.outfit==Closet.outfit(seat),
			"equip the crown on this guest")
	await _photo("crown")
	await kit.pad(JOY_BUTTON_X,seat)
	kit.check(not main.page._preview[seat] and Closet.outfit(seat)==before,
			"a second X restores the complete custom outfit")
	await kit.pad(JOY_BUTTON_X,seat)
	await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,seat)
	await kit.frames(39)
	kit.check(feast.wishes==2 and feast._from_right==(seat==1) and _lights()>0 and _lights()<5,
			"the seat chooses which side to start from")
	await _photo("right")
	if not main._ticket.visible:
		kit.check(false,"reel ticket")
		return
	await kit.pad(JOY_BUTTON_Y)
	if await kit.until(func()->bool: return kit.page()=="reel" and not main.wipe.busy,4.):
		var moment: float = feast.clock
		await kit.frames(18)
		kit.check(feast.clock==moment,"reel pauses the party")
		await kit.pad(JOY_BUTTON_B)
		kit.check(await kit.until(func()->bool: return kit.page()=="chapter_end" and not main.wipe.busy,5.),
				"back from the reel")
		kit.check(main.stage.feast==feast and feast.clock>moment and main.page._wearing[seat],
				"the same guests and clothes resume the wish")
		await _photo("return")
	else:
		kit.check(false,"Y opens highlight reel")
	await kit.seconds(4.5)
	await kit.key(KEY_X)
	kit.check(feast.wishes==3,"keyboard wish")
	await kit.key(KEY_B)
	kit.check(feast.wishes==3,"a second tap leaves the wish alone")
	await _photo("keys")
	await kit.seconds(4.45)
	kit.check(feast.ready_to_blow(),"candles are lit before the click")
	var target: Rect2 = main.page._wish_spot()
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.pressed = pressed
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = root.get_final_transform()*target.get_center()
		click.global_position = click.position
		Input.parse_input_event(click)
		await kit.frames(3)
	kit.check(feast.wishes==4,"click Make a wish")
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func()->bool: return kit.page()=="chart" and not main.wipe.busy,6.),
			"no waiting for the party to finish")
	await kit.frames(8)
	kit.check(main.sound.music.track=="music_chart","the map has its own music again")
	kit.check(not main.stage.feast and not is_instance_valid(feast) and main.stage._steps[0].visible,
			"guests leave and usual podium is restored")


func _lights() -> int:
	var lit := 0
	for wick: Node3D in feast.flames:
		if wick.visible:
			lit += 1
	return lit
