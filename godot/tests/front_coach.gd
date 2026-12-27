extends SceneTree
## One tip each, never over the action. Learning one person's controls is
## independent of the other, and learned buttons stay gone through rematches.
## godot --headless --fixed-fps 60 --path godot -s tests/front_coach.gd

var kit: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "coach")
	await kit.open_game()
	var coach: Node = kit.main.hud.coach
	await kit.fight([0, 1], [], {wins = 3})
	await kit.seconds(0.6)
	kit.check(coach._come[0] > 0.9 and coach._come[1] > 0.9, "room to show a tip each")
	kit.check(coach.hint[0] == &"look" and coach.hint[1] == &"look", "one tip each, right stick first")
	kit.check(coach.used[0].is_empty(), "nothing is ticked off yet")
	await kit.pad(JOY_BUTTON_X)
	kit.check(coach.used[0].has(&"punch") and coach.used[0].size() == 1, "a punch ticks off the punch")
	kit.check(coach.used[1].is_empty(), "and only for whoever did it")
	for button in [JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER]:
		await kit.pad(button)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await kit.frames(3)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	kit.axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await kit.frames(3)
	kit.check(not coach.used[0].has(&"run"), "holding run without going anywhere is not running")
	kit.axis(JOY_AXIS_LEFT_X, 1.0)
	await kit.frames(3)
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	kit.axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	kit.check(coach.used[0].size() == 7 and not coach.used[0].has(&"haymaker"), "a quick punch is no haymaker")
	await kit.seconds(1.0)
	kit.pad_state(JOY_BUTTON_X, true)
	await kit.until(func() -> bool: return coach.used[0].has(&"haymaker"), 6.0)
	kit.pad_state(JOY_BUTTON_X, false)
	kit.check(coach.used[0].size() == 8, "holding punch until it sparkles is")
	kit.axis(JOY_AXIS_RIGHT_X, 0.72)
	await kit.frames(6)
	kit.axis(JOY_AXIS_RIGHT_X, 0.0)
	kit.check(coach.used[0].has(&"look") and not coach.used[1].has(&"look"), "only P1 has tried the camera")
	await kit.until(func() -> bool: return coach.over[0], 6.0)
	kit.check(coach.over[0] and not coach.over[1], "one person learned all the buttons")
	var one: Node3D = kit.main.game.fighters[0]
	var two: Node3D = kit.main.game.fighters[1]
	one.spawn(Vector3(-1.45, 0.1, 1.8), PI * 0.5)
	two.spawn(Vector3(1.45, 0.1, 1.8), -PI * 0.5)
	await kit.seconds(0.22)
	kit.check(coach._come[1] == 0.0 and coach.hint[1] == &"", "the approaching rival clears P2's tip")
	await kit.seconds(3.0)
	kit.check(coach._come[1] == 0.0, "no new hint in the middle of a fight")
	kit.main.hud.coach._fought[1] = 60.0
	await kit.frames(3)
	kit.check(coach.over[1], "nobody has to finish it")
	kit.main.go(&"home")
	await kit.until(func() -> bool: return kit.main.game == null and not kit.main.wipe.busy, 6.0)
	load("res://front/app/settings.gd").lineup.camera = 1
	await kit.fight([0, 1], [3], {wins = 1})
	await kit.seconds(1.0)
	kit.check(coach._come[0] == 0.0 and coach._come[1] == 0.0, "the next fight does without")
	kit.check(coach.moves().size() == 8 and coach.moves()[0][0] == &"run", "Shared has no right stick lesson")
	await kit.finish()
