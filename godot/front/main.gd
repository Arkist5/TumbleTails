class_name Main
extends Node
## Opens the game and moves between its places: home, line-up, fight, podium, and back.

enum Place { MENU, FIGHT, PODIUM }

var players := Players.new()
var tempo := Tempo.new()
var sound := Sound.new()
var stage := Stage.new()
var effects := Effects.new(tempo)
var wipe := Wipe.new()
var steady := Steady.new()
var hud := Hud.new()
var book := StickerBook.new()
var honours := Honours.new()
var passport := Passport.new()
var toast := StickerToast.new()
var subtitles := preload("res://front/ui/subtitles.gd").new()
var place := Place.MENU
var game: Match
var view: FightCamera
## The party mix that is going on, if one is.
var party: Party
## On big maps with two people.
var split: SplitView
var page: Screen
var pages: Dictionary[StringName, Screen] = {}

var _ui := CanvasLayer.new()
var _over := CanvasLayer.new()
var _veil := ColorRect.new()
var _veil_amount := 0.0
var _markers: Markers
var dials := CameraDials.new()
var _replay_show: Replay
var _ticket := ReelTicket.new()
var _results: Screen
## Films and tests run behind other windows.
var pause_when_away := true
var _interrupted_pause := false
## Another window is in front, and the fight has not been paused for it yet.
var _away := false
var _prepared := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## The opening can switch to the saved window mode while the menu is
## still off stage. Direct starts (including tests) follow the same path.
func prepare_window(window: Window) -> void:
	if _prepared:
		return
	_prepared = true
	if Bench.wanted() and OS.get_cmdline_user_args().has("highlights"):
		Settings.file = "user://bench_highlights.cfg"
	elif Bench.wanted() and OS.get_cmdline_user_args().has("trail"):
		Settings.file = "user://bench_trail.cfg"
	elif Preview.wanted() >= 0:
		Preview.open_save()
	Settings.read()
	Settings.apply_picture(window)


func _ready() -> void:
	get_tree().auto_accept_quit = false
	prepare_window(get_window())
	_ui.layer = 5
	_over.layer = 20
	effects.process_mode = Node.PROCESS_MODE_PAUSABLE
	for part: Node in [players, tempo, sound, stage, effects, steady, book, _ui, _over]:
		add_child(part)
	honours.read(book)
	passport.read()
	Preview.pack(passport)
	honours.travelled(passport)
	stage.effects = effects
	stage.beat = sound.music.beat
	add_child(Rumble.new(players))
	_ui.add_child(hud)
	dials.players = players
	dials.sound = sound
	_ui.add_child(dials)
	hud.players = players
	effects.names = hud.names
	hud.hide()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.material = ShaderMaterial.new()
	_veil.material.shader = load("res://front/ui/veil.gdshader")
	_veil.hide()
	_ui.add_child(_veil)
	_make_pages()
	toast.sound = sound
	toast.players = players
	toast.hold = func() -> bool:
		# Don't obscure the shared objective or let a sticker interrupt
		# a chapter hint. It gets its turn beside the travellers at home.
		if place == Place.FIGHT and game and game.mode is Expedition:
			return true
		return wipe.busy or page is ReelScreen or (is_instance_valid(_replay_show) and _replay_show.state != Replay.State.OFF)
	_ticket.players = players
	_ticket.open.connect(func() -> void: go(&"reel"))
	_ui.add_child(_ticket)
	_over.add_child(toast)
	_over.add_child(subtitles)
	subtitles.listen(sound.announcer, hud, func() -> Screen: return page)
	_over.add_child(wipe)
	book.earned_one.connect(toast.show_one)
	players.menu.connect(_on_menu)
	players.lost.connect(_on_lost)
	players.found.connect(_on_found)
	enter_menu(&"home")
	sound.announcer.say.call_deferred("title_christmas" if Snow.is_time() else "title", 1)
	if Bench.wanted():
		var bench := Bench.new()
		bench.main = self
		add_child(bench)


