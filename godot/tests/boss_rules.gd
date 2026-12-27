extends SceneTree
## Boss Bash: hearts, phases, who may end it, winning, losing, trying again, best times.
## godot --headless --fixed-fps 60 --path godot -s tests/boss_rules.gd

var kit: RefCounted
var game: Node
var mode: Node
var boss: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "boss_rules")
	await kit.open_game()
	await _settings()
	await _win()
	await _again()
	await _lose()
	await _replay_after_loss()
	await kit.finish()


func _start(people: int, bots: int, level: int) -> void:
	if kit.main.game:
		kit.main._end_match()
		await kit.frames(3)
	kit.check(await kit.fight([0, 1].slice(0, people), [3, 4, 5, 9].slice(0, bots), {mode = &"boss", level = level, wins = 3}), "%d people and %d friends start at level %d" % [people, bots, level])
	_look()


func _look() -> void:
	game = kit.main.game
	mode = game.mode
	boss = mode.boss


func _settings() -> void:
	var before := 99
	for level in 3:
		await _start(2, 2, level)
		kit.check(mode.hearts < before, "fewer hearts on a harder setting: %d" % mode.hearts)
		before = mode.hearts
		kit.check(game.setup.wins == 1, "one fight decides it")
		kit.check(game.fighters.all(func(f: Node) -> bool: return f.team == 0), "everybody is on one side")
	var two: int = mode.hearts
	await _start(1, 1, 2)
	kit.check(mode.hearts > two, "one person alone has more hearts: %d" % mode.hearts)
	await kit.frames(20)
	# Knocked out: one heart. Off the edge from that same blow: no second one.
	var hero: Node = game.fighters[0]
	hero.safe = 0.0
	hero.hurt.knock_out(2.0, null)
	await kit.frames(3)
	kit.check(mode.hearts == mode.most - 1, "a knock-out costs a heart")
	hero.fall_out()
	await kit.frames(3)
	kit.check(mode.hearts == mode.most - 1, "falling from that blow costs nothing more")
	kit.check(await kit.until(func() -> bool: return not game.fallen.has(hero), 4.0), "and they come back")
	await kit.seconds(6.5)
	var had: int = mode.hearts
	hero.fall_out()
	await kit.frames(3)
	kit.check(mode.hearts == had - 1, "a fall of its own costs a heart")
	var friend: Node = game.fighters[1]
	had = mode.hearts
	friend.fall_out()
	await kit.frames(3)
	kit.check(mode.hearts == had, "friends' tumbles are free")


func _bonk(part: Node, by: Node, power := 8.0) -> void:
	part.struck(by, &"punch", power, part.global_position + Vector3.UP, Vector3.FORWARD)


## Off with everything he has in this phase, the way blows would do it.
func _wear_down() -> void:
	await kit.until(func() -> bool: return boss.act == null or not boss.act.tough, 12.0)
	boss.hurt(game.fighters[0], boss.hp + 5.0, boss.rig.head_middle(), Vector3.FORWARD, false)
	await kit.frames(3)


func _win() -> void:
	await _start(2, 2, 1)
	await kit.seconds(0.3)
	boss.act = null
	var full: float = boss.hp
	_bonk(boss.rig.body_part, game.fighters[0])
	kit.check(boss.hp == full, "his belly does not mind")
	boss.hurt(game.fighters[2], 9999.0, Vector3.ZERO, Vector3.FORWARD, false)
	kit.check(boss.phase == 1 and boss.hp >= 1.0, "a friend cannot end a phase")
	await _wear_down()
	kit.check(boss.phase == 2 and boss.hp == boss.full and not boss.rig.hat_on, "second phase, and his hat is gone")
	await _wear_down()
	kit.check(boss.phase == 3 and not boss.rig.tusks_on[1], "third phase, and a tusk is gone")
	await _wear_down()
	kit.check(boss.act and boss.act.get_script().get_global_name() == &"BossSlump", "then he runs down")
	await kit.seconds(1.4)
	_bonk(boss.rig.head_part, game.fighters[2])
	await kit.frames(2)
	kit.check(not boss.done, "a friend's paw on the nose does nothing")
	_bonk(boss.rig.head_part, game.fighters[1])
	await kit.frames(2)
	kit.check(boss.done, "a person's paw on the nose does it")
	var hearts: int = mode.hearts
	game.fighters[0].hurt.knock_out(1.0, null)
	await kit.frames(2)
	kit.check(mode.hearts == hearts, "nobody loses hearts after that")
	kit.check(await kit.until(func() -> bool: return game.phase == 4, 14.0), "the show ends")
	kit.check(game.winner and not game.winner.is_bot and not game.lost, "a person stands in the middle")
	var settings: GDScript = load("res://front/app/settings.gd")
	kit.check(settings.record("boss_1") > 0.0, "the time is kept: %.0f s" % settings.record("boss_1"))
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 9.0), "the podium follows")
	kit.check(kit.main.pages[&"results"].headline == "You did it!", "with the right words")


func _again() -> void:
	await kit.seconds(1.0)
	kit.main._replay()
	_look()
	kit.check(await kit.until(func() -> bool: return game.phase == 3, 9.0), "a rematch starts")
	kit.check(boss.phase == 1 and boss.rig.hat_on and boss.rig.tusks_on[1] and boss.hp == boss.full and not boss.done, "he is whole again")
	kit.check(mode.hearts == mode.most and mode.time < 1.0 and mode.best_time > 0.0, "hearts and clock are fresh, the best time is there")
	await kit.seconds(1.0)
	await _wear_down()
	await kit.seconds(1.2)
	game.restart()
	kit.check(await kit.until(func() -> bool: return game.phase == 3, 9.0), "restart in the middle of a fight")
	kit.check(boss.phase == 1 and boss.rig.hat_on and mode.hearts == mode.most and boss.look.temper == 0.0, "nothing is left of the old one")
	kit.check(absf(boss.rig.position.y) < 0.1 and boss.rig.visible, "he stands on the table")


func _lose() -> void:
	await _start(1, 2, 2)
	await kit.seconds(0.5)
	for i in 12:
		if game.phase != 3:
			break
		mode._paid.clear()
		mode._lose_heart(game.fighters[0])
		await kit.frames(3)
	kit.check(game.phase == 4 and game.lost, "no hearts left: he wins")
	var player: Node = game.fighters[0]
	kit.check(await kit.until(func() -> bool: return player.motion.playing() == player.motion.flavour.loses, 1.8), "the team reacts to losing even if nobody fell out")
	kit.check(mode.headline() == "Try again!", "far from done: %s" % mode.headline())
	boss.phase = 3
	boss.hp = boss.full * 0.2
	kit.check(mode.headline() == "So close!", "nearly done: %s" % mode.headline())
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 9.0), "the results come up")


func _replay_after_loss() -> void:
	await kit.seconds(1.0)
	kit.main._replay()
	kit.check(await kit.until(func() -> bool: return game.phase == 3, 9.0), "another go")
	kit.check(not game.lost and mode.hearts == mode.most and boss.phase == 1, "with everything as it was")
	await kit.seconds(2.0)
	kit.check(boss.act != null, "and he is at it again")
