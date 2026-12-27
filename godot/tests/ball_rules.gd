extends SceneTree
## The rules of Paw Ball, one by one, with the ball put where it is needed.
## godot --headless --fixed-fps 60 --path godot -s tests/ball_rules.gd -- [part=goals|sides|feel]

const PLAY := 1
const RADIUS := 0.78

var kit: RefCounted
var game: Node
var mode: Node
var ball: RigidBody3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part := "goals"
	for arg in OS.get_cmdline_user_args():
		part = arg.get_slice("=", 1)
	kit = load("res://tests/front_kit.gd").new(self, "ball_rules_" + part)
	await kit.open_game()
	match part:
		"goals": await _goals()
		"sides": await _sides()
		"feel": await _feel()
	await kit.finish()


## A match with nobody thinking: two pads nobody touches, and bots with their brains out.
func _open(people: Array, bots: Array, options := {}) -> void:
	options.merge({mode = &"ball", wins = 3})
	kit.check(await kit.fight(people, bots, options), "a match with %d people and %d bots" % [people.size(), bots.size()])
	game = kit.main.game
	mode = game.mode
	ball = mode.ball


func _playing() -> bool:
	return await kit.until(func() -> bool: return mode.stage == PLAY, 6.0)


func _shoot(way: float, by: Node3D) -> void:
	ball.place(Vector3(way * 9.4, 1.0, 0), Vector3(way * 14.0, 0.5, 0))
	if by:
		ball.note(by)


func _goals() -> void:
	await _open([0, 1], [])
	game.bots.clear()
	kit.check(await _playing(), "the ball drops")
	var goals := [0]
	root.get_node("Bus").connect(&"mode_moment", func(id: StringName, _at: Vector3, _power: float) -> void: goals[0] += int(id == &"goal"))
	var one: Node3D = game.fighters[0]
	var two: Node3D = game.fighters[1]
	kit.check(one.team == 0 and two.team == 1, "P1 and P2 on opposite sides")
	var clock: float = game.clock
	_shoot(1.0, one)
	await kit.seconds(1.2)
	kit.check(mode.score == [1, 0] and goals[0] == 1, "a goal counts, once: %s" % [mode.score])
	kit.check(mode.goals_made[0].by == one and not mode.goals_made[0].own, "and it is P1's")
	kit.check(clock - game.clock < 1.0, "the clock waits while they celebrate")
	kit.check(await _playing(), "play goes on")
	await kit.frames(2)
	kit.check(Vector2(ball.global_position.x, ball.global_position.z).length() < 0.5 and ball.last_by == null, "with the ball in the middle, nobody's")
	_shoot(1.0, two)
	await kit.seconds(0.8)
	kit.check(mode.score == [2, 0] and mode.goals_made[1].own and mode.goal_word == "OWN GOAL!", "an own goal counts for the others: %s" % mode.goal_line)
	await _playing()
	# Over the bar is no goal.
	ball.place(Vector3(9.6, 4.4, 0), Vector3(12, 1, 0))
	await kit.seconds(1.5)
	kit.check(mode.score == [2, 0], "over the bar is no goal")
	kit.check(absf(ball.global_position.x) < 11.6, "and the ball stays in the park (x %.1f)" % ball.global_position.x)
	# Falling out.
	var fell := [0]
	root.get_node("Bus").connect(&"fell_out", func(_who: Node, _by: Node) -> void: fell[0] += 1)
	two.spawn(Vector3(0, 0.3, 8.6), 0.0)
	await kit.until(func() -> bool: return fell[0] > 0, 3.0)
	kit.check(fell[0] == 1 and game.fallen.has(two), "over the edge is out")
	var frames := 0
	while game.fallen.has(two) and frames < 300:
		await process_frame
		frames += 1
	kit.check(absf(frames / 60.0 - 2.0) < 0.35, "and back after %.1f s" % (frames / 60.0))
	await kit.frames(3)
	kit.check(two.center().x > 3.0 and ParkMap.room(two.center()) > 0.5, "on their own half")
	# Time.
	_shoot(-1.0, two)
	await kit.seconds(0.6)
	await _playing()
	_shoot(-1.0, two)
	await kit.seconds(0.6)
	kit.check(mode.score == [2, 2] and game.winner == null, "two each")
	await _playing()
	ball.place(Vector3(0, 1, 0))
	game.clock = 0.05
	await kit.seconds(0.5)
	kit.check(mode.golden and game.winner == null, "level when the time is up: golden goal")
	await _playing()
	await kit.seconds(1.0)
	kit.check(mode.stage == PLAY, "which has no end of its own")
	_shoot(-1.0, two)
	kit.check(await kit.until(func() -> bool: return game.winner != null, 5.0), "the next goal wins")
	kit.check(game.winner == two and mode.score == [2, 3] and mode.headline() == "P2's side wins! 3 - 2", mode.headline())
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 10.0), "the podium follows")
	var titles: Array = kit.main.page.awards.map(func(award: Dictionary) -> String: return "%s: %s" % [award.title, award.text])
	kit.check(titles.any(func(title: String) -> bool: return title.begins_with("Golden Boots")), "with awards: %s" % [titles])
	await kit.seconds(1.5)
	await kit.pad(JOY_BUTTON_A)
	kit.check(await kit.until(func() -> bool: return kit.main.place == 1 and kit.main.game.phase == 3, 8.0), "a rematch starts")
	game = kit.main.game
	mode = game.mode
	ball = mode.ball
	kit.check(mode.score == [0, 0] and not mode.golden and game.winner == null, "from nil - nil")
	# Ahead when the time is up.
	await _playing()
	_shoot(1.0, game.fighters[0])
	await kit.seconds(0.6)
	await _playing()
	ball.place(Vector3(0, 1, 0))
	game.clock = 0.05
	kit.check(await kit.until(func() -> bool: return game.winner != null, 1.0), "ahead when the time is up wins")
	kit.check(game.winner == game.fighters[0] and mode.score == [1, 0], mode.headline())