func _make_pages() -> void:
	var made := {&"home": HomeScreen.new(), &"lineup": LineupScreen.new(), &"place": PlaceScreen.new(), &"settings": SettingsScreen.new(), &"guide": GuideScreen.new(), &"pause": PauseScreen.new(), &"lost": LostScreen.new(), &"results": ResultsScreen.new(), &"stickers": StickerScreen.new(), &"party": PartyScreen.new()}
	made[&"honours"] = TrophyRoom.new()
	made[&"practice"] = preload("res://front/practice/practice.gd").new()
	made[&"chart"] = ChartScreen.new()
	made[&"postcard"] = preload("res://adventure/chart/photo_booth.gd").new()
	made[&"chapter_end"] = ChapterEnd.new()
	made[&"reel"] = ReelScreen.new()
	for name: StringName in made:
		var screen: Screen = made[name]
		screen.name = String(name)
		screen.sound = sound
		screen.players = players
		screen.hide()
		screen.leave.connect(go)
		pages[name] = screen
		_ui.add_child(screen)
	(pages[&"home"] as HomeScreen).book = book
	(pages[&"home"] as HomeScreen).honours = honours
	(pages[&"honours"] as TrophyRoom).honours = honours
	(pages[&"reel"] as ReelScreen).cover = wipe
	(pages[&"stickers"] as StickerScreen).book = book
	var lineup: LineupScreen = pages[&"lineup"]
	var chart: ChartScreen = pages[&"chart"]
	pages[&"postcard"].stage = stage
	pages[&"postcard"].cover = wipe
	pages[&"practice"].cover = wipe
	pages[&"practice"].effects = effects
	pages[&"guide"].cover = wipe
	pages[&"guide"].passport = passport
	chart.passport = passport
	chart.depart.connect(start_match)
	var landing: ChapterEnd = pages[&"chapter_end"]
	landing.passport = passport
	landing.stage = stage
	var where: PlaceScreen = pages[&"place"]
	where.start.connect(func(setup: MatchSetup) -> void:
		if Settings.lineup.mode == "party":
			start_party(setup.people)
		else:
			start_match(setup))
	lineup.chosen.connect(func(animals: Array[int]) -> void:
		if lineup.adventure:
			chart.crew = animals
			go(&"chart")
		else:
			where.animals = animals
			go(&"place"))
	lineup.shown.connect(stage.show_picks)
	var lost: LostScreen = pages[&"lost"]
	lost.rejoined.connect(func(seat: int) -> void: _seat_filled(players.seats[seat]))
	lost.give_to_bot.connect(_give_to_bot)


# ---- Getting around ---------------------------------------------------------------------

