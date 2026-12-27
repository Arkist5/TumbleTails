extends SceneTree
## Two restless people press everything, everywhere, for as long as asked: on controllers that come and go, on the
## keyboard, in the closet, and with another window in front now and then. Looks for places the game can get stuck in,
## animals that leave the world, things that pile up, and errors.
## "hasty": things also go wrong by themselves, so that matches end sooner and in stranger ways.
## godot --headless --fixed-fps 60 --path . -s tests/monkey.gd -- seed=1 wall=100 [hasty] [only=castle]

const PHASES := ["idle", "intro", "count", "fight", "round over", "done"]

var kit: RefCounted
var main: Node
var dice := RandomNumberGenerator.new()
var held: Array[Dictionary] = [{}, {}]
var seen := {}
var pages_seen := {}
var worst_nodes := 0
var frames := 0
var still := 0
var last_state := ""
var trail: Array[String] = []
var bad := {}
## Controllers that are gone, and the frame they come back.
var gone := {}
var keys_down := {}
var done := {}
var _was_dead := 0
var _hasty := false
var _only := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_hasty = opts.has("hasty")
	_only = opts.get("only", "")
	var number := int(opts.get("seed", "1"))
	kit = load("res://tests/front_kit.gd").new(self, "monkey%d" % number)
	dice.seed = number
	seed(number)
	await kit.open_game()
	main = kit.main
	var until := Time.get_ticks_msec() + int(opts.get("wall", "100")) * 1000
	while Time.get_ticks_msec() < until:
		await process_frame
		frames += 1
		if frames % 6 == 0:
			_play() if _fighting() else _menu()
		if frames % 30 == 0:
			_mischief()
			if _hasty:
				_hurry_on()
			_look()
	for device in 2:
		_let_go(device)
	_keys_up()
	print("played %.0f min of game time" % (frames / 3600.0))
	print("pages ", pages_seen)
	print("games ", seen)
	print("mischief ", done)
	print("most nodes ", worst_nodes, ", orphans ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	kit.check(bad.is_empty(), "nothing went wrong: %s" % bad)
	await kit.finish()


func _fighting() -> bool:
	return main.page == null and main.game != null


func _state() -> String:
	var where: String = kit.page()
	if main.game:
		where += " | %s %s" % [main.game.setup.mode, PHASES[main.game.phase]]
		if main.party:
			where += " party %d" % main.party.at
	return where


func _oops(what: String) -> void:
	if not bad.has(what):
		bad[what] = 0
		print("  OOPS at %.0f s: %s. Before that: %s" % [frames / 60.0, what, " > ".join(trail.slice(-12))])
	bad[what] += 1


func _look() -> void:
	var state := _state()
	if state != last_state:
		last_state = state
		still = 0
		trail.append(state)
	still += 1
	pages_seen[kit.page()] = pages_seen.get(kit.page(), 0) + 1
	# Half seconds without anything changing. No round is longer than three minutes, no menu lasts long for a monkey.
	if still == 2 * 260:
		_oops("stuck in " + state)
	if main.page == null and main.game == null and not main.wipe.busy:
		_oops("nothing on the screen")
	# A seat without anybody on it, in a fight that goes on.
	var dead := false
	if main.game and main.page == null and not paused and not main.wipe.busy and main.game.phase == 3:
		for fighter: Node3D in main.game.fighters:
			var device: RefCounted = null if fighter.is_bot or fighter.seat > 1 else main.players.seats[fighter.seat]
			dead = dead or not fighter.is_bot and (device == null or not device.connected)
	_was_dead = _was_dead + 1 if dead else 0
	if _was_dead == 3:
		_oops("nobody plays one of the animals")
	if paused and main.place != 1 and not main.wipe.busy:
		_oops("the menus are paused")
	if paused and main.page == null and not main.wipe.busy:
		_oops("paused without a page")
	worst_nodes = maxi(worst_nodes, get_node_count())
	if main.game == null:
		return
	var game: Node = main.game
	if game.phase == 3:
		var name := "%s in %s%s" % [game.setup.mode, String(game.arena.scene_file_path).get_file().get_basename(), " (party)" if main.party else ""]
		seen[name] = seen.get(name, 0) + 1
	for fighter: Node3D in game.fighters:
		if not is_instance_valid(fighter):
			_oops("a fighter is gone")
			continue
		var at: Vector3 = fighter.center()
		if not at.is_finite():
			_oops("a fighter is nowhere")
		elif game.phase == 3 and at.length() > 90.0 and not game.fallen.has(fighter) and not game.waiting.has(fighter):
			_oops("a fighter is far away and still in")


## Everything two people do without pressing a button on a controller.
func _mischief() -> void:
	for id: int in gone.keys():
		if frames > gone[id]:
			gone.erase(id)
			Input.joy_connection_changed.emit(id, true)
	var roll := dice.randf()
	if roll < 0.004 and gone.size() < 2:
		var id := dice.randi() % 2
		if not gone.has(id):
			gone[id] = frames + dice.randi_range(20, 900)
			_count("unplugged on %s" % (kit.page() if kit.page() else "the fight"))
			_let_go(id)
			Input.joy_connection_changed.emit(id, false)
	elif roll < 0.008:
		_count("looked away")
		main.pause_when_away = true
		main.players.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await create_timer(dice.randf_range(0.02, 1.5), true).timeout
		if is_instance_valid(main):
			main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	elif roll < 0.012 and _fighting():
		# Both at once.
		_count("both on Start")
		for device in 2:
			_tap(JOY_BUTTON_START, device)


## Somebody drops out of the world, time runs out, a goal goes in, the boss gives up. In any order, on any tick.
func _hurry_on() -> void:
	var game: Node = main.game
	if game == null or game.phase != 3 or main.wipe.busy or paused or game.mode.round_time - game.clock < 5.0 and game.setup.mode != &"ball":
		return
	var roll := dice.randf()
	var living: Array = game.living()
	if game.setup.mode == &"ball" and roll < 0.12 and game.mode.stage == 1:
		game.mode._goal(dice.randi() % 2)
	elif game.setup.mode == &"boss" and roll < 0.04:
		if dice.randf() < 0.5:
			game.mode._on_beaten(game.fighters[0])
		else:
			game.mode._lose_heart(game.fighters[0])
			game.mode.hearts = mini(game.mode.hearts, 1)
	elif roll < 0.10 and living:
		living[dice.randi() % living.size()].fall_out()
	elif roll < 0.115:
		_count("everybody at once")
		for fighter: Node in living:
			fighter.fall_out()
	elif roll < 0.13:
		_count("time ran out")
		game.clock = minf(game.clock, 0.5)


func _count(what: String) -> void:
	done[what] = done.get(what, 0) + 1


func _keys_up() -> void:
	for code: Key in keys_down:
		kit.key_state(code, false)
	keys_down.clear()


## The left and the right half of the keyboard, whoever sits there.
func _keyboard() -> void:
	var codes := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE, KEY_F, KEY_F, KEY_G, KEY_H, KEY_E, KEY_X, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_I, KEY_J, KEY_J, KEY_K, KEY_L, KEY_O, KEY_B]
	var code: Key = codes[dice.randi() % codes.size()]
	if keys_down.has(code):
		keys_down.erase(code)
		kit.key_state(code, false)
	else:
		keys_down[code] = true
		kit.key_state(code, true)


