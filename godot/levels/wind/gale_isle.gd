class_name GaleIsle
extends RuinsStone
## A floating island. When its time comes it comes loose, drifts off on the wind and sinks into the clouds.

const HANG := 1.1

var _aft := 0.0
var _off := Vector3.ZERO


func fall() -> void:
	if state >= State.FALLING:
		return
	state = State.FALLING
	_aft = 0.0
	_off = lean
	collision_layer = PROP
	freeze = false
	gravity_scale = 0.0
	linear_damp = 0.0
	mass = 4000.0
	angular_velocity = Vector3.UP.cross(lean) * -0.02 + Vector3.UP * (0.07 if int(_seed) % 2 else -0.07)
	linear_velocity = lean * 0.7


func _physics_process(delta: float) -> void:
	if state != State.FALLING:
		return
	_aft += delta
	# Slow at first: time for whoever is aboard to jump for it.
	var go := smoothstep(0.3, 3.0, _aft)
	linear_velocity = _off * lerpf(0.7, 3.4, go) + Vector3.DOWN * lerpf(0.15, 2.4, smoothstep(HANG, 4.0, _aft)) + Vector3.UP * sin(_aft * 2.4) * 0.12
	_set_warn(maxf(0.0, _warn - delta * 0.7))
	if position.y < _home.origin.y - 13.0:
		state = State.GONE
		visible = false
		freeze = true
		collision_layer = 0


func stand() -> void:
	super()
	mass = 900.0
