extends SceneTree
## Whole boss fights played by bots, one after another, with a diary: how long, how many openings, what cost hearts.
## godot --headless --fixed-fps 60 --path godot -s tests/boss_play.gd -- people=2 bots=2 level=1 rounds=1
## The people have bot brains, so a fight that takes them this long is a floor, not a promise.

const LIMIT := 420.0
## Stop early, for a quick look: longest=60
var longest := 0

var kit: RefCounted
var people := 2
var bots := 2
var level := 1
var rounds := 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() == 2:
			set(pair[0], int(pair[1]))
	kit = load("res://tests/front_kit.gd").new(self, "boss_play")
	await kit.open_game()
	for index in rounds:
		seed(1000 + index * 7 + people * 100 + level * 10)
		await _play(index)
	await kit.finish()


func _note(line: String) -> void:
	print("        ", line)


func _play(index: int) -> void:
	kit.check(await kit.fight([0, 1].slice(0, people), [3, 4, 5, 9].slice(0, bots), {mode = &"boss", wins = 1, level = level}, true), "the fight starts")
	var game: Node = kit.main.game
	var mode: Node = game.mode
	var boss: Node = mode.boss
	var act := ""
	var hearts: int = mode.hearts
	var phase := 1
	var began := 0.0
	var acts := {}
	var at := 0.0
	var wall := Time.get_ticks_msec()
	while game.phase == 3 and at < LIMIT and (longest == 0 or at < longest):
		await process_frame
		at += 1.0 / 60.0
		var now: String = (boss.act.get_script() as Script).get_global_name() if boss.act else ""
		if now != act and now != "":
			act = now
			acts[act] = acts.get(act, 0) + 1
		if mode.hearts != hearts:
			_note("%.0f s %s: hearts %d" % [at, act, mode.hearts])
			hearts = mode.hearts
		if phase < 9 and (boss.phase != phase or boss.done):
			_note("%.0f s phase %d took %.0f s, %d openings so far" % [at, phase, at - began, boss.openings])
			phase = boss.phase
			if boss.done:
				phase = 9
			began = at
		if boss.rig.position.length() > 14.0 or boss.rig.position.y < -2.0 and boss.act == null:
			kit.check(false, "he stays on the table: %s in %s" % [boss.rig.position, act])
			break
	kit.check(at < LIMIT, "it ends: %s after %.0f s, %d of %d hearts left, %d openings, %.0f%% of him left" % ["won" if mode.won else "lost", at, mode.hearts, mode.most, boss.openings, mode.boss_left() * 100])
	print("        ", acts, "  ", snappedf(at * 1000.0 / (Time.get_ticks_msec() - wall), 0.01), "x real time")
	var dealt := []
	for fighter: Node in boss.dealt:
		if fighter:
			dealt.append("%d%s %.0f" % [fighter.seat, " bot" if fighter.is_bot else "", boss.dealt[fighter]])
	print("        dealt ", dealt)
	kit.check(await kit.until(func() -> bool: return kit.page() == "results", 12.0), "results come up")
	print("        ", kit.main.pages[&"results"].headline, " / ", mode.small_print())
	kit.main._end_match()
	await kit.frames(3)
