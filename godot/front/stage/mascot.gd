class_name Mascot
extends Node3D
## An animal that acts without a match: home, line-up and podium. It moves exactly as it does in a fight, through a
## puppet with the real Motion, and knows a few parts to play. Somebody else may direct it one move at a time.

## What each part does, over and over: [move, seconds]. No seconds means until the move ends by itself,
## an empty move is standing about, and `loses` is whatever this animal does about losing.
const PARTS := {
	&"idle": [["", 2.6], ["fidget", 0.0], ["", 3.4], ["antic", 6.5], ["", 3.0], ["fidget", 0.0]],
	&"wave": [["wave", 0.0], ["", 2.4], ["fidget", 0.0], ["", 2.0]],
	&"dance": [["victory", 6.2], ["cheer", 2.5], ["victory", 5.4], ["proud", 2.8], ["victory", 5.4], ["laugh", 0.0]],
	&"clap": [["clap", 3.8], ["cheer", 2.4], ["clap", 3.0], ["fidget", 0.0]],
	&"slow_clap": [["slow_clap", 5.0], ["fidget", 0.0], ["slow_clap", 4.0], ["proud", 2.8]],
	&"cheer": [["victory", 4.6], ["proud", 4.0]],
	&"sulk": [["loses", 0.0], ["sulk", 3.7]],
}
const HOP := 4.3
## Close enough to where it was sent, in metres.
const THERE := 0.09

var skin: AnimalSkin
var skeleton: Skeleton3D
var animal := 0
var mode := &"idle"
## Shifts the part so a row of animals never moves in step.
var phase := 0.0

var _puppet := MotionStandIn.new()
var _scene: Array = PARTS[&"idle"]
var _at := -1
var _left := 0.0
var _until_done := false
var _own_time := true
var _dizzy := 0.0
## Where it was sent, and which way to face there.
var _goal := Vector3.INF
var _turn := 0.0
var _haste := 1.0


func _init(which := 0) -> void:
	animal = which
	phase = which * 1.37


func _ready() -> void:
	_puppet.quiet = true
	_puppet.animal = animal
	_puppet.facing = global_rotation.y
	_turn = global_rotation.y
	var floor_level := global_position.y
	_puppet.height = func(_x: float, _z: float) -> float: return floor_level
	add_child(_puppet)
	skin = _puppet.skin
	skeleton = skin.skeleton
	Cast.dress(skin, animal)
	_left = fmod(phase, 2.0)
	_step(1.0 / 60.0)


## Takes up a part and stays in it.
func play(next: StringName) -> void:
	mode = next
	_scene = PARTS.get(next, PARTS[&"idle"])
	_at = -1
	_left = 0.0 if next != &"idle" else fmod(phase, 2.0)
	_until_done = false


## One move, now. The part it was playing waits until `play` is called again.
func act(move: StringName, side := 1) -> void:
	mode = &"told"
	_puppet.intent.guard = false
	if move == &"":
		_puppet.motion.stop()
	else:
		_puppet.motion.play(move, side)


## Fists up, or down again.
func square_up(on: bool) -> void:
	mode = &"told"
	_puppet.intent.guard = on


## A happy little jump, for being picked or poked.
func hop() -> void:
	if _puppet.grounded:
		_puppet.jump(HOP)


## A smaller one, for trying something on. Flipping quickly does not keep it in the air.
func bounce(share := 0.5) -> void:
	if _puppet.grounded:
		_puppet.jump(HOP * share)


## Drops in from above, onto the spot it stands on.
func arrive(from := 1.5) -> void:
	_puppet.global_position.y += from
	_puppet.jump(-1.0)
	_step(1.0 / 60.0)


## `lunge` is how much of the step forward to take: nobody bumps into anybody here.
func strike(move: StringName, side: int, lunge := 1.0) -> void:
	_puppet.motion.play(move, side)
	_puppet.speed += Vector3(sin(_puppet.facing), 0, cos(_puppet.facing)) * float(Tuning.ATTACKS[move].step) * lunge


