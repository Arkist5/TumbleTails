class_name Chance
extends RefCounted
## One thing the arena offers a clever animal right now: where to stand, what to hit, and who
## would be sorry. Levels hand these out in Arena.chances(); bots know nothing else about gimmicks.

## The same thing keeps its id from one moment to the next, so a bot can go on working at it.
var id: StringName
## What to do once there: kick it, grab it, stomp (come down hard), or go (being there is enough).
## Traps are no place to go: `aim` is where somebody you are carrying ought to land.
var move: StringName
## INF for "wherever somebody is".
var stand := Vector3.INF
## What to face while doing it.
var aim := Vector3.INF
## Seconds between the deed and the trouble.
var delay := 0.0
## How good it is with nobody in the way. 1 is "drop everything".
var worth := 0.0
## (spot, seconds from now) -> how badly somebody there gets it, 0 to 1.
var catches := Callable()
## (who) -> may this one? Left out: anybody.
var only := Callable()
## (own spot) -> how much of `worth` counts for somebody who is there now. Left out: all of it.
var suits := Callable()


static func make(what: StringName, deed: StringName, at: Vector3, face := Vector3.INF) -> Chance:
	var chance := Chance.new()
	chance.id = what
	chance.move = deed
	chance.stand = at
	chance.aim = face if face != Vector3.INF else at
	return chance


## A spot somebody can be thrown or knocked into, from now until `seconds` from now.
static func trap(what: StringName, at: Vector3, how_bad: float) -> Chance:
	var chance := make(what, &"trap", at)
	chance.worth = how_bad
	return chance


## Loose things lying still where one can walk, to be grabbed and hurled.
static func loose(props: Array, arena: Arena) -> Array[Chance]:
	var out: Array[Chance] = []
	for i in props.size():
		var prop: RuinsProp = props[i]
		if prop.is_gone() or prop.freeze or prop.collision_layer == 0 or prop.linear_velocity.length_squared() > 2.0:
			continue
		var at := prop.global_position
		if not arena.is_safe(at + Vector3.UP * 0.2, 1.5):
			continue
		var chance := make(StringName("prop%d" % i), &"grab", at)
		chance.worth = 0.3
		out.append(chance)
	return out
