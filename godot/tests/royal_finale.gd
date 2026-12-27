extends SceneTree
## Controlled situations within a real two-pad chapter. The director
## supplies the next attack. Players supply all the punches and saves.

const GUARD := JOY_BUTTON_RIGHT_SHOULDER
const ZERO := Vector3.ZERO
var kit: RefCounted
var game: Node
var trip: Node
var stage: Node3D
var deck: Node3D
var plan: RefCounted
var moves: Script
var k: Dictionary
var a: Node3D
var b: Node3D
var folder := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"royal_finale")
	moves = load("res://adventure/throne/royal_move.gd")
	k = moves.Kind
	await kit.open_game()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(folder)
	Settings.lineup.camera = int("shared" in OS.get_cmdline_user_args())
	for i in 4:
		kit.main.passport.stamp(i,false,2,0,78 if i==2 else 67110)
	if not await kit.fight([0,5],[],{mode=&"adventure",arena=4,teams=true,wins=1,toys=false}):
		kit.check(false,"enter the palace")
		await kit.finish()
		return
	_rewind()
	await kit.frames(68)
	await _ring()
	await _catch()
	await _contact()
	await _pair()
	await _help()
	await _floor()
	await _puppets()
	await _lose()
	if kit.page()=="chapter_end":
		await _win()
	if kit.page()=="chapter_end" and kit.main.game.mode.success:
		await _return_punch()
	await kit.finish()


func _rewind() -> void:
	game = kit.main.game
	trip = game.mode
	stage = game.arena
	deck = stage.court
	plan = trip.plan
	a = trip.team[0]
	b = trip.team[1]
	kit.check(plan.act==0 and plan.stitches==7 and plan.openings==0 and not stage.jewel.enabled and
			stage.finale<.0 and stage._little==null and not trip.closing and deck.holes==0 and
			trip.falls==0 and trip.revivals==0 and trip.hits.wave_hits==0,"fresh props, floor and attacks")


func _photo(label: String) -> void:
	if folder:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.97)


func _stand(who: Node3D, x: float, z: float, aim := ZERO) -> void:
	who.spawn(Vector3(x,.061,z),atan2(aim.x-x,aim.z-z))
	who.safe = .0


func _cue(kind: int, act := 0) -> void:
	stage.hide_marks()
	plan._begin(act)
	plan.clock = .0
	plan.cue = moves.new(kind,act,false,Vector3.BACK*7.21,.0)
	plan.target = 0
	plan.lane = 0
	trip.hits.begin()
	trip._call()
	trip._score()


func _ring() -> void:
	_cue(k.ROAR)
	_stand(a,-.85,7.13)
	_stand(b,.85,7.13)
	await kit.frames(7)
	kit.pad_state(GUARD,true,1)
	await kit.until(func()->bool: return trip.hits.wave_eta(a)<.279,2.3)
	await _photo("01_jump")
	kit.pad_state(JOY_BUTTON_Y,true)
	await kit.frames(21)
	kit.pad_state(JOY_BUTTON_Y,false)
	kit.pad_state(GUARD,false,1)
	await _photo("02_skip")
	await kit.frames(14)
	print("  jump / block / wave hits / stars ",trip.hits.skipped," ",trip.hits.blocked," ",trip.hits.wave_hits," ",trip.medal_bits," t=",plan.clock," ",a.global_position," ",b.global_position)
	kit.check(trip.hits.skipped==1 and trip.hits.blocked==1 and trip.hits.wave_hits==1 and
			(trip.medal_bits&1)==0,"jump clears a wave, an ordinary block loses the perfect-ring star")
	_cue(k.ROAR)
	_stand(a,-1.,7.13)
	_stand(b,1.,7.13)
	await kit.until(func()->bool: return trip.hits.wave_eta(a)<.121,2.3)
	kit.pad_state(GUARD,true,0)
	kit.pad_state(GUARD,true,1)
	await kit.frames(17)
	kit.pad_state(GUARD,false,0)
	kit.pad_state(GUARD,false,1)
	print("  timed guards ",trip.hits.perfect," wave hits ",trip.hits.wave_hits)
	kit.check(trip.hits.perfect==2 and trip.hits.wave_hits==1,"both timed guards keep the wave count unchanged")