## Takes a blow and goes flying, just far enough.
func take_blow(by: Mascot, power: float, back: float, up: float) -> void:
	var way := global_spot() - by.global_spot()
	way.y = 0.0
	way = way.normalized()
	_puppet.intent.guard = false
	_puppet.motion.struck(by._puppet, power, way)
	_puppet.speed = way * back
	if up > 0.0:
		_puppet.speed.y = up
		_puppet.grounded = false
	skin.set_mood(&"hurt", 0.7)


## Stopped it with its paws.
func block_blow(by: Mascot) -> void:
	_puppet.motion.play(&"guard_hit")
	_puppet.speed = (global_spot() - by.global_spot()).normalized() * 1.6


func daze(seconds: float) -> void:
	_dizzy = seconds
	skin.set_mood(&"dizzy", seconds)


## Walks somewhere and then faces `turn`.
func go(to: Vector3, turn: float, haste := 1.0) -> void:
	_goal = to
	_turn = turn
	_haste = haste


func face(turn: float) -> void:
	_turn = turn


func is_there() -> bool:
	return _goal == Vector3.INF


## Where it really is; the node itself stays at its spot.
func global_spot() -> Vector3:
	return _puppet.global_position


func look_at_spot(at: Vector3, seconds: float) -> void:
	_puppet.motion.wits.notice(at, seconds, 1)


func look_at_mate(mate: Mascot, seconds: float) -> void:
	_puppet.motion.wits.notice(mate._puppet, seconds, 1)


func look_at_camera(seconds: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye:
		look_at_spot(eye.global_position, seconds)


## For somebody else moving this node about: `next` is one of idle, run, air, guard or carry, at `speed` metres a second.
func advance(next: StringName, speed: float, delta: float) -> void:
	_own_time = false
	mode = next
	_puppet.float_free = true
	_puppet.facing = global_rotation.y
	_puppet.speed = global_basis.z.normalized() * speed
	_puppet.global_position = global_position
	_puppet.grounded = next != &"air"
	_puppet.intent.guard = next == &"guard"
	_puppet.motion.inputs.holding = next == &"carry"
	_puppet.motion.inputs.carry = 1.0 if next == &"carry" else 0.0
	_step(delta)


func _process(delta: float) -> void:
	if _own_time and is_visible_in_tree():
		_perform(delta)
		_step(delta)


func _step(delta: float) -> void:
	delta = minf(delta, 0.1)
	_dizzy = maxf(0.0, _dizzy - delta)
	_puppet.motion.inputs.dizzy = minf(1.0, _dizzy)
	var parts := maxi(ceili(delta * 60.0 - 0.01), 1)
	for part in parts:
		if _own_time:
			_steer(delta / parts)
		_puppet.tick(delta / parts)
	_puppet.show_pose()


func _steer(dt: float) -> void:
	var intent := _puppet.intent
	intent.move = Vector2.ZERO
	if _goal != Vector3.INF:
		var way := _goal - _puppet.global_position
		way.y = 0.0
		if way.length() < THERE:
			_goal = Vector3.INF
		else:
			var pace := clampf(way.length() * 1.6, 0.16, 0.6 * _haste)
			intent.move = Vector2(way.x, way.z).normalized() * pace
			return
	if _puppet.grounded:
		_puppet.facing = lerp_angle(_puppet.facing, _turn, 1.0 - exp(-7.0 * dt))


func _perform(delta: float) -> void:
	if mode == &"told" or not _puppet.grounded or _goal != Vector3.INF:
		return
	_left -= delta
	if _left > 0.0 or _until_done and _puppet.motion.playing() != &"":
		return
	_at = (_at + 1) % _scene.size()
	var move := StringName(_scene[_at][0])
	_left = float(_scene[_at][1]) * randf_range(0.85, 1.2)
	_until_done = _left == 0.0
	if _until_done:
		# At least long enough to have begun.
		_left = 0.1
	if move == &"loses":
		move = _puppet.motion.flavour.loses
	if move == &"":
		_puppet.motion.stop()
		if randf() < 0.6:
			look_at_camera(randf_range(1.2, 2.4))
	else:
		_puppet.motion.play(move, 1 if randf() < 0.5 else -1)


## How this one claps for somebody else: gladly, or not.
func applause() -> StringName:
	return MotionFlavour.of(animal).applause
