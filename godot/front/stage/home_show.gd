class_name HomeShow
extends RefCounted
## What the five on the home screen get up to between themselves: a wave, a play fight that Mochi always seems to
## win, a dragon's sneeze that frightens the others, a dance that catches on. In between they are left alone.

## Animal: [where it stands, which way it faces].
const SPOTS := {
	0: [Vector3(-0.95, 0, 0.9), 0.3], 1: [Vector3(1.0, 0, 1.2), -0.1], 4: [Vector3(-1.75, 0, -1.3), 0.3],
	3: [Vector3(2.15, 0, 0.9), -0.3], 11: [Vector3(0.42, 0, -1.6), 0.05],
}
const PUP := 0
const BUN := 1
const FOX := 3
const PANDA := 4
const DRAGON := 11
const REST := Vector2(4.5, 7.5)
## Seconds in the air of a little hop, so that the feet come down on the beat.
const AIR := 0.3
const BPM := 112.0

## Called with a spot where a blow landed.
var on_blow := Callable()
var cast: Dictionary[int, Mascot] = {}
## Beats of the music so far, below zero without any.
var beat := Callable()
## The beat a scene that keeps time began on.
var _began := -1.0

var _script: Array = []
var _clock := 0.0
var _next := 0
var _wait := 0.6
var _turn := 0


func add_to(parent: Node3D) -> void:
	for animal: int in SPOTS:
		var mascot := Mascot.new(animal)
		mascot.position = SPOTS[animal][0]
		mascot.rotation.y = SPOTS[animal][1]
		parent.add_child(mascot)
		cast[animal] = mascot


func step(delta: float) -> void:
	if _script.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			begin([_hello, _groove, _fight, _sneeze, _dance][_turn % 5])
			_turn += 1
		return
	_clock += delta
	if _began >= 0.0 and beat.is_valid() and beat.call() >= 0.0:
		# A stutter holds up the picture but not the music: stay with the music.
		var off := wrapf(beat.call() - _began - _clock * BPM / 60.0, -0.5, 0.5) * 60.0 / BPM
		_clock += off * minf(1.0, delta * 5.0)
	while _next < _script.size() and _clock >= _script[_next][0]:
		(_script[_next][1] as Callable).call()
		_next += 1
	if _next >= _script.size():
		_script = []
		_wait = randf_range(REST.x, REST.y)
		for mascot: Mascot in cast.values():
			mascot.play(&"idle")


func begin(scene: Callable) -> void:
	_began = -1.0
	_script = scene.call()
	_script.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_clock = 0.0
	_next = 0


## The cues close over this RefCounted. Release them even if we leave mid-scene.
func stop() -> void:
	_script.clear()


## [when, who, what, side]: one move.
func _do(when: float, who: int, move: StringName, side := 1) -> Array:
	return [when, func() -> void: cast[who].act(move, side)]


func _others_look(at: int, seconds: float, but: Array = []) -> void:
	for animal in cast:
		if animal != at and not but.has(animal):
			cast[animal].look_at_mate(cast[at], seconds)


func _home(animal: int) -> void:
	cast[animal].go(SPOTS[animal][0], SPOTS[animal][1])


func _hello() -> Array:
	return [
		[0.0, func() -> void:
			for mascot: Mascot in cast.values():
				mascot.look_at_camera(2.5)],
		_do(0.1, PUP, &"wave"), _do(0.5, BUN, &"wave", -1), _do(0.8, PANDA, &"wave"), _do(1.1, FOX, &"proud"), _do(1.2, DRAGON, &"wave", -1),
		[1.75, func() -> void: cast[PUP].hop()],
		[3.6, func() -> void: pass],
	]


