class_name Steady
extends Node
## Keeps the game at 60 on whatever computer it runs on, by drawing the 3D world with fewer pixels when
## frames come late and with more again when there is room. Menus and words always stay sharp.
## Only works while the picture setting is Auto.

## Lines of picture the 3D world gets on each rung, and the detail level that goes with it.
const RUNGS := [
	{lines = 2160, quality = 2}, {lines = 1800, quality = 2}, {lines = 1440, quality = 2}, {lines = 1240, quality = 2}, {lines = 1080, quality = 2}, {lines = 940, quality = 2}, {lines = 900, quality = 1},
	{lines = 760, quality = 1}, {lines = 660, quality = 1}, {lines = 620, quality = 0}, {lines = 500, quality = 0},
]
const START := 2
const TARGET := 1.0 / 60.0
## A frame this much over the target is late.
const LATE := 1.3
const WINDOW := 1.0
## This share of late frames in a window costs a rung.
const TOO_MANY := 0.16
## Seconds of calm before trying a rung up. Doubles every time that turns out to be too much.
const PATIENCE := 12.0
## Keep the picture when the GPU has headroom at the target rate and
## accounts for only a fraction of the actual interval between frames.
const CARD_BUDGET := 0.8
const CARD_SHARE := 0.65

## A step costs one long frame, about a tenth of a second. In a fight that is felt, so only a really
## slow stretch may take one there: this many bad windows in a row, or one this far behind.
const BAD_IN_A_ROW := 2
const AWFUL := 1.0 / 42.0
## The graphics card may be busy for this share of a frame, and a detail level costs this much more.
const FULL := 0.72
## The very sharpest rung asks for more room than that. Nobody sees it over the next one, and the
## heaviest place needs half as much again as the lightest, where the climb is usually decided.
const FULL_AT_TOP := 0.5
## Nobody sees 52 instead of 60, everybody sees blur: below this rung only when the game is slower than this.
const GOOD_ENOUGH := 4
const SLOW := 1.0 / 48.0
const DETAIL_COST := 1.35
const MOST_UP := 3

var rung := START
## A fight is going on this very moment. Set by Main.
var busy := false
## The performance check runs behind other windows.
var always := false
## For the performance check: what happened, in words.
var history: PackedStringArray = []

var _clock := 0.0
var _frames := 0
var _late := 0
var _sum := 0.0
var _card := 0.0
var _calm := 0.0
var _patience := PATIENCE
var _hold := 2.0
var _before := 0.0
var _useless := 0
var _tried_up := false
var _bad := 0
var _built := 0.0
## Milliseconds the graphics card needed in the fight that asked for a sharper picture.
var _busy_for := 0.0
## Decided in a fight, done when it pauses for breath.
var _wish := ""
# A short sample during the countdown, when the actual cameras are up
# but nobody is steering yet. Never mix the entrance shot with two panes.
var _counting := false
var _count_views := -1
var _warm_frames := 0
var _opening := PackedFloat32Array()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	# A bad evening, with something else hogging the computer, is no reason to start blurry.
	rung = clampi(Settings.values.rung, 0, GOOD_ENOUGH)
	Settings.values.rung = rung
	get_window().size_changed.connect(_apply)
	Settings.on_change(_apply)
	_apply()


## Something heavy is loading: late frames mean nothing for a moment.
func excuse(seconds := 1.5) -> void:
	_hold = maxf(_hold, seconds)
	_restart()


func countdown(on: bool) -> void:
	_counting = on
	_count_views = -1
	_opening.clear()
	if on:
		_restart()


func _draw_ms() -> float:
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	for pane in Pane.now:
		ms += RenderingServer.viewport_get_measured_render_time_gpu(pane.camera.get_viewport().get_viewport_rid())
	return ms


## Shader creation can take several frames. Require consistently expensive
## GPU draws, even in the faster third of the sample. Slow CPU ticks alone
## should never drop the picture here. At most one change before Go.
func _size_opening(ms: float, goal_ms: float, views: int) -> void:
	if _count_views != views:
		_count_views = views
		_warm_frames = 0
		_opening.clear()
	_warm_frames += 1
	if _warm_frames <= 4 or ms <= 0.0 or _opening.size() >= 12:
		return
	_opening.append(ms)
	if _opening.size() < 12:
		return
	_opening.sort()
	var typical := _opening[3]
	if typical <= goal_ms * 1.16:
		return
	var to := rung
	var quality: int = RUNGS[rung].quality
	while to + 1 < RUNGS.size() and RUNGS[to + 1].quality >= quality - 1:
		to += 1
		var pixels := pow(float(_lines(to)) / _lines(rung), 2.0)
		var detail := pow(DETAIL_COST, RUNGS[to].quality - quality)
		if typical * lerpf(1.0, pixels, 0.7) * detail <= goal_ms:
			break
	if to > rung:
		_counting = false
		_bad = 0
		_calm = 0.0
		_wish = ""
		_restart()
		_go(to, "countdown, %.1f ms GPU" % typical)


