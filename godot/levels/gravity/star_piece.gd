class_name StarPiece
extends RuinsStone
## A piece of the observatory. When its time comes it lets go of the rest and floats away,
## slowly enough that whoever is aboard can ride it for a moment and still jump back.

const RIDE := 6.5

## 1 for the back, which sails up, to -1 for the front, which must not rise into the view.
var climb := 1.0
var _lean_axis := Vector3.RIGHT


func fall() -> void:
	if state >= State.FALLING:
		return
	state = State.FALLING
	_age = 0.0
	_lean_axis = Vector3.UP.cross(lean).normalized()


func stand() -> void:
	super()
	scale = Vector3.ONE


func _physics_process(delta: float) -> void:
	if state != State.FALLING:
		return
	_age += delta
	var t := _age
	var lift := 0.0
	if climb > 0.2:
		lift = 0.42 * t * t * climb
	else:
		# The front bobs up as it comes free, then sinks out of the picture.
		lift = 0.5 * sin(minf(t * 1.3, PI / 2.0)) - 0.34 * maxf(0.0, t - 1.4) ** 2.2
	var out := 0.16 * t * t + 0.25 * t
	var turned := Basis(_lean_axis, 0.022 * t * t) * Basis(Vector3.UP, 0.012 * t * t * (1.0 if int(_seed) % 2 else -1.0))
	transform = Transform3D(turned, _home.origin + lean * out + Vector3.UP * lift)
	_set_warn(maxf(0.0, _warn - delta * 0.7))
	if t > RIDE - 1.0:
		collision_layer = 0
		for piece in _art:
			piece.scale = Vector3.ONE * maxf(0.01, RIDE - t)
	if t > RIDE:
		state = State.GONE
		visible = false
		for piece in _art:
			piece.scale = Vector3.ONE
