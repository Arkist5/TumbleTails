extends SceneTree
## Every single thing Grumblegear does: warned in time, dodged by the moves people have, and over again.
## godot --headless --fixed-fps 60 --path godot -s tests/boss_acts.gd -- [level=1]

var kit: RefCounted
var game: Node
var boss: Node
var hero: Node
var hits := 0
var _last := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "boss_acts")
	await kit.open_game()
	var levels := [0, 1, 2]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			levels = [int(arg.trim_prefix("level="))]
	for level: int in levels:
		await _level(level)
	await kit.finish()


func _level(level: int) -> void:
	print("level ", level)
	await kit.fight([0], [3], {mode = &"boss", level = level})
	game = kit.main.game
	boss = game.mode.boss
	hero = game.fighters[0]
	# Somebody to stand about: the friend is put away.
	game.bots.clear()
	root.get_node("Bus").hit.connect(func(target: Node, _b: Node, move: StringName, power: float, _a: Vector3, _d: Vector3) -> void:
		if target == hero:
			hits += 1
			_last = "%s %.1f in %s step %d after %.2f" % [move, power, boss.act.get_script().get_global_name() if boss.act else "?", boss.act.step if boss.act else 0, boss.act.since if boss.act else 0.0])
	for which: StringName in [&"slam", &"sweep", &"charge", &"lunge"]:
		boss.phase = 3 if which == &"lunge" else 1
		await _once(which, "")
	for how: String in ["roll", "guard"]:
		await _once(&"slam", how)
	await _once(&"sweep", "jump")
	boss.phase = 2
	await _mice()
	kit.main._end_match()
	await kit.frames(3)


func _ready_hero() -> void:
	game.fighters[1].global_position = Vector3(8, 0.2, 0)
	game.mode.hearts = 5
	game.fallen.clear()
	game.waiting.clear()
	hero.spawn(Vector3(0.4, 0.1, 1.2), PI)
	hero.stamina = 100.0
	hits = 0


## The hero stands still, or does one thing in the last moment. Everybody else is out of it.
func _once(which: StringName, how: String) -> void:
	game.fighters[1].safe = 99.0
	_ready_hero()
	await kit.seconds(0.3)
	boss.awake = true
	boss.angry_at = hero
	var act: RefCounted = boss.make(which)
	boss.begin(act)
	if boss.act != act:
		kit.check(false, "%s begins" % which)
		return
	var warned := 0.0
	var t := 0.0
	var done := false
	while boss.act == act and t < 16.0:
		game.fighters[1].safe = 99.0
		hero.safe = 0.0
		if act.step == 0 and warned == 0.0 and t > 0.0 and act._tell - act.since < 0.02:
			warned = act._tell
		var left: float = act._tell - act.since if act.step == 0 else 0.0
		if how == "jump" and act.step == 0 and act.since < 0.1:
			# On his bad days the arm comes back, and it takes a second jump.
			kit.pad_state(JOY_BUTTON_Y, false)
			done = false
		if how != "" and not done:
			var due: float = act.due(hero.global_position) if how == "jump" else left
			if due < {roll = 0.12, guard = 0.06, jump = 0.2}[how]:
				done = true
				match how:
					"roll": hero.start_roll(7.0, 1.0, 0.0)
					"guard": kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, true)
					"jump": kit.pad_state(JOY_BUTTON_Y, true)
		if act.step >= 2 and how == "" and which != &"charge" and act._get(&"_more") == null:
			break
		await process_frame
		t += 1.0 / 60.0
		if hits > 0 or done and act.step >= 2:
			break
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false)
	kit.pad_state(JOY_BUTTON_Y, false)
	if how == "":
		kit.check(warned >= 0.9 or act._tell >= 0.9, "%s warns for %.2f s" % [which, act._tell])
		kit.check(hits > 0, "%s hits who stands still" % which)
	else:
		kit.check(done and hits == 0, "%s is dodged with a %s%s" % [which, how, "" if done and hits == 0 else " (did it: %s, hits %d, at %.2f high, roll %.2f, guard %s, perfect %s, by %s)" % [done, hits, hero.global_position.y, hero.roll, hero.is_guarding(), hero.strikes.perfect, _last]])
	kit.check(await kit.until(func() -> bool: return boss.act != act, 14.0), "%s comes to an end" % which)
	boss.begin(boss.make(&"slam"))
	boss.act.stop()
	boss.act = null


func _mice() -> void:
	_ready_hero()
	boss.begin(boss.make(&"mice"))
	await kit.seconds(2.4)
	var out: Array = boss.arena.mice.filter(func(mouse: Node) -> bool: return mouse.is_here())
	kit.check(out.size() >= 2, "%d mice hop out" % out.size())
	var mouse: Node = out[0]
	mouse.struck(hero, &"kick", 5.0, mouse.global_position, Vector3.FORWARD)
	kit.check(mouse.state == 3, "a bonk turns one over")
	boss.act = null
	var before: float = boss.hp
	hero.hurt.reset()
	mouse.global_position = boss.rig.position + Vector3(0, 1.4, 4.0)
	mouse._on_thrown(hero, mouse, 11.0)
	mouse.linear_velocity = Vector3(0, 1.5, -11)
	kit.check(await kit.until(func() -> bool: return boss.hp < before, 1.5), "thrown at him it hurts")
	await kit.frames(3)
	kit.check(not mouse.is_here(), "and is gone")