## A page asks to go somewhere.
func go(to: StringName) -> void:
	# A second request can arrive in the frame in which the curtain starts.
	if wipe.busy:
		return
	match to:
		&"quit":
			close_game()
		&"resume":
			_carry_on()
		&"camera":
			_carry_on()
			if not get_tree().paused:
				dials.open()
		&"restart":
			_change(func() -> void:
				_replay_show.close()
				resume()
				game.restart()
				view.cut()
				_check_devices())
		&"rematch":
			var setup := game.setup
			if (setup.surprise or setup.tour) and MatchSetup.ready_levels().size() > 1:
				var there := MatchSetup.next_place()
				_change(_replay.bind(there), setup, there)
			else:
				_change(_replay)
		&"reel":
			if place == Place.PODIUM and _ticket.visible and page:
				_change(_open_reel)
		&"reel_back":
			if page is ReelScreen:
				_change(_close_reel)
		&"party_next":
			var next := party.setup()
			_change(_next_game.bind(next), next)
		&"party_again":
			_change(func() -> void:
				party.deal()
				_end_match()
				_open_party())
		&"chart":
			_change(_open_chart)
		&"postcard":
			if page==pages[&"chart"] and passport.cleared(Trail.PARTY) and not page.crew.is_empty():
				_change(_open_postcard)
		&"home", &"lineup", &"crew", &"adventure":
			if to == &"adventure":
				var chart: ChartScreen = pages[&"chart"]
				chart.chapter = passport.next_stop()
				chart.hard = false
			var joining := to != &"home"
			(pages[&"lineup"] as LineupScreen).adventure = to in [&"adventure", &"crew"]
			var target := &"lineup" if joining else &"home"
			if page == pages[&"honours"] or page == pages[&"chart"]:
				_change(func() -> void:
					if not joining:
						players.stand_all()
					enter_menu(target))
				return
			if place == Place.MENU:
				if joining and players.count() == 0:
					players.sit(0, players.latest)
				if not joining:
					players.stand_all()
				party = null
				_show_page(target)
				stage.fly_to(target)
			else:
				_change(func() -> void:
					_end_match()
					party = null
					if not joining:
						players.stand_all()
					enter_menu(target))
		&"place":
			_show_page(to)
		&"honours":
			_change(func() -> void:
				stage.exit()
				toast.clear()
				_show_page(to))
		&"stickers":
			# They are all in there.
			toast.clear()
			_show_page(to)
		&"practice":
			if page == pages[&"guide"] and place == Place.MENU and not game:
				var wanted := (page as GuideScreen).lesson()
				if wanted >= 0:
					pages[&"practice"].choice = wanted
				_change(func() -> void:
					stage.exit()
					book.follow(null)
					_show_page(to)
					effects.hush(false))
		&"leave_practice":
			if page == pages[&"practice"]:
				_change(func() -> void:
					_show_page(&"guide")
					book.follow(null)
					tempo.clear()
					stage.enter()
					stage.cut_to(&"home"))
		&"settings", &"guide", &"pause":
			if to == &"pause" and page == pages[&"lost"]:
				_pause_card(players.latest)
				return
			if to != &"pause":
				pages[to].set(&"from_pause", place == Place.FIGHT)
			if to == &"guide":
				(pages[to] as GuideScreen).prepare(game if place==Place.FIGHT else null)
			if to == &"pause" and page == pages[&"guide"]:
				(pages[to] as PauseScreen).returning = true
			_show_page(to)


func enter_menu(to: StringName) -> void:
	place = Place.MENU
	get_tree().paused = false
	tempo.clear()
	stage.enter()
	stage.cut_to(to)
	hud.hide()
	sound.menu_music()
	toast.clear()
	_show_page(to)


func _open_postcard() -> void:
	var chart: ChartScreen = pages[&"chart"]
	pages[&"postcard"].invite(chart.crew, passport.perfect())
	sound.music.play("music_wish")
	_show_page(&"postcard")


func _open_chart() -> void:
	if game:
		var trip := game.mode as Expedition
		if trip:
			var chart: ChartScreen = pages[&"chart"]
			chart.crew = game.setup.people.duplicate()
			chart.chapter = (page as ChapterEnd).next if page is ChapterEnd else trip.chapter
			chart.hard = trip.hard and chart.chapter == trip.chapter
		_end_match()
	place = Place.MENU
	party = null
	get_tree().paused = false
	tempo.clear()
	stage.exit()
	toast.clear()
	sound.menu_music("music_chart")
	_show_page(&"chart")


func start_party(animals: Array[int]) -> void:
	party = Party.from_lineup(animals)
	_change(_open_party)


## The board before the first game.
func _open_party() -> void:
	place = Place.MENU
	toast.clear()
	(pages[&"party"] as PartyScreen).party = party
	stage.enter()
	_party_podium(true)
	stage.cut_to(&"party")
	sound.menu_music()
	_show_page(&"party")
	sound.announcer.say("party_start", 2, 0.4)


func _next_game(setup: MatchSetup) -> void:
	if game:
		_end_match()
		# The old match leaves at the end of this frame.
		await get_tree().process_frame
	_enter_match(setup)


func start_match(setup: MatchSetup) -> void:
	_change(_enter_match.bind(setup), setup)