func _sides() -> void:
	var setup: RefCounted = load("res://front/match/match_setup.gd").new()
	var rules: Node = load("res://modes/ball/ball_mode.gd").new()
	var wrong := []
	for people in [1, 2]:
		for bots in range(0, 8):
			for teams in [false, true]:
				if people + bots < 2 or people + bots > 8:
					continue
				setup.people.assign(range(people))
				setup.bots.assign(range(2, 2 + bots))
				setup.teams = teams
				var count := [0, 0]
				var humans := []
				for seat in people + bots:
					var side: int = rules.side_of(seat, setup)
					count[side] += 1
					if seat < people:
						humans.append(side)
				var even: bool = absi(count[0] - count[1]) <= 1 or (teams and people == 2 and bots < 2)
				var apart: bool = people == 1 or (humans[0] == humans[1]) == teams
				if not even or not apart:
					wrong.append([people, bots, teams, count])
	kit.check(wrong.is_empty(), "sides are even and people where they asked to be %s" % [wrong])
	rules.free()
	for line: Array in [[[0], [2]], [[0, 1], [2, 3, 4], {teams = true}], [[0], [2, 3, 4, 5, 6, 7, 8]]]:
		await _open(line[0], line[1], line[2] if line.size() > 2 else {})
		await _playing()
		await kit.seconds(4.0)
		var astray := []
		for fighter: Node3D in game.living():
			if fighter.team < 0 or not fighter.center().is_finite():
				astray.append(fighter)
		kit.check(astray.is_empty() and ball.global_position.is_finite(), "four seconds of play")
		kit.main._end_match()
		await kit.seconds(0.7)


## Every attack from the same spot, corners, and whether the ball ever comes to a stop against something.
func _feel() -> void:
	await _open([0, 1], [])
	await _playing()
	var one: Node3D = game.fighters[0]
	game.fighters[1].driver.global_position = Vector3(8, 0.1, 5)
	var last := {}
	ball.kicked.connect(func(_by: Node, move: StringName, speed: float) -> void:
		last.move = move
		last.speed = speed
		last.way = Vector2(ball.linear_velocity.x, ball.linear_velocity.z).angle())
	for move: StringName in [&"punch", &"kick", &"headbutt", &"haymaker", &"dropkick"]:
		var hits := 0
		var speeds := []
		var furthest := 0.0
		for tries in 4:
			last.clear()
			ball.place(Vector3(-6, RADIUS, 0))
			one.spawn(Vector3(-9.4 if move == &"dropkick" else -7.4 - 0.25 * tries, 0.02, 0), PI * 0.5)
			one.stamina = 100.0
			await kit.frames(12)
			kit.axis(JOY_AXIS_LEFT_X, 1.0 if move == &"dropkick" else 0.0)
			if move == &"dropkick":
				kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
				await kit.frames(16)
			var button: JoyButton = {&"punch": JOY_BUTTON_X, &"haymaker": JOY_BUTTON_X, &"kick": JOY_BUTTON_A, &"dropkick": JOY_BUTTON_A, &"headbutt": JOY_BUTTON_B}[move]
			if move == &"haymaker":
				kit.axis(JOY_AXIS_LEFT_X, 0.0)
			await kit.pad(button, 0, 45 if move == &"haymaker" else 4)
			await kit.frames(24)
			if last.has("speed"):
				hits += 1
				speeds.append(snappedf(last.speed, 0.1))
			await kit.seconds(0.5)
			furthest = maxf(furthest, ball.global_position.x)
			kit.axis(JOY_AXIS_LEFT_X, 0.0)
			kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
			mode.score.fill(0)
			await kit.frames(6)
			await _playing()
		print("  %-9s hits %d of 4, as %s, speeds %s, after 0.9 s at x %.1f" % [move, hits, last.get("move", "-"), speeds, furthest])
		kit.check(hits >= 3, "%s finds the ball" % move)
	# Into every corner, with nobody near: it must come out by itself or be easy to get.
	one.driver.global_position = Vector3(-8, 0.1, 5)
	var rests := []
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			ball.place(Vector3(x * 6.0, 0.9, z * 3.0), Vector3(x * 13.0, 2.0, z * 9.0))
			await kit.seconds(3.0)
			rests.append(snappedf(ParkMap.room(ball.global_position) - RADIUS, 0.1))
			await _playing()
	print("  room left behind the ball after a shot into each corner: ", rests)
	kit.check(rests.all(func(room: float) -> bool: return room > 0.3 or room < -0.5), "no corner keeps the ball")
