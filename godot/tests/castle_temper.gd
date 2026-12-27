extends SceneTree
## A carrier, a guard and a greedy king. The warning follows the animal.
## Use -- out=... to photograph the two pad inputs in a real match.

var kit: RefCounted
var game: Node
var mode: Node
var a: Node3D
var b: Node3D
var king: RigidBody3D
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			out = argument.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
	kit = load("res://tests/front_kit.gd").new(self, "castle_temper")
	await kit.open_game()
	Settings.lineup.camera = 0 if OS.get_cmdline_user_args().has("split") else 1
	kit.check(await kit.fight([0, 1], [], {mode = &"castle", wins = 3, toys = false}), "castle with two people")
	game = kit.main.game
	mode = game.mode
	a = game.fighters[0]
	b = game.fighters[1]
	king = mode.kings[1]
	var home: Vector3 = king.home
	a.spawn(home + Vector3(-1.42, 0.1, 0), PI * 0.5)
	b.spawn(home + Vector3(0, 0.1, 2.1), PI)
	await kit.seconds(0.6)
	king.eat()
	king.eat()
	await kit.seconds(0.6)
	kit.check(king.temper.left == king.temper.FIRST and not king.temper.ring.visible, "only two cakes, no danger")
	king.eat()
	await kit.seconds(0.55)
	kit.check(king.temper.left < king.temper.FIRST, "three bites start the countdown")
	king.eat()
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	kit.check(await kit.until(func() -> bool: return king.carrier() == a, 1.1), "P1 steals the full king")
	await kit.seconds(0.6)
	king.temper.left = 1.5
	await kit.seconds(0.5)
	kit.check(king.temper.ring.visible and king.temper.warning > 0.15 and mode.count("burps") == 0, "a visible windup before impact")
	kit.check(king.temper.ring.multimesh.visible_instance_count > 32, "beads mark the danger area")
	await _photo("01_warning")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, true, 1)
	kit.check(await kit.until(func() -> bool: return king.temper.warning > 0.79, 1.3), "a chance to guard")
	kit.check(b.is_guarding(), "P2 braces with RB")
	await _photo("02_brace")
	kit.check(await kit.until(func() -> bool: return mode.count("burps") == 1, 0.7), "burp on time")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	kit.check(king.carrier() == null and a.is_limp() and mode.count("bowled") == 1, "carrier tumbled")
	kit.check(not b.is_limp() and mode.count("braced") == 1 and b.is_guarding(), "guard kept their footing")
	await kit.frames(6)
	await _photo("03_burp")
	await kit.frames(12)
	await _photo("04_fall")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false, 1)
	await kit.seconds(1.5)
	kit.check(not king.temper.ring.visible and not a.is_limp() and king.temper.left > 8.0, "quick recovery, long cooldown")
	king.temper.left = 0.8
	await kit.frames(2)
	king.fly(0.5)
	await kit.frames(18)
	kit.check(king.temper.left > 0.7 and not king.temper.ring.visible, "a pass pauses the warning")
	await kit.frames(19)
	kit.check(king.temper.left < 0.7 and king.temper.ring.visible, "it resumes on landing")
	king.reset()
	await kit.seconds(0.9)
	kit.check(not king.temper.ring.visible and king.temper.warning == 0.0 and mode.count("burps") == 1, "no stray blast after a reset")
	await _rescue_once()
	await kit.finish()


func _rescue_once() -> void:
	var home: Vector3 = king.home
	a.spawn(home + Vector3(-4.5, 0.2, -2.5), 0)
	b.spawn(home + Vector3(-2.6, 0.2, 0), PI * 0.5)
	king.global_position = home + Vector3(-1.39, king.radius() + 0.1, 0)
	king.linear_velocity = Vector3.ZERO
	await kit.seconds(0.5)
	var before: int = mode.count("rescues")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0, 1)
	await kit.seconds(1.8)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0, 1)
	kit.check(king.is_home() and mode.count("rescues") == before + 1, "holding RT on the edge of the throne counts just one rescue")


func _photo(tag: String) -> void:
	if out:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%s.jpg" % tag), 0.94)