func _enter_match(setup: MatchSetup) -> void:
	_show_page(&"")
	toast.clear()
	stage.exit()
	place = Place.FIGHT
	toast.top = StickerToast.HIGH
	game = Match.new()
	game.players = players
	game.tempo = tempo
	var follows := FollowCamera.is_wanted(setup)
	MovesCard.camera = follows
	view = FollowCamera.new() if follows and setup.people.size() == 1 else FightCamera.new()
	view.game = game
	view.tempo = tempo
	game.camera = view
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	add_child(view)
	view.make_current()
	hud.follow(game, view)
	sound.follow(game)
	_replay_show = Replay.new()
	_replay_show.view = view
	_replay_show.effects = effects
	_replay_show.tempo = tempo
	_replay_show.hud = hud
	_replay_show.sound = sound
	add_child(_replay_show)
	_replay_show.follow(game)
	book.follow(game)
	game.final_blow.spotted.connect(_on_final_blow)
	game.finished.connect(_on_finished)
	game.retired.connect(func(fighter: Fighter) -> void:
		if fighter.center().y > game.arena.kill_height + 2.0:
			effects.poof(fighter.center())
		else:
			var where := fighter.center()
			where.y = game.arena.focus().position.y - 0.4
			effects.ring_out(where, Look.of(fighter), not fighter.is_bot))
	game.phase_changed.connect(_on_phase)
	game.travel.connect(_travel)
	game.begin(setup)
	if game.mode is Expedition:
		(game.mode as Expedition).music_changed.connect(sound.music.play)
	if view is FollowCamera:
		view.whom = game.fighters[0]
	# Whoever left during an earlier game is still played by a bot.
	for seat in mini(setup.people.size(), players.seats.size()):
		if players.seats[seat] == null and players.count() > 0:
			game.hand_to_bot(seat)
	effects.warm_up("".join(game.fighters.map(game.name_of)))
	_check_devices.call_deferred()
	_markers = Markers.new()
	add_child(_markers)
	_markers.follow(game)
	_replay_show.markers = _markers
	if SplitView.is_wanted(game):
		split = SplitView.new(game, view)
		split.replay = _replay_show
		add_child(split)
	elif game.mode.roams and not view is FollowCamera:
		view.nearest = 13.0
	hud.show()
	_settle_in()


func pause(by: Device = null) -> void:
	if _replay_show and _replay_show.is_on():
		_replay_show.skip()
		return
	if place != Place.FIGHT or get_tree().paused or wipe.busy or game.phase == Match.Phase.DONE:
		return
	dials.close()
	get_tree().paused = true
	sound.ui("pause", 0.6)
	sound.mixer.muffle(true)
	_pause_card(by)


## A reconnect is already paused. It still needs the current match, the
## right chapter exit and the controls of the returning player.
func _pause_card(by: Device) -> void:
	var card: PauseScreen = pages[&"pause"]
	card.who = by
	card.game = game
	if by:
		players.latest = by
	_show_page(&"pause")


func resume() -> void:
	if place != Place.FIGHT:
		return
	tempo.resume()
	get_tree().paused = false
	sound.mixer.muffle(false)
	players.settle(true)
	_show_page(&"")


func _change(what: Callable, opening: MatchSetup = null, stop := -1) -> void:
	if wipe.busy:
		return
	sound.mixer.play("whiff", 0.4, &"ui", Vector3.INF, 0.6)
	var card: Control
	if opening:
		var to := stop if stop >= 0 else opening.arena
		card = preload("res://front/ui/travel_ticket.gd").new(opening, players, to, party.at if party else -1)
	wipe.swap(what, card)


func _show_page(to: StringName) -> void:
	if to == &"reel":
		subtitles.clear()
	if page:
		page.close()
	page = pages.get(to)
	effects.hush(page != null)
	_ticket.offer(_replay_show.reel.clips.size() if place == Place.PODIUM and to in [&"results", &"party", &"chapter_end"] and _replay_show else 0)
	if page:
		page.open()


