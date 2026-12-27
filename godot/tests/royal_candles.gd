extends SceneTree
## Two players can spend the last two candles on the same physics tick.
## Only a star reaching the king restores one and never after lights out.

var kit: RefCounted
var game: Node
var trip: Node
var plan: RefCounted
var lights: RefCounted
var attacks: GDScript
var folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"royal_candles")
	attacks = load("res://adventure/throne/royal_move.gd")
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			folder = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(folder)
	await kit.open_game()
	for i in 5:
		kit.main.passport.stamp(i,false,2,0,79 if i==2 else 78990)
	Settings.lineup.camera = int("shared" in OS.get_cmdline_user_args())
	if not await kit.fight([3,2],[],{mode=&"adventure",arena=4,teams=true,level=2,wins=1,toys=false}):
		kit.check(false,"enter the Hard palace")
		await kit.finish()
		return
	_track()
	plan.cue.length = 18.
	await kit.frames(34)
	await _photo("00_candles")
	await kit.pad(JOY_BUTTON_START,1)
	await kit.frames(27)
	kit.check(paused and kit.page()=="pause","second player can read the Hard rules")
	await _photo("01_rules")
	await kit.pad(JOY_BUTTON_A,1)
	kit.check(not paused,"back to the fight")
	trip.team[0].fall_out()
	trip.team[1].fall_out()
	await kit.frames(12)
	kit.check(lights.lit==3 and trip.falls==2 and trip.penalties==0. and game.clock>117.,
			"one candle per fall even together, no double time charge")
	await _photo("02_smoke")
	await _back()
	_tear(1,"music_starfall")
	await _shower()
	_tear(2,"music_last_stand")
	await _last_two()
	_tear(1,"music_starfall")
	await kit.pad(JOY_BUTTON_START)
	kit.main.go(&"restart")
	kit.check(await kit.until(func()->bool: return not paused and not kit.main.wipe.busy and game.phase==3,14.),"restart after a change of act")
	_track()
	await kit.finish()


func _track() -> void:
	game = kit.main.game
	trip = game.mode
	plan = trip.plan
	lights = trip.candles
	kit.check(kit.main.sound.music.track=="music_bobbin","Act I music on every fresh start")
	kit.check(trip.hard and lights.lit==5 and lights.saved==0 and plan.capacity==8 and trip.cost()==0 and
			game.clock>119.,"fresh with five candles, eight stitches and two minutes")


func _photo(name_: String) -> void:
	if folder:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(folder.path_join(name_+".jpg"),.97)


func _back() -> void:
	kit.check(await kit.until(func()->bool: return game.fallen.is_empty(),3.),"both players come back")
	await kit.frames(29)


func _tear(act: int, cue: String) -> void:
	plan._begin(act)
	plan.clock = .0
	plan.cue = attacks.new(attacks.Kind.TEAR,act,true,Vector3.BACK*7.,.0)
	trip._call()
	kit.check(kit.main.sound.music.track==cue,"change movements when the last stitch comes loose")


func _shower() -> void:
	trip.stage.hide_marks()
	plan._begin(1)
	plan.clock = .0
	plan.cue = attacks.new(attacks.Kind.SHOWER,1,true,Vector3.BACK*7.,.0)
	plan.cue.count = 2
	plan.cue.length = 25.
	plan.target = 0
	trip.hits.begin()
	trip._call()
	trip._score()
	for seat in 2:
		var who: Node3D = trip.team[seat]
		who.spawn(Vector3(-.61+1.22*seat,.06,6.75),PI+(-.09 if seat==0 else .09))
		who.safe = .0
	for i in 2:
		var star: Node3D = trip.stage.wishes[i]
		kit.check(await kit.until(func()->bool: return star.live and star.arriving(star.age)<.127,2.6),"star on target")
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER,1-i,10)
		kit.check(star.returned and star.sender==trip.team[1-i],"a parry by each player")
		if i==0:
			kit.check(lights.lit==3,"no candle while the star is still flying back")
	await kit.until(func()->bool: return plan.parries==2,1.4)
	await _photo("03_wish")
	kit.check(plan.parries==2 and plan.stitches==10 and lights.lit==4 and lights.saved==1,
			"two clean returns give two stitches but one flame in this shower")
	lights.shower()
	kit.check(lights.wish(trip.elapsed) and not lights.wish(trip.elapsed) and lights.lit==5,
			"a later shower can light the last wick but never a sixth")


func _last_two() -> void:
	for i in 2:
		trip.team[0].fall_out()
		trip.team[1].fall_out()
		await _back()
	kit.check(lights.lit==1 and not trip.settled,"one candle protects both players")
	await _photo("04_last")
	trip.team[0].fall_out()
	trip.team[1].fall_out()
	await kit.frames(4)
	kit.check(trip.settled and not trip.success and trip.result=="Lights out!" and lights.lit==0
			and not lights.wish(trip.elapsed),"one clean loss with no negative or posthumous lives")
	if not await kit.until(func()->bool: return kit.page()=="chapter_end",13.):
		kit.check(false,"lights out leads to the results")
		return
	await kit.seconds(1.)
	await _photo("05_dark")
	kit.check(not kit.main.passport.cleared(4,true),"dying does not earn the Hard crown")
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func()->bool: return kit.main.game and kit.main.game.phase==3,14.):
		kit.check(false,"retry in Hard mode")
		return
	_track()
