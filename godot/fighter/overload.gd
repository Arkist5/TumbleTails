class_name Overload
## Watches what a tick really costs. When the machine is falling behind, calm animals get by with fewer poses
## a second and simpler faces, so the game itself never has to slow down. Steering, blows, bodies and
## the answer to a button are the same at every level.

const MOST := 3
## Milliseconds a tick may take before the next level. The game slows down at 8.3.
const LIMIT: Array[float] = [3.5, 4.75, 6.0]
## A level is given back once ticks have been this much cheaper than its limit, for this long.
const EASED := 0.6
const PATIENCE := 240
## Ticks a new level gets to show what it saves.
const WAIT := 40

## 0 when all is well, up to MOST.
static var level := 0
## Tests that need every tick alike hold the level where they put it.
static var held := false
## Smoothed cost of a tick in milliseconds.
static var cost := 0.0

static var _last := 0
static var _frame := -1
static var _alone := false
static var _wait := 0
static var _calm := 0


## Once a tick, always from the same place in it. Two ticks in one drawn frame follow each other directly,
## so the time between is one whole tick, engine included. A frame with a single tick is keeping up.
static func tick() -> void:
	var now := Time.get_ticks_usec()
	var frame := Engine.get_process_frames()
	if frame == _frame:
		note((now - _last) / 1000.0)
		_alone = false
	else:
		if _alone:
			note(0.0)
		_alone = true
	_frame = frame
	_last = now


static func note(took: float) -> void:
	# One long hitch says nothing about the next tick.
	cost = lerpf(cost, minf(took, 12.0), 0.03)
	if held:
		return
	_wait -= 1
	if level < MOST and cost > LIMIT[level]:
		_calm = 0
		if _wait <= 0:
			level += 1
			_wait = WAIT
	elif level > 0 and cost < LIMIT[level - 1] * EASED:
		_calm += 1
		if _calm >= PATIENCE:
			level -= 1
			_calm = 0
	else:
		_calm = 0


static func reset() -> void:
	level = 0
	cost = 0.0
	_wait = 0
	_calm = 0
