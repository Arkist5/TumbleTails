class_name Entrance
extends Node
## The first seconds in an arena: the camera starts low beside whatever makes the place special and
## sweeps up to exactly where the fight is filmed from, while the animals drop in one by one,
## people last. Later rounds only get a little hop.

## [where the camera starts, what it looks at, the bend its way up goes through].
const SIGHTS := {
	&"globe": [Vector3(-4.6,1.5,11.4),Vector3(.4,3.7,.0),Vector3(-9.5,6.4,20.)],
	&"throne": [Vector3(3.36,1.95,16.14),Vector3(-.5,3.498,-4.6),Vector3(-3.9,6.43,19.7)],
	&"factory": [Vector3(-8.49, 5.42, 12.06), Vector3(-12.57, 5.15, 3.17), Vector3(-16.5, 11.0, 19.46)],
	&"bay": [Vector3(25.3, 1.3, 22.85), Vector3(6.06, .91, 1.65), Vector3(9.47, 8.02, 24.67)],
	&"express": [Vector3(58.6, 0.85, 14.42), Vector3(44.3, 0.86, 0.0), Vector3(-0.5, 9.93, 26.1)],
	&"bakery": [Vector3(11.95, 2.05, 2.9), Vector3(15.2, 0.99, 0.08), Vector3(1.0, 10.33, 15.83)],
	&"ruins": [Vector3(-4.4, 1.3, 3.4), Vector3(0.0, 3.4, -2.7), Vector3(-9.5, 5.5, 13.0)],
	&"earth": [Vector3(3.6, 3.4, -1.0), Vector3(0.0, 4.2, -14.4), Vector3(9.0, 6.5, 11.0)],
	&"wind": [Vector3(-5.2, 1.6, 4.6), Vector3(2.2, 5.6, -10.0), Vector3(-11.0, 6.0, 13.0)],
	&"fire": [Vector3(3.8, 2.7, 4.2), Vector3(0.0, 4.2, -9.0), Vector3(10.0, 5.5, 13.0)],
	&"water": [Vector3(-3.8, 1.5, 6.6), Vector3(0.6, 3.6, -8.0), Vector3(-10.0, 6.0, 14.0)],
	&"gravity": [Vector3(4.2, 1.5, 5.4), Vector3(-0.4, 3.2, -8.0), Vector3(10.0, 6.0, 14.0)],
	&"claw": [Vector3(4.4, 1.9, 5.6), Vector3(-0.6, 4.6, -6.0), Vector3(10.0, 6.0, 14.0)],
	&"stadium": [Vector3(2.6, 1.3, 3.0), Vector3(11.4, 2.7, -0.6), Vector3(-3.0, 6.5, 14.0)],
	&"boss": [Vector3(-3.4, 2.3, 5.2), Vector3(0.3, 1.2, -4.5), Vector3(-9.5, 5.5, 13.0)],
}
const FALL_FROM := 5.6
const FIRST_IN := 0.5
const LAST_IN := 1.4
## The camera arrives this long after the counting has begun.
const OVERLAP := 0.62
## An impatient thumb: how fast the rest of the sweep goes.
const HURRIED := 0.3

var game: Match
## Where everybody is going to stand. Empty when no entrance is running.
var spots: Dictionary[Fighter, Transform3D] = {}

var _time := 0.0
var _length := 1.0
var _rate := 1.0
var _due: Dictionary[Fighter, float] = {}
var _landed: Dictionary[Fighter, float] = {}
var _sweeping := false


func is_sweeping() -> bool:
	return _sweeping


## The train needs a wide lens to keep the wheels and moon together in
## the title shot. Ease back to the usual lens before returning to play.
func lens(normal: float) -> float:
	if not _sweeping or Cast.plain_arena:
		return normal
	match game.setup.place().id:
		&"throne":
			return lerpf(39.0,normal,smoothstep(.23,.98,_time/_length))
		&"factory":
			return lerpf(46.0, normal, smoothstep(.35, .99, _time / _length))
		&"bay":
			return lerpf(46.0, normal, smoothstep(.28, .97, _time / _length))
		&"express":
			return lerpf(48.0, normal, smoothstep(.24, .92, _time / _length))
	return normal