func _tap(button: JoyButton, device: int) -> void:
	if gone.has(device):
		return
	kit.pad_state(button, true, device)
	await process_frame
	await process_frame
	kit.pad_state(button, false, device)


func _menu() -> void:
	for device in 2:
		_let_go(device)
	var device := 0 if dice.randf() < 0.65 else 1
	var roll := dice.randf()
	var page: String = kit.page()
	_keys_up()
	if page == "lineup" and dice.randf() < 0.25:
		# Into the closet, and about in it.
		for pick in main.page.picks:
			if pick.closet.is_open():
				_count("in the closet")
		_tap([JOY_BUTTON_Y, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_X][dice.randi() % 5], device)
		return
	if page == "place" and dice.randf() < (0.8 if _hasty else 0.3):
		load("res://front/app/settings.gd").lineup.mode = ["stand", "crown", "tick", "ball", "boss", "castle", "party", "party"][dice.randi() % 8] if _only == "" else _only
		if _hasty:
			load("res://front/app/settings.gd").lineup.wins = 1
			load("res://front/app/settings.gd").lineup.bots = [0, 1, 3, 5, 7][dice.randi() % 5]
			load("res://front/app/settings.gd").lineup.teams = dice.randf() < 0.4
	# Leaving the game is the one thing that works for sure.
	var leaves: bool = page == "home" and main.page.at == main.page.stops.size() - 1
	if roll < 0.42 and not leaves:
		_tap(JOY_BUTTON_A, device)
	elif roll < 0.84 or leaves:
		_tap([JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT][0 if leaves else dice.randi() % 4], device)
	elif roll < 0.90:
		_tap(JOY_BUTTON_B, device)
	elif roll < 0.96:
		_tap([JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER][dice.randi() % 5], device)
	else:
		kit.key([KEY_SPACE, KEY_ESCAPE, KEY_ENTER, KEY_F, KEY_LEFT, KEY_RIGHT][dice.randi() % 6] if not leaves else KEY_UP)


func _play() -> void:
	if dice.randf() < 0.5:
		_keyboard()
	for device in 2:
		if gone.has(device):
			continue
		var roll := dice.randf()
		if roll < 0.10:
			# Mostly towards the middle, so a round has a chance to last.
			var way := Vector2.from_angle(dice.randf() * TAU)
			if main.game.fighters.size() > device and dice.randf() < 0.55:
				var from: Vector3 = main.game.fighters[device].center()
				way = Vector2(-from.x, -from.z).normalized()
			kit.axis(JOY_AXIS_LEFT_X, way.x, device)
			kit.axis(JOY_AXIS_LEFT_Y, way.y, device)
		elif roll < 0.34:
			_tap([JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B][dice.randi() % 5], device)
		elif roll < 0.40:
			var button: JoyButton = [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_X][dice.randi() % 3]
			var down: bool = not held[device].get(button, false)
			held[device][button] = down
			kit.pad_state(button, down, device)
		elif roll < 0.43:
			_tap([JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT][dice.randi() % 4], device)
		elif roll < 0.4315:
			_tap(JOY_BUTTON_START, device)


func _let_go(device: int) -> void:
	for button: JoyButton in held[device]:
		if held[device][button]:
			kit.pad_state(button, false, device)
	held[device].clear()
	kit.axis(JOY_AXIS_LEFT_X, 0.0, device)
	kit.axis(JOY_AXIS_LEFT_Y, 0.0, device)
