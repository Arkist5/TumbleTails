extends SceneTree
## Time out in the middle of everything, then home, start over or new animals: the game is never left frozen,
## muffled, slow or half in a replay, and the next fight is a good one.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_leaving.gd [-- part=0]     (parts 0 to 3)

const MOMENTS: Array[String] = ["entrance", "countdown", "fight", "sudden death", "slow motion", "round over", "replay opening", "replay", "replay closing", "tour", "podium", "party board"]
const WAYS: Array[StringName] = [&"home", &"restart", &"lineup"]

var kit: RefCounted
var main: Node
var parts := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part := -1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part="):
			part = arg.trim_prefix("part=").to_int()
	kit = load("res://tests/front_kit.gd").new(self, "hunt_leaving%d" % part)
	await kit.open_game()
	main = kit.main
	var turn := 0
	for moment in MOMENTS:
		for way in WAYS:
			turn += 1
			if way == &"restart" and moment in ["podium", "party board"] or part >= 0 and turn % 4 != part:
				continue
			await _try(moment, way)
	await kit.finish()


func _try(moment: String, way: StringName) -> void:
	var what := "%s, then %s" % [moment, way]
	if not await _reach(moment):
		kit.check(false, "%s: got there" % what)
		await _home()
		return
	if main.place == 1:
		# Both at once. A replay takes the first press for itself.
		for press in 6:
			kit.pad_state(JOY_BUTTON_START, true, 0)
			kit.pad_state(JOY_BUTTON_START, true, 1)
			await kit.frames(3)
			kit.pad_state(JOY_BUTTON_START, false, 0)
			kit.pad_state(JOY_BUTTON_START, false, 1)
			await kit.frames(3)
			if kit.page() == "pause" and paused:
				break
			await kit.until(func() -> bool: return not main.wipe.busy, 6.0)
			await kit.seconds(0.4)
		if main.place == 1 and kit.page() != "pause":
			kit.check(false, "%s: time out" % what)
			await _home()
			return
	await kit.seconds(0.3)
	main.go(way)
	var wanted := "" if way == &"restart" else String(way)
	kit.check(await kit.until(func() -> bool: return kit.page() == wanted and not main.wipe.busy, 6.0), "%s: gets there" % what)
	var wrong := []
	await kit.seconds(0.2)
	if paused:
		wrong.append("paused")
	if way != &"restart" and not is_equal_approx(Engine.time_scale, 1.0):
		wrong.append("time runs at %.2f" % Engine.time_scale)
	if way == &"restart":
		await kit.until(func() -> bool: return main.game.phase == 3, 12.0)
		if main.game.phase != 3 or main.game.round_number != 1 or main.game.wins.max() != 0:
			wrong.append("phase %d of round %d, %s" % [main.game.phase, main.game.round_number, main.game.wins])
		wrong.append_array(await _is_alive())
	if main.sound.mixer._muffled:
		wrong.append("muffled")
	if way != &"restart" and (main.game != null or main.view != null):
		wrong.append("the match is still there")
	kit.check(wrong.is_empty(), "%s: all is well %s" % [what, wrong])
	await _home()
	await kit.fight([0, 1], [2], {wins = 1})
	wrong = await _is_alive()
	kit.check(wrong.is_empty(), "%s: and the next fight too %s" % [what, wrong])
	await _home()


## Can player 1 walk, with the fight's own camera and words?
func _is_alive() -> Array:
	var wrong := []
	var me: Node3D = main.game.fighters[0]
	var from: Vector3 = me.center()
	kit.axis(JOY_AXIS_LEFT_X, 1.0 if from.x < main.game.arena.focus().get_center().x else -1.0)
	await kit.seconds(0.6)
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	if me.center().distance_to(from) < 0.4:
		wrong.append("cannot walk: %.2f m" % me.center().distance_to(from))
	if not main.view.current or not main.hud.visible or not main._markers.visible:
		wrong.append("wrong picture")
	if me.process_mode == Node.PROCESS_MODE_DISABLED or main._replay_show.state != 0:
		wrong.append("stuck in a replay")
	if main.sound.mixer._muffled:
		wrong.append("muffled")
	return wrong


func _home() -> void:
	if main.page and main.place == 0 and kit.page() == "home":
		return
	await kit.until(func() -> bool: return not main.wipe.busy, 6.0)
	main.go(&"home")
	await kit.until(func() -> bool: return kit.page() == "home" and not main.wipe.busy, 6.0)


func _reach(moment: String) -> bool:
	match moment:
		"entrance", "countdown":
			var setup: RefCounted = load("res://front/match/match_setup.gd").new()
			setup.people.assign([0, 1])
			setup.bots.assign([2, 3])
			for seat in 2:
				main.players.sit(seat, main.players.call(&"_pad", seat))
			main.start_match(setup)
			var phase := 1 if moment == "entrance" else 2
			return await kit.until(func() -> bool: return main.game != null and main.game.phase == phase and not main.wipe.busy, 12.0)
		"party board":
			for seat in 2:
				main.players.sit(seat, main.players.call(&"_pad", seat))
			main.start_party([0, 1] as Array[int])
			return await kit.until(func() -> bool: return kit.page() == "party" and not main.wipe.busy, 9.0)
	if not await kit.fight([0, 1], [], {wins = 1 if moment == "podium" else 3, tour = moment == "tour", toys = false}):
		return false
	var game: Node = main.game
	await kit.seconds(0.8)
	match moment:
		"fight":
			return true
		"sudden death":
			game.clock = 0.01
			return await kit.until(func() -> bool: return game.sudden, 2.0)
		"podium":
			game.finish_round(game.fighters[0])
			return await kit.until(func() -> bool: return kit.page() == "results" and not main.wipe.busy, 12.0)
		"tour":
			game.finish_round(game.fighters[0])
			return await kit.until(func() -> bool: return game.phase == 0, 12.0)
	# One blow over the edge, as in replay_show.
	var area: AABB = game.arena.focus()
	var victim: Node3D = game.fighters[1]
	victim.spawn(Vector3(area.end.x + 1.5, area.end.y - 1.0, area.get_center().z), 0.0)
	await kit.frames(2)
	victim.take_hit(game.fighters[0], &"dropkick", 16.0, victim.center(), Vector3(1, 0.4, 0).normalized())
	if moment == "slow motion":
		return await kit.until(func() -> bool: return Engine.time_scale < 0.9, 3.0)
	if not await kit.until(func() -> bool: return game.phase == 4, 6.0):
		return false
	if moment == "round over":
		return true
	var show: Node = main._replay_show
	show._wanted = show.moment != null
	var state: int = {"replay opening": 1, "replay": 2, "replay closing": 3}[moment]
	return await kit.until(func() -> bool: return show.state == state, 12.0)
