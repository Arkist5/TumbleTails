extends RefCounted
## An animal thrown past somebody's own camera would fill their whole picture. While it is that close
## it leaves that one picture; its shadow, its name and every other view keep it.
## Uses the two layers of Foreground: each personal camera sees only its own.

const Foreground = preload("res://front/camera/foreground.gd")
const NEAR := 2.8
## It has to be this far away again before it is back, so nobody flickers on the edge.
const AGAIN := 3.3
const EVERYBODY := 1

## Which pictures an animal is out of: FIRST, SECOND, both or none.
var _out: Dictionary[Fighter, int] = {}


## eyes: seat -> the camera of that person.
func clear(fighters: Array[Fighter], eyes: Dictionary[int, Camera3D]) -> void:
	for fighter in fighters:
		var was: int = _out.get(fighter, 0)
		var now := 0
		for seat in eyes:
			if fighter.seat == seat:
				continue
			var own := Foreground.FIRST if seat == 0 else Foreground.SECOND
			if eyes[seat].global_position.distance_to(fighter.center()) < (AGAIN if was & own else NEAR):
				now |= own
		if now != was:
			_out[fighter] = now
			_move(fighter, now)


func _move(fighter: Fighter, out: int) -> void:
	for part: VisualInstance3D in fighter.skin.find_children("*", "VisualInstance3D", true, false):
		# Leave alone what never was for everybody.
		if out and part.layers & EVERYBODY:
			part.set_meta(&"left_out", true)
			part.layers &= ~EVERYBODY
		if part.has_meta(&"left_out"):
			part.layers = part.layers & ~Foreground.BOTH | (Foreground.BOTH & ~out)
			if out == 0:
				part.layers = part.layers & ~Foreground.BOTH | EVERYBODY
				part.remove_meta(&"left_out")