func _catch() -> void:
	_cue(k.SHOWER,1)
	plan.cue.count = 1
	_stand(a,-.61,6.75)
	_stand(b,.61,6.75)
	var one: Node3D = stage.wishes[0]
	var hold: int = plan.stitches
	await kit.until(func()->bool: return one.live and one.arriving(one.age)<.127,3.)
	await _photo("03_stand")
	await kit.pad(GUARD,1,12)
	kit.check(one.returned and one.sender==b and plan.stitches==hold and trip.hits.hit_stars==0,
			"the second controller parries for both players before a star hits the ground")
	await kit.frames(13)
	await _photo("04_send")
	await kit.frames(35)
	kit.check(plan.stitches==hold-1 and plan.parries==1 and trip.hits.perfect==3,
			"a returned star undoes its stitch only at the other end")


func _contact() -> void:
	_cue(k.BOW)
	_stand(a,.032,3.06)
	_stand(b,.0,4.92)
	await kit.until(func()->bool: return plan.cue.due-plan.clock<.138,2.)
	kit.pad_state(GUARD,true,0)
	kit.pad_state(GUARD,true,1)
	var worst := .0
	var high := .0
	for i in 49:
		var p := a.global_position
		var q := b.global_position
		await physics_frame
		worst = maxf(worst,maxf(p.distance_to(a.global_position),q.distance_to(b.global_position)))
		high = maxf(high,maxf(a.global_position.y,b.global_position.y))
		if i==29:
			kit.pad_state(GUARD,false,0)
			kit.pad_state(GUARD,false,1)
	await _photo("05_slip")
	print("  blocked in the centre, positions ",a.global_position," ",b.global_position," step ",worst)
	kit.check(trip.hits.perfect==5 and trip.hits.flattened==0 and worst<.134 and high<.273,
			"both parries under a crown leave the heroes on the ground")
	await kit.frames(13)
	kit.check(a.global_position.distance_to(Vector3.BACK*2.735)>2.048 and
			b.global_position.distance_to(plan.cue.goal)>.968,"slide clear of the face and socket")


func _pair() -> void:
	_cue(k.BOW)
	_stand(a,-.53,5.972,plan.cue.goal)
	_stand(b,.53,5.972,plan.cue.goal)
	await kit.frames(16)
	await kit.pad(JOY_BUTTON_X)
	await kit.frames(38)
	kit.check(plan.stitches==7 and not stage.jewel.enabled,"a real punch cannot score before the heart is open")
	await kit.until(func()->bool: return plan.exposed(),2.)
	kit.check(trip.hits.flattened==1, "stepping into a marked slam gets punished")
	_stand(a,-.53,5.972,plan.cue.goal)
	_stand(b,.53,5.972,plan.cue.goal)
	await kit.frames(9)
	await _photo("06_strike")
	kit.pad_state(JOY_BUTTON_X,true)
	kit.pad_state(JOY_BUTTON_X,true,1)
	await kit.frames(6)
	kit.pad_state(JOY_BUTTON_X,false)
	kit.pad_state(JOY_BUTTON_X,false,1)
	await kit.frames(10)
	await _photo("07_pair")
	print("  pair stitches ",plan.stitches," hit ",plan.strikes," paired ",plan.pairings," ",a.global_position," ",b.global_position," ",a.attack()," ",b.attack())
	kit.check(plan.stitches==4 and plan.strikes==2 and plan.pairings==1,
			"two clean punches plus a single link")
	await kit.frames(34)
	kit.check(plan.stitches==4,"no repeat points for leaving limbs in the stone")