## Lend the reel the screen. Keep the standings, gifts, awards, cursor
## and the cast on the podium exactly as they were.
func _open_reel() -> void:
	_results = page
	_results.hide()
	_ticket.offer(0)
	stage.exit()
	var screen: ReelScreen = pages[&"reel"]
	page = screen
	screen.player = _replay_show
	screen.open()


func _close_reel() -> void:
	page.close()
	stage.enter()
	page = _results
	_results = null
	page.show()
	_ticket.offer(_replay_show.reel.clips.size())
	players.quiet(0.3)


func _replay(there := -1) -> void:
	toast.clear()
	if there >= 0:
		var setup := game.setup
		_end_match()
		# The old match leaves at the end of this frame.
		await get_tree().process_frame
		setup.arena = there
		_enter_match(setup)
		return
	stage.exit()
	effects.clear()
	place = Place.FIGHT
	toast.top = StickerToast.HIGH
	_show_page(&"")
	game.show()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	_markers.show()
	view.make_current()
	view.cut()
	hud.show()
	sound.game = game
	sound.arena_music(game.arena)
	if game.mode is Expedition:
		for fighter in (game.mode as Expedition).team:
			fighter.skin.wear(Closet.outfit(fighter.seat))
	game.rematch()
	_check_devices()


## The grand tour's next stop.
func _travel() -> void:
	var touring := game
	while wipe.busy or get_tree().paused:
		await get_tree().process_frame
	# Somebody may have gone home while we waited.
	if game != touring or place != Place.FIGHT:
		return
	var there := MatchSetup.next_place()
	_change(func() -> void:
		_replay_show.close()
		effects.clear()
		tempo.clear()
		game.move_to(there)
		view.cut()
		_settle_in(), game.setup, there)


## Whatever has to know which arena this is.
func _settle_in() -> void:
	steady.excuse()
	Settings.apply_quality(get_viewport())
	sound.arena_music(game.arena)
	sound.announcer.say(Announcer.venue(game.arena.title), 2, 0.6)


func _end_match() -> void:
	steady.countdown(false)
	dials.close()
	MovesCard.camera = false
	get_tree().paused = false
	tempo.clear()
	effects.clear()
	hud.hide()
	hud.game = null
	sound.game = null
	if _replay_show:
		_replay_show.close()
	for part: Node in [split, _replay_show, game, view, _markers]:
		if part:
			part.queue_free()
	game = null
	view = null
	_markers = null
	_replay_show = null
	split = null


# ---- Things that happen -----------------------------------------------------------------

## C, or the View button of a controller.
func _view_button() -> void:
	if page is ChartScreen:
		go(&"postcard")
		return
	if page and page==pages.get(&"postcard"):
		page.press(&"album",players.latest)
		return
	if place != Place.FIGHT or page or not MovesCard.camera:
		return
	if game == null or game.is_over() or get_tree().paused or _replay_show and _replay_show.is_on():
		return
	if dials.is_open():
		dials.close()
	else:
		dials.open()
	sound.ui("toggle", 0.5)


func _on_menu(action: StringName, device: Device) -> void:
	if wipe.busy:
		return
	if action == &"view":
		_view_button()
	elif _ticket.visible and action == &"more":
		go(&"reel")
	elif page:
		page.press(action, device)
	elif place == Place.FIGHT and not (_replay_show and _replay_show.is_on()):
		if action == &"pause":
			pause(device)
		elif action == &"ok" and game:
			game.hurry()


func _on_final_blow(loser: Fighter, _by: Fighter) -> void:
	view.push_in(loser, 0.75)
	hud.hush()
	sound.mixer.muffle(true)
	get_tree().create_timer(1.0, true, false, true).timeout.connect(func() -> void:
		if not get_tree().paused:
			sound.mixer.muffle(false))
	sound.crowd("crowd_gasp", 0.6, 0.0, true)


