extends SceneTree
## The automatic picture: fewer pixels when frames come late, more when there is room, and no
## sacrifice when fewer pixels do not help.

var kit: RefCounted
var steady: Node
var settings: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "steady")
	await kit.open_game()
	settings = load("res://front/app/settings.gd")
	kit.check(settings.values.auto, "automatic from the start")
	_fresh()
	_play(20.0, func(_lines: int) -> float: return 1.0 / 60.0)
	kit.check(steady.rung <= 2 and steady.history.size() <= 2, "a fast computer keeps its picture: %s" % str(steady.history))
	# A computer that needs 40 ms for 1440 lines, all of it pixels.
	_fresh()
	var slow := func(lines: int) -> float: return maxf(1.0 / 60.0, 0.004 + 0.036 * pow(lines / 1440.0, 2.0))
	_play(30.0, slow)
	var settled: int = steady.rung
	kit.check(slow.call(steady.RUNGS[settled].lines) < 1.0 / 45.0, "a slow one gets down to a smooth size: %d lines" % steady.RUNGS[settled].lines)
	var changes: int = steady.history.size()
	_play(200.0, slow)
	kit.check(steady.history.size() - changes <= 8, "and does not hunt up and down: %d changes in 200 s" % (steady.history.size() - changes))
	# On a small screen the top steps are all the same picture. Going down does not stop at each of them.
	root.size = Vector2i(1920, 1080)
	_fresh()
	steady.rung = 0
	settings.values.rung = 0
	var small := [0.0]
	while steady._lines(steady.rung) >= 1080 and small[0] < 60.0:
		_play(0.5, func(_lines: int) -> float: return 0.022)
		small[0] += 0.5
	kit.check(small[0] <= 3.0, "on a small screen a slow computer gets help soon: %.1f s" % small[0])
	# The processor is the slow part.
	_fresh()
	_play(60.0, func(_lines: int) -> float: return 0.03)
	kit.check(steady.rung < steady.RUNGS.size() - 1 or steady.RUNGS[steady.rung].lines >= 500, "never below the smallest picture")
	# One hitch a second is not a slow computer.
	_fresh()
	var count := [0]
	_play(30.0, func(_lines: int) -> float:
		count[0] += 1
		return 0.05 if count[0] % 60 == 0 else 1.0 / 60.0)
	kit.check(steady.rung <= 2, "a lone hitch changes nothing")
	_fresh()
	steady.busy = true
	steady.rung = 6
	for window in 8:
		steady._judge(0.55, 0.025, 0.012, 1.0 / 60.0)
	kit.check(steady.rung == 6, "25 ms CPU-bound frames with 12 ms of rendering retain 900 lines")
	for window in 2:
		steady._judge(0.6, 0.024, 0.021, 1.0 / 60.0)
	kit.check(steady.rung > 6, "equally late frames with a busy GPU still get relief")
	_fresh()
	steady.countdown(true)
	for i in 22:
		steady._size_opening(180.0 if i in [4, 6, 7] else 8.0, 16.67, 0)
	kit.check(steady.rung == 2, "a few long builds in the entrance keep full detail")
	for i in 15:
		steady._size_opening(26.0, 16.67, 2)
	kit.check(steady.rung == 2, "when the screen divides, start a fresh sample")
	steady._size_opening(26.0, 16.67, 2)
	kit.check(steady.rung >= 6 and steady.history.size() == 1 and not steady._counting, "slow split gets one step before Go")
	_fresh()
	steady.countdown(true)
	for i in 20:
		steady._size_opening(26.0, 33.33, 2)
	kit.check(steady.rung == 2, "respect a 30 fps limit")
	steady.countdown(false)
	kit.check(steady._opening.is_empty(), "discard opening estimates after the count")
	settings.values.auto = false
	_fresh()
	_play(10.0, func(_lines: int) -> float: return 0.05)
	kit.check(steady.history.is_empty(), "somebody who chose a picture keeps it")
	var shadows := load("res://arena/shadow_detail.gd") as GDScript
	shadows.sun(2, 4096)
	shadows.local_lights(2)
	shadows.hold_filters = true
	shadows.sun(1, 3072)
	shadows.local_lights(1)
	kit.check(shadows._sun == 2 and shadows._local == 2 and shadows._size == 3072, "live detail changes can resize shadows without rebuilding global filters")
	shadows.hold_filters = false
	shadows.sun(1, 3072)
	shadows.local_lights(1)
	kit.check(shadows._sun == 1 and shadows._local == 1, "the covered arena load can settle both filters")
	await kit.finish()


func _fresh() -> void:
	if steady:
		steady.free()
	settings.values.rung = 2
	steady = load("res://front/app/steady.gd").new()
	steady.always = true
	root.add_child(steady)
	steady.set_process(false)


func _play(seconds: float, cost: Callable) -> void:
	var gone := 0.0
	while gone < seconds:
		var step: float = cost.call(steady.RUNGS[steady.rung].lines)
		steady._process(step)
		gone += step
