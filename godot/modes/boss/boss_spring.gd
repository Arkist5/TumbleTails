class_name BossSpring
extends RefCounted
## One value on a spring, a float or a Vector3. Low damping overshoots, which is what makes a toy look alive.

var at: Variant
var speed: Variant
var goal: Variant
## Swings per second, and how soon they die down: 1 has no overshoot at all.
var quick := 4.0
var damp := 0.5


func _init(start: Variant, swings := 4.0, damping := 0.5) -> void:
	at = start
	goal = start
	speed = start * 0.0
	quick = swings
	damp = damping


func step(delta: float) -> Variant:
	var omega := TAU * quick
	# In small steps, or a stiff one runs away on a long tick.
	var parts := ceili(omega * delta / 0.4)
	var bit := delta / parts
	for part in parts:
		speed += ((goal - at) * omega * omega - speed * 2.0 * damp * omega) * bit
		at += speed * bit
	return at


func put(value: Variant) -> void:
	at = value
	goal = value
	speed = value * 0.0


func kick(by: Variant) -> void:
	speed += by