func _on_phase(phase: Match.Phase) -> void:
	steady.countdown(phase == Match.Phase.COUNT)
	if phase == Match.Phase.INTRO:
		toast.top = StickerToast.HIGH
		dials.close()
		view.cut()
	elif phase == Match.Phase.ROUND_OVER:
		# Leave the result banner clear even when the last hit earns a sticker.
		toast.top = StickerToast.LOW
		dials.close()
		var left := game.living()
		if left.size() == 1 and not game.lost:
			view.push_in(left[0], 1.9)
			effects.confetti(left[0].center() + Vector3.UP * 3.5, 60, 3.0)
			if game.winner:
				effects.cannons(left[0].center(), 220)


func _on_finished() -> void:
	dials.close()
	_change(func() -> void:
		_replay_show.close()
		# A controller may have gone away while the curtain closed.
		get_tree().paused = false
		sound.mixer.muffle(false)
		place = Place.PODIUM
		toast.top = StickerToast.PARTY if party else StickerToast.LOW
		hud.hide()
		game.hide()
		_markers.hide()
		_replay_show.plan_reel()
		game.process_mode = Node.PROCESS_MODE_DISABLED
		tempo.clear()
		effects.clear()
		if party:
			_show_standings()
			honours.record(game)
			toast.prizes(honours.just_won)
			return
		if game.mode is Expedition:
			_land(game.mode as Expedition)
			return
		honours.record(game)
		toast.prizes(honours.just_won)
		var ranked := _podium_order()
		var order: Array[int] = []
		var outfits: Array[Dictionary] = []
		for fighter in ranked:
			order.append(fighter.animal)
			outfits.append(fighter.skin.outfit)
		stage.enter()
		var together: bool = Modes.named(game.setup.mode).sides == "together"
		stage.show_podium(order, outfits, game.lost, together)
		stage.cut_to(&"podium_close")
		stage.fly_to(&"podium")
		var results: ResultsScreen = pages[&"results"]
		results.fill(game)
		_unwrap(results.gift)
		# Somebody is still mashing punch: let them see who won first.
		players.quiet(0.7)
		_show_page(&"results")
		sound.music.play("music_menu")
		sound.ambience.play("")
		if not game.lost:
			sound.podium(order[0], order[-1] if order.size() > 1 and not together else -1))


func _land(trip: Expedition) -> void:
	trip.record(passport)
	honours.record(game, passport)
	toast.prizes(honours.just_won)
	stage.enter()
	(pages[&"chapter_end"] as ChapterEnd).fill(trip)
	stage.cut_to(&"podium_close")
	stage.fly_to(&"podium")
	players.quiet(0.7)
	_show_page(&"chapter_end")
	sound.music.play("music_wish" if stage.feast else "music_chart")
	sound.ambience.play("")
	if trip.success:
		sound.podium(trip.team[0].animal, -1)


## Between the games of a party: the leaders on the steps, the stars on the board.
func _show_standings() -> void:
	party.score(game)
	stage.enter()
	var order := _party_podium(false)
	stage.cut_to(&"podium_close")
	stage.fly_to(&"party")
	var board: PartyScreen = pages[&"party"]
	board.party = party
	_unwrap(board.gift)
	players.quiet(0.7)
	_show_page(&"party")
	sound.music.play("music_menu")
	sound.ambience.play("")
	if party.over():
		sound.podium(order[0], order[-1] if order.size() > 1 else -1)
		sound.announcer.say("party_over", 3, 0.5)
		book.party_over(party)
	else:
		sound.crowd("applause", 0.45, 0.2, true)
		sound.announcer.say("party_final" if party.is_finale() else "party_next", 2)
		if not party.is_finale():
			sound.announcer.say("mode_" + String(party.games[party.at].mode), 2, 4.2)


func _party_podium(together: bool) -> Array[int]:
	var order: Array[int] = []
	var outfits: Array[Dictionary] = []
	for seat in party.standings():
		order.append(party.animal(seat))
		outfits.append(party.outfit(seat))
	stage.show_podium(order, outfits, false, together)
	return order


