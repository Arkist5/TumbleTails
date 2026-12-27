class_name CastleCake
extends RigidBody3D
## A slice with a cherry on it. Light enough for one, and every king wants it.

var by: Fighter
## The place it grew at, by number.
var spot := 0
var gone := false
var _age := 0.0
var _art := Node3D.new()
var _speed := 0.0
var _wobble := CastleKingArt.Spring.new(300.0, 9.0)


func setup(at: Vector3, from_spot: int) -> void:
	spot = from_spot
	mass = 3.0
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	continuous_cd = true
	angular_damp = 2.0
	linear_damp = 0.3
	position = at + Vector3.UP * 0.6
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.62, 0.5, 0.62)
	holder.shape = shape
	add_child(holder)
	add_child(_art)
	_art.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	CastleKingArt.part("Cake", _art)
	add_to_group(&"castle_cakes")
	Bus.thrown.connect(_on_thrown)


func _on_thrown(who: Fighter, what: Node3D, _power: float) -> void:
	if what == self:
		by = who


func carrier() -> Fighter:
	return Grip._who_holds(self)


func _physics_process(delta: float) -> void:
	_age += delta
	if carrier():
		by = carrier()


## Fresh sponge: it quivers when it is set down or snatched up.
func _process(delta: float) -> void:
	var push := (linear_velocity.y - _speed) / maxf(delta, 0.008)
	_speed = lerpf(_speed, linear_velocity.y, 1.0 - exp(-20.0 * delta))
	var squash := clampf(_wobble.step(-clampf(push, -60.0, 60.0) * 0.004, delta), -0.22, 0.22)
	var grown := Look.ease_back(clampf(_age / 0.35, 0.05, 1.0))
	_art.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6) * grown
	_art.position.y = -0.25 * (1.0 - _art.scale.y)


func vanish() -> void:
	if gone:
		return
	gone = true
	for fighter in Fighter.all:
		if fighter.grip.prop == self:
			fighter.grip.let_go()
	queue_free()