func _process(delta: float) -> void:
	# A film is written as slowly as it needs. That says nothing about this computer.
	if not Settings.values.auto or Engine.get_write_movie_path() or DisplayServer.get_name() == "headless" and not always or not (always or get_window().has_focus()):
		_restart()
		return
	var step := Tempo.real(delta)
	var goal := maxf(TARGET, 1.0 / Engine.max_fps if Engine.max_fps > 0 else 0.0)
	if _counting:
		_hold = maxf(_hold - step, 0.0)
		_size_opening(_draw_ms(), goal * 1000.0, Pane.now.size())
		return
	if _hold > 0.0:
		_hold -= step
		return
	if _wish and not busy:
		var why := _wish
		_wish = ""
		var to := _sharpest()
		if to < rung:
			_go(to, why)
		return
	# A lone hitch is not a slow computer.
	step = minf(step, 0.1)
	_clock += step
	_card += _draw_ms()
	_sum += step
	_frames += 1
	if step > goal * LATE:
		_late += 1
	if _clock < WINDOW:
		return
	var share := float(_late) / _frames
	var mean := _sum / _frames
	var card := _card / _frames / 1000.0
	_busy_for = card * 1000.0
	_restart()
	# The first time something is seen its shaders are built. That is slow at any size.
	var built := Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)
	if built != _built:
		_built = built
		return
	_judge(share, mean, card, goal)


func _judge(share: float, mean: float, card: float, goal: float) -> void:
	if share > TOO_MANY and card > 0.0 and card < minf(goal * CARD_BUDGET, mean * CARD_SHARE):
		# The processor is behind. Sharper costs it nothing, more detail might.
		_bad = 0
		_calm += WINDOW
		if busy and _calm > _patience and rung > 0 and RUNGS[rung - 1].quality == RUNGS[rung].quality and _has_room():
			_calm = 0.0
			_wish = "up, the picture is not what is slow"
	elif share > TOO_MANY:
		_calm = 0.0
		_wish = ""
		_bad += 1
		if busy and _bad < BAD_IN_A_ROW and mean < AWFUL:
			return
		_bad = 0
		if _tried_up:
			_patience = minf(_patience * 2.0, 300.0)
			_tried_up = false
		_down(mean)
	else:
		_calm += WINDOW
		_bad = 0
		_useless = 0
		_before = 0.0
		# Menus are easy to draw and say nothing about a fight.
		if busy and _calm > _patience and rung > 0 and share < 0.02 and _has_room():
			_calm = 0.0
			_tried_up = true
			_wish = "up, room to spare"


func _down(mean: float) -> void:
	if rung >= GOOD_ENOUGH and mean < SLOW:
		return
	# Fewer pixels did not help last time: the processor is the slow part, and blur would buy nothing.
	if _before > 0.0 and mean > _before * 0.96:
		_useless += 1
	else:
		_useless = 0
	_before = mean
	if _useless >= 2:
		_hold = 6.0
		_before = 0.0
		return
	if rung < RUNGS.size() - 1:
		# Far behind: do not go down one rung at a time.
		var from := rung
		# On a small screen the top rungs are all the same picture.
		while from < RUNGS.size() - 2 and _lines(from + 1) == _lines(rung) and RUNGS[from + 1].quality == RUNGS[rung].quality:
			from += 1
		var to := mini(from + (2 if mean > 1.0 / 40.0 else 1), RUNGS.size() - 1)
		if rung < GOOD_ENOUGH and mean < SLOW:
			to = mini(to, GOOD_ENOUGH)
		_go(to, "down, %.1f ms" % (mean * 1000.0))


## Would the next rung up fit? Uses the graphics card's own clock where there is one.
func _has_room() -> bool:
	return _fits(rung - 1)


func _fits(to: int) -> bool:
	if _busy_for <= 0.0:
		return to >= rung - 1
	var more := pow(float(_lines(to)) / _lines(rung), 2.0)
	var detail := pow(DETAIL_COST, RUNGS[to].quality - RUNGS[rung].quality)
	return _busy_for * lerpf(1.0, more, 0.8) * detail < TARGET * 1000.0 * (FULL if to > 0 else FULL_AT_TOP)


## As far up as fits, so that one slow evening start does not cost ten blurry rounds.
func _sharpest() -> int:
	var to := rung
	while to > 0 and rung - to < MOST_UP and _fits(to - 1):
		to -= 1
	return to


func _lines(at: int) -> int:
	return mini(RUNGS[at].lines, get_window().size.y)


func _go(to: int, why: String) -> void:
	if _lines(to) == _lines(rung) and RUNGS[to].quality == RUNGS[rung].quality:
		# The same picture, on a small window.
		rung = to
		return
	rung = to
	history.append("%d lines, detail %d (%s)" % [_lines(rung), RUNGS[rung].quality, why])
	Settings.values.rung = rung
	Settings.write()
	_hold = 0.6
	ShadowDetail.hold_filters = true
	_apply()
	ShadowDetail.hold_filters = false


func _apply() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), Settings.values.auto)
	Settings.apply_quality(get_viewport())


func _restart() -> void:
	_clock = 0.0
	_sum = 0.0
	_card = 0.0
	_frames = 0
	_late = 0


## Picture detail right now, 0 to 2.
static func detail() -> int:
	return RUNGS[clampi(Settings.values.rung, 0, RUNGS.size() - 1)].quality if Settings.values.auto else Settings.values.quality


## How much smaller than the window the 3D world is drawn.
static func scale_for(high: int) -> float:
	var lines: int = RUNGS[clampi(Settings.values.rung, 0, RUNGS.size() - 1)].lines if Settings.values.auto else [810, 1080, 1800][Settings.values.quality]
	return clampf(float(lines) / maxi(high, 1), 0.33, 1.0)