## A present for a finished game, as long as there is something left to give.
func _unwrap(card: GiftCard) -> void:
	card.fill(Closet.unwrap(), stage.gift_foot)
	if card.piece:
		stage.show_gift(card.piece)


func _podium_order() -> Array[Fighter]:
	var ranked := game.standings()
	if game.setup.teams:
		# The winning side stands on the steps together.
		ranked.sort_custom(func(a: Fighter, b: Fighter) -> bool:
			return a.team == game.winner.team and b.team != game.winner.team)
	return ranked


## A controller can also go to sleep on the way into a fight.
func _check_devices() -> void:
	for seat in players.seats.size():
		if players.seats[seat] and not players.seats[seat].connected:
			_on_lost(seat)


func _on_lost(seat: int, resuming := false) -> void:
	if place != Place.FIGHT:
		return
	if page != pages[&"lost"]:
		_interrupted_pause = not resuming and get_tree().paused and page != null
	dials.close()
	get_tree().paused = true
	sound.mixer.muffle(true)
	sound.ui("pause", 0.6)
	(pages[&"lost"] as LostScreen).seat = seat
	_show_page(&"lost")


func _on_found(seat: int) -> void:
	if page == pages[&"lost"] and (pages[&"lost"] as LostScreen).seat == seat:
		_pause_card(players.seats[seat])


func _seat_filled(by: Device) -> void:
	if _interrupted_pause:
		_pause_card(by)
	else:
		_carry_on()


func _give_to_bot(seat: int) -> void:
	players.sit(seat, null)
	game.hand_to_bot(seat)
	_seat_filled(players.latest)


## Back to the fight, unless the other controller is missing too.
func _carry_on() -> void:
	for seat in players.seats.size():
		if players.seats[seat] and not players.seats[seat].connected:
			_on_lost(seat, true)
			return
	resume()


## Let the audio thread retire its last buffers after all players have left
## the tree. Quitting on the same frame can leave the final MP3s in use.
func close_game() -> void:
	if is_queued_for_deletion():
		return
	if _replay_show:
		_replay_show.close()
	var tree := get_tree()
	# Keep automatic closing off for the whole OS close event. Otherwise
	# the engine can quit with the last music buffer still playing.
	queue_free()
	_finish_quit(tree)


static func _finish_quit(tree: SceneTree) -> void:
	# Audio uses wall time, including with a fixed frame rate or paused play.
	# The static coroutine survives the removal of Main and its audio nodes.
	await tree.process_frame
	var until := Time.get_ticks_msec() + 115
	while Time.get_ticks_msec() < until:
		if DisplayServer.get_name() == "headless":
			OS.delay_msec(8)
		await tree.process_frame
	tree.quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		close_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_away = pause_when_away
		if _away:
			dials.close()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false


func _process(delta: float) -> void:
	var step := Tempo.real(delta)
	# As soon as it can: a replay and the curtain come first.
	if _away and place == Place.FIGHT and page == null and not wipe.busy and not (_replay_show and _replay_show.is_on()):
		_away = false
		pause()
	if _away and page == pages[&"practice"] and not wipe.busy:
		_away = false
		page.choices()
	steady.busy = place == Place.FIGHT and game != null and game.phase == Match.Phase.FIGHT and not get_tree().paused
	var wanted := 1.0 if get_tree().paused and place == Place.FIGHT else (0.45 if page == pages.get(&"settings") or page == pages.get(&"guide") or page == pages.get(&"stickers") else 0.0)
	_veil_amount = move_toward(_veil_amount, wanted, step * 6.0)
	_veil.visible = _veil_amount > 0.01
	(_veil.material as ShaderMaterial).set_shader_parameter(&"amount", _veil_amount)
	var on_mouse := Input.mouse_mode
	var fighting := place == Place.FIGHT and page == null
	var on_pad := players.latest.is_pad() and not players.pointer_active
	var want_mouse := Input.MOUSE_MODE_HIDDEN if fighting or on_pad else Input.MOUSE_MODE_VISIBLE
	if on_mouse != want_mouse:
		Input.mouse_mode = want_mouse