func _help() -> void:
	_cue(k.SALUTE)
	_stand(a,-.63,6.92)
	_stand(b,.63,6.92)
	await kit.frames(14)
	b.hurt.knock_out(4.5,null)
	await kit.frames(4)
	kit.check(trip.can_rescue(a),"a helper can reach a fallen pal between attacks")
	await _photo("08_reach")
	await kit.pad(GUARD,0,39)
	kit.check(trip.revivals==1 and b.state!=b.State.KNOCKED_OUT,"revive works on the last level")


func _floor() -> void:
	_cue(k.SHOWER,2)
	for i in range(8,24):
		deck.mark(i,.0)
	for n in 60:
		deck.advance(.027)
	_stand(a,.0,7.26)
	_stand(b,-6.9,.0)
	var before: float = game.clock
	a.fall_out()
	var first: Vector3 = trip.home_of(a)
	var id: int = deck.number(first)
	kit.check(trip.falls==1 and trip.penalties==3 and game.clock<before-2.98 and first.is_finite(),
			"a tumble spends exactly three seconds on Normal")
	deck.light(-1,.0)
	kit.check(deck.mark(id,.15),"his home drawer is falling now")
	var next: Vector3 = trip.home_of(a)
	kit.check(first.distance_to(next)>2. and deck.safe(next),"change the respawn before sending him back")
	kit.check(await kit.until(func()->bool: return not game.fallen.has(a),4.),"returns to the deck")
	await kit.until(func()->bool: return a.is_grounded(),.67)
	print("  respawn ",first," -> ",next," actual ",a.global_position," on floor ",a.is_grounded()," after ",plan.clock)
	kit.check(a.global_position.distance_to(next)<.45 and a.is_grounded(),"land on the chosen intact drawer")
	await _photo("09_return")


## A throne benchmark starts with two player cameras and no existing bot map.
func _puppets() -> void:
	kit.check(game.bots.is_empty(),"palace has no enemy drivers")
	game.drive_seat(0,1)
	game.drive_seat(1,1)
	var field: RefCounted = game.bots[0].field
	kit.check(not a.is_bot and not b.is_bot and game.bots[1].field==field,
			"film drivers leave both player cameras active and share one map")
	kit.check(not field.spots.is_empty() and field.safe.size()==field.spots.size(),
			"first mid-round driver initializes the palace map before thinking")
	await kit.frames(4)
	kit.check(field.time>0.0 and field.floor_seen.has(true),"film drivers can see the floor")
	game.bots.clear()


func _lose() -> void:
	game.clock = .077
	if not await kit.until(func()->bool: return kit.page()=="chapter_end",13.):
		kit.check(false,"reach timeout results")
		return
	kit.check(not trip.success and not kit.main.passport.cleared(4) and kit.main.passport.stars()==0,
			"no reward for losing to the clock")
	await kit.seconds(1.2)
	await _photo("10_fail")


func _win() -> void:
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func()->bool: return kit.main.game and kit.main.game.phase==3,15.):
		kit.check(false,"retry returns to the throne")
		return
	_rewind()
	_cue(k.BOW,2)
	plan.stitches = 1
	_stand(a,.0,6.086,plan.cue.goal)
	_stand(b,4.83,6.8)
	await kit.until(func()->bool: return plan.exposed(),3.)
	game.clock = .376
	await kit.pad(JOY_BUTTON_X)
	if not await kit.until(func()->bool: return trip.closing,.57):
		kit.check(false,"contact before the horn")
		return
	var time_left: float = game.clock
	var time_used: float = trip.elapsed
	await kit.seconds(.574)
	await _photo("11_tiny")
	kit.check(trip.closing and not trip.settled and time_left>0. and absf(game.clock-time_left)<.001 and
			trip.elapsed==time_used,"no time spent after the last stitch, even at the horn")
	kit.check(await kit.until(func()->bool: return trip.success,4.),"crown falls before the result")
	await kit.frames(51)
	await _photo("12_peek")
	await kit.frames(50)
	await _photo("13_hello")
	kit.check(await kit.until(func()->bool: return kit.page()=="chapter_end",12.),"reach the birthday party")
	await kit.seconds(1.1)
	var book: RefCounted = kit.main.passport
	kit.check(book.cleared(4) and book.unlocked(4,true) and book.stars()==3 and
			book.best(4,false,2)==trip.value and trip.report.first and trip.medal_bits==7,
			"first clear, three stars, Hard and the co-op record")
	var clips: Array = kit.main._replay_show.reel.clips
	kit.check(clips and clips.back().moment.finale and clips.back().moment.move==&"throne"
			and clips.back().end-clips.back().moment.at>=3.25,"the punch and the hat share the winning cut")
	await _photo("14_won")