func _fight() -> Array:
	# A paw's length apart, both turned out a little so their faces show.
	var left := Vector3(-0.85, 0, 1.3)
	var right := Vector3(0.33, 0, 1.3)
	var pup_way := PI * 0.5 - 0.5
	var bun_way := -PI * 0.5 + 0.3
	var kick: Dictionary = Tuning.ATTACKS[&"kick"]
	var punch: Dictionary = Tuning.ATTACKS[&"punch"]
	return [
		[0.0, func() -> void:
			cast[PUP].look_at_mate(cast[BUN], 2.0)
			cast[BUN].look_at_mate(cast[PUP], 2.0)
			cast[PUP].act(&"")
			cast[BUN].act(&"")
			cast[PUP].go(left, pup_way)
			cast[BUN].go(right, bun_way)],
		[0.9, _others_look.bind(PUP, 3.5, [BUN])],
		[1.3, func() -> void:
			cast[PUP].square_up(true)
			cast[BUN].square_up(true)],
		[2.2, func() -> void:
			cast[PUP].square_up(false)
			cast[PUP].strike(&"punch", 1, 0.25)],
		[2.2 + punch.extend, func() -> void: cast[BUN].block_blow(cast[PUP])],
		[2.75, func() -> void: cast[PUP].strike(&"punch", -1, 0.25)],
		[2.75 + punch.extend, func() -> void: cast[BUN].block_blow(cast[PUP])],
		[3.4, func() -> void:
			cast[BUN].square_up(false)
			cast[BUN].go(cast[PUP].global_spot() + Vector3(1.1, 0, 0), bun_way)],
		[3.75, func() -> void: cast[BUN].strike(&"kick", 1, 0.3)],
		[3.75 + kick.extend, func() -> void:
			cast[PUP].take_blow(cast[BUN], 8.0, 2.4, 3.9)
			if on_blow:
				on_blow.call(cast[PUP].global_spot() + Vector3(0.3, 0.9, 0.1))],
		_do(4.05, DRAGON, &"cheer"), _do(4.15, FOX, &"slow_clap"), _do(4.25, PANDA, &"clap"),
		[4.7, func() -> void: cast[PUP].daze(1.9)],
		[4.9, func() -> void:
			cast[BUN].act(&"victory")
			cast[BUN].face(-0.1)],
		[6.7, func() -> void:
			cast[PUP].face(0.7)
			cast[PUP].act(&"laugh")],
		_do(7.0, DRAGON, &""), _do(7.1, PANDA, &""), _do(7.3, FOX, &""),
		[7.6, func() -> void:
			cast[BUN].act(&"")
			cast[BUN].look_at_mate(cast[PUP], 1.6)],
		_do(7.8, BUN, &"laugh", -1),
		[9.2, _home.bind(PUP)], [9.5, _home.bind(BUN)],
		[11.0, func() -> void: pass],
	]


func _sneeze() -> Array:
	var out: Array = [
		_do(0.0, DRAGON, &"antic"),
		[0.6, _others_look.bind(DRAGON, 1.0)],
		_do(2.5, DRAGON, &"proud"),
		[2.7, _others_look.bind(DRAGON, 1.6)],
		_do(3.3, PUP, &"laugh"), _do(3.5, PANDA, &"clap"), _do(3.6, BUN, &"laugh", -1), _do(3.9, FOX, &"slow_clap"),
		[6.4, func() -> void: pass],
	]
	# The first puff catches everybody, the nearest first.
	var jump := 1.2
	for animal: int in [PANDA, BUN, PUP, FOX]:
		out.append(_do(jump, animal, &"startle"))
		jump += 0.07
	return out


## Two bars of hopping in turns to the tune, two together, and a cheer.
func _groove() -> Array:
	var long := 60.0 / BPM
	var now: float = beat.call() if beat.is_valid() else -1.0
	_began = now
	# The next bar, or the one after when that is too soon to get ready.
	var first := (ceilf(now / 4.0 + 0.2) * 4.0 - now) * long if now >= 0.0 else long
	var out: Array = [
		[0.0, func() -> void:
			for mascot: Mascot in cast.values():
				mascot.square_up(false)
				mascot.look_at_camera(first + 16.0 * long)],
	]
	for count in 16:
		for animal: int in cast:
			if count >= 8 or (count % 2 == 0) == (animal in [PUP, DRAGON, FOX]):
				if count < 8 or count % 2 == 0:
					out.append([first + count * long - AIR, func() -> void: cast[animal].bounce(0.7)])
	for animal: int in cast:
		out.append(_do(first + 16.0 * long, animal, &"cheer", 1 if animal in [PUP, FOX] else -1))
	out.append([first + 16.0 * long + 2.4, func() -> void: pass])
	return out


func _dance() -> Array:
	return [
		_do(0.0, PANDA, &"victory"), [0.7, _others_look.bind(PANDA, 1.5)],
		_do(2.0, PUP, &"victory"), _do(2.8, BUN, &"dance"), _do(3.4, DRAGON, &"dance", -1),
		[3.2, func() -> void: cast[FOX].look_at_camera(1.2)],
		_do(4.6, FOX, &"victory"),
		[8.2, func() -> void: pass],
	]