## seconds: until the counting starts.
func start(seconds: float) -> void:
	_time = 0.0
	_rate = 1.0
	_length = seconds + OVERLAP
	_sweeping = true
	spots.clear()
	_due.clear()
	_landed.clear()
	var order := game.fighters.duplicate()
	order.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		return a.seat < b.seat if a.is_bot == b.is_bot else a.is_bot)
	for index in order.size():
		var fighter: Fighter = order[index]
		spots[fighter] = Transform3D(Basis(Vector3.UP, fighter.facing), fighter.global_position)
		_due[fighter] = lerpf(FIRST_IN, LAST_IN, index / maxf(order.size() - 1.0, 1.0))
		fighter.skin.visible = false


## A small drop at the start of a later round, everybody at a slightly different height.
func hop() -> void:
	cancel()
	for index in game.fighters.size():
		var fighter := game.fighters[index]
		var spot := fighter.global_position
		fighter.spawn(spot + Vector3.UP * (0.7 + 0.24 * ((index * 5) % 8)), fighter.facing)


func cancel() -> void:
	_sweeping = false
	_due.clear()
	_landed.clear()
	spots.clear()


## Once per physics tick while everybody is held.
func advance(delta: float) -> void:
	if spots.is_empty():
		return
	_time += delta * _rate
	for fighter: Fighter in _due.keys():
		if _time >= _due[fighter]:
			_due.erase(fighter)
			_landed[fighter] = 0.0
			var spot := spots[fighter]
			fighter.spawn(spot.origin + Vector3.UP * FALL_FROM, fighter.facing)
			fighter.skin.settle()
	for fighter: Fighter in _landed:
		if fighter.is_grounded():
			_landed[fighter] += delta
			# Some of the bots greet the crowd.
			if fighter.is_bot and fighter.seat % 3 != 1 and _landed[fighter] > 0.2 and _landed[fighter] < 0.3:
				fighter.intent.emote = 1 if fighter.seat % 3 == 0 else 3


## Everybody to their places at once.
func finish() -> void:
	if spots.is_empty():
		return
	for fighter: Fighter in spots:
		if _due.has(fighter) or not fighter.is_grounded():
			fighter.spawn(spots[fighter].origin, fighter.facing)
	_due.clear()
	_rate = maxf(1.0, (_length - _time) / HURRIED)


func _input(event: InputEvent) -> void:
	if not _sweeping or _rate > 1.0 or game.phase != Match.Phase.INTRO or get_tree().paused or _time < 0.35:
		return
	if event is InputEventJoypadButton and event.button_index != JOY_BUTTON_START or event is InputEventKey and event.keycode != KEY_ESCAPE or event is InputEventMouseButton:
		if event.is_pressed() and not event.is_echo():
			game.hurry()


## The sweep, laid over the fight camera's own place so that it ends exactly there.
func shoot(to: Transform3D, reach: float) -> Transform3D:
	var share := clampf(_time / _length, 0.0, 1.0)
	if share >= 1.0:
		_sweeping = false
		return to
	var sight: Array = _sight()
	# A slow push while the name comes in, then up and away, and a soft arrival.
	var go := smoothstep(0.2, 1.0, share)
	go = go * go * (3.0 - 2.0 * go) * 0.35 + go * 0.65
	var s := lerpf(0.09 * share, 1.0, go)
	var a: Vector3 = sight[0]
	var b: Vector3 = sight[2]
	var eye := a.lerp(b, s).lerp(b.lerp(to.origin, s), s)
	var end := to.origin - to.basis.z * reach
	var look: Vector3 = (sight[1] as Vector3).lerp(end, smoothstep(0.0, 1.0, s))
	var pose := Transform3D(Basis.IDENTITY, eye).looking_at(look)
	# The last bit of tilt that looking at a point cannot give.
	return Transform3D(Basis(pose.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), smoothstep(0.7, 1.0, s))), eye)


func _sight() -> Array:
	var id: StringName = game.setup.place().id
	if SIGHTS.has(id) and not Cast.plain_arena:
		return SIGHTS[id]
	var area := game.arena.focus()
	var middle := area.get_center()
	var half := area.size * 0.5
	return [middle + Vector3(-half.x * 0.5, 0.8, half.z * 0.6), middle + Vector3(0, 1.0, -half.z * 0.6), middle + Vector3(-half.x, 6.0, half.z * 1.8)]
