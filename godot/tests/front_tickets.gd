extends SceneTree
## Inspect both sides of the same wipe. The place named while the old
## game is still present must match the actual venue after the change.
## Add -- out=PATH to shoot the gallery, or -- short for a quick tour.

var kit: RefCounted
var main: Node
var setups: GDScript
var trail: GDScript
var settings: GDScript
var out := ""
var px := 1920
var short := false
var sent := 0
var with_pictures := false


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
		if word.begins_with("width="):
			px = int(word.trim_prefix("width="))
	short = "short" in OS.get_cmdline_user_args()
	with_pictures = not out.is_empty()
	_test.call_deferred()


func _test() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "tickets")
	setups = load("res://front/match/match_setup.gd")
	trail = load("res://adventure/trail.gd")
	settings = load("res://front/app/settings.gd")
	await kit.open_game()
	main = kit.main
	if with_pictures:
		DirAccess.make_dir_recursive_absolute(out)
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(px,1080)
	await kit.frames(30)
	var people: Array[int] = [0, 1]
	var players: Node = main.players
	players.sit(0,players._pad(0))
	players.sit(1,players._pad(1))
	var setup: RefCounted = setups.new()
	setup.people = people
	setup.bots.assign([5,7,8,9])
	for n in setups.LEVELS.size():
		setup.arena = n
		await _print(setup,setups.LEVELS[n].id)
	for id: String in ["castle","ball","boss","crown","tick"]:
		setup.mode = StringName(id)
		# Preserve the ordinary arena selection on the three single-map
		# games. The ticket and the match must agree on their destination.
		setup.arena = setups.LEVELS.size() - 1 if id in ["castle","ball","boss"] else 0
		if id=="tick":
			setup.tour = true
		await _print(setup,id)
	setup.tour = false
	var party: RefCounted = load("res://front/party/party.gd").from_lineup(people)
	main.party = party
	party.at = 4
	await _print(party.setup(),"double")
	main.party = null
	for i in 5:
		if i==2:
			players.sit(1,players.halves[0])
		elif i==3:
			players.sit(0,players.halves[0])
			players.sit(1,players.halves[1])
		await _print(trail.setup(i,i!=2,people),trail.STOPS[i].id)
	settings.values.tips = false
	await _print(trail.setup(1,false,people),"quiet")
	setup.mode = &"stand"
	await _print(setup,"last")
	settings.values.tips = true
	kit.check(sent == setups.LEVELS.size() + 13,"every destination prints and clears")
	if not short:
		await _live()
	await kit.finish()


func _print(setup: RefCounted, tag: String) -> void:
	var old := sent
	main._change(_see.bind(setup),setup)
	if with_pictures:
		if tag=="castle":
			await kit.frames(9)
			await _shoot("crossing")
		await kit.until(func() -> bool: return main.wipe.material.get_shader_parameter(&"cover") >= .999)
		await _shoot(tag)
		if tag=="castle":
			await kit.frames(13)
			await _shoot("leaving")
	await kit.until(func() -> bool: return not main.wipe.busy)
	if sent != old+1 or main.wipe._print:
		kit.check(false,"unprinted or left over " + tag)


func _see(setup: RefCounted) -> void:
	var paper: Control = main.wipe._print.get_child(0)
	if paper.venue == setup.place().title and paper.picture and paper.move != &"" and paper.coaching==settings.values.tips:
		sent += 1
	elif not paper.picture:
		print("missing ",paper.venue)


func _live() -> void:
	var players: Node = main.players
	players.stand_all()
	players.sit(0,players._pad(0))
	var setup: RefCounted = setups.new()
	setup.people.assign([0])
	setup.bots.assign([3, 7])
	setup.tour = true
	setup.wins = 2
	setup.arena = setups.next_place()
	main.start_match(setup)
	var printed: String = main.wipe._print.get_child(0).venue
	await kit.until(func() -> bool: return main.game != null and main.game.phase == 3)
	kit.check(main.game.arena.title == printed,"the first one matches")
	# Skip the first nine seconds of automatic rescues for this forced fall.
	main.game.mode.too_soon = 0.
	for fighter: Node in main.game.fighters.slice(1):
		fighter.fall_out()
	if await kit.until(func() -> bool: return main.wipe._print != null):
		printed = main.wipe._print.get_child(0).venue
		kit.check(printed != main.game.arena.title,"the ticket leaves the old level untouched")
		if with_pictures:
			await kit.until(func() -> bool: return main.wipe.material.get_shader_parameter(&"cover") >= .999)
			await _shoot("transfer")
		await kit.until(func() -> bool: return main.game.round_number==2 and main.game.phase==3)
		kit.check(printed == main.game.arena.title,"the Grand Tour arrives at " + printed)
		if with_pictures:
			await _shoot("arrival")
	else:
		kit.check(false,"never travelled")
	main.go(&"restart")
	kit.check(main.wipe.busy and not main.wipe._print,"a quick restart skips the print")
	await kit.until(func() -> bool: return not main.wipe.busy)


func _shoot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("%s.jpg"%label),.961)