## Regression from a solo win with just over two seconds on the clock.
## Recover above the stone and land the last punch immediately on return.
func _return_punch() -> void:
	await kit.pad(JOY_BUTTON_DPAD_DOWN)
	await kit.pad(JOY_BUTTON_A)
	if not await kit.until(func()->bool: return kit.main.game and kit.main.game.phase==3,15.):
		kit.check(false,"Play again keeps the two seats")
		return
	_rewind()
	_cue(k.BOW,2)
	plan.stitches = 1
	_stand(a,.0,7.21,plan.cue.goal)
	_stand(b,6.9,.0)
	a.fall_out()
	if not await kit.until(func()->bool: return not game.fallen.has(a),4.):
		kit.check(false,"return in the final opening")
		return
	var then: float = trip.elapsed
	kit.axis(JOY_AXIS_LEFT_Y,-1.)
	await kit.frames(12)
	await kit.pad(JOY_BUTTON_X)
	kit.axis(JOY_AXIS_LEFT_Y,.0)
	if not await kit.until(func()->bool: return trip.closing,.45):
		print("  missed at ",a.global_position," target ",stage.king.heart()," clock ",plan.clock)
		kit.check(false,"punch the heart on the way down")
		return
	kit.check(trip.elapsed-then<.42 and trip.falls==1,"the punch is less than half a second after landing")
	kit.check(await kit.until(func()->bool: return kit.page()=="chapter_end",13.),"return-punch results")
	await kit.seconds(.79)
	var show: Node = kit.main._replay_show
	var clips: Array = show.reel.clips
	if not clips or not clips.back().moment.finale:
		kit.check(false,"a decisive strike after a fall makes the reel")
		return
	var clip: Node = clips.back()
	var strike: float = clip.moment.at
	kit.check(strike-clip.begin>.77 and not clip.tape.is_seen(0,clip.begin) and
			clip.end-strike>3.22,"save the waiting jewel, return, winning contact and hat")
	await kit.pad(JOY_BUTTON_Y)
	if not await kit.until(func()->bool: return kit.page()=="reel" and not kit.main.wipe.busy,5.):
		kit.check(false,"Y plays the late win")
		return
	for i in clips.size()-1:
		if show.cut==clip:
			break
		await kit.pad(JOY_BUTTON_RIGHT_SHOULDER)
	if show.cut!=clip:
		kit.check(false,"find the decisive clip")
		return
	var cut: float = clip.shot.arrive
	kit.check(cut>clip.begin and cut<strike and clip.tape.is_seen(0,cut)
			and not clip.tape.is_seen(0,cut-.01),"lens cuts on the first visible frame")
	await _photo("15_crown")
	var inset := 0
	var error := .0
	while show._at<cut and inset<89:
		var gem: Vector3 = show._camera.to_local(stage.king.heart())
		error = maxf(error,Vector2(gem.x,gem.y).length()/maxf(.01,-gem.z))
		await process_frame
		inset += 1
	kit.check(inset>1 and error<.19,"jewel stays in the centre until the hero appears")
	await _photo("16_return")
	await kit.until(func()->bool: return show._at>=strike,1.2)
	await _photo("17_save")
	await kit.pad(JOY_BUTTON_B)
	kit.check(await kit.until(func()->bool: return kit.page()=="chapter_end",4.),"return to the top step")
