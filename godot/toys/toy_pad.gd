class_name ToyPad
extends StaticBody3D
## A cushion somebody left on the floor. Up goes the next animal to touch it, whoever that is.

static var all: Array[ToyPad] = []

var by: Fighter
var armed := false

var _on: Node3D
var _on_at := Vector3.ZERO
var _age := 0.0
var _press := 0.0
var _victim: Fighter
var _look: MeshInstance3D
var _fall := 0.0
var _normal := Vector3.UP
var _clear_of_owner := false


func _init(from: Fighter, floor_: Dictionary) -> void:
	by = from
	_on = floor_.collider
	_on_at = _on.global_transform.affine_inverse() * (floor_.position as Vector3)
	position = floor_.position
	_normal = floor_.normal
	rotation.y = from.facing + PI
	collision_layer = Layers.PROP
	collision_mask = 0
	add_to_group(&"toy_bits")


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)
	for fighter in Fighter.all:
		fighter.driver.ignore(self, false)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var node := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 0.38
	disc.height = 0.16
	node.shape = disc
	node.position.y = 0.08
	add_child(node)
	_look = ToyArt.part(&"cushion")
	add_child(_look)
	for fighter in Fighter.all:
		fighter.driver.ignore(self, true)
		for part in fighter.body.bodies:
			add_collision_exception_with(part)


## Kicked before anybody sat on it: a sad little noise.
func struck(_by: Fighter, _move: StringName, _power: float, _point: Vector3, _direction: Vector3) -> void:
	_deflate()


func _physics_process(dt: float) -> void:
	_age += dt
	_follow_floor(dt)
	if _victim:
		_press += dt
		if _press >= 0.07:
			_launch(_victim)
		return
	if _age > ToyTuning.CUSHION.lasts:
		_deflate()
		return
	armed = _age >= ToyTuning.CUSHION.arms
	if not armed:
		return
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or other.safe > 0.0 or other.hand.trap or other.state == Fighter.State.HANGING:
			continue
		var at := other.center() - Vector3.UP * 0.2 if other.is_limp() else other.global_position
		var gap := at - global_position
		var high := gap.y
		gap.y = 0.0
		var on := gap.length() < ToyTuning.CUSHION.reach and high > -0.3 and high < (0.55 if other.is_limp() else 0.32)
		if other == by and not _clear_of_owner:
			_clear_of_owner = not on
			continue
		if on and (other.is_grounded() or other.velocity().y < 0.5):
			_victim = other
			return


## Floors here rise, tilt and fall.
func _follow_floor(dt: float) -> void:
	if is_instance_valid(_on) and _on.is_inside_tree() and not (_on is RigidBody3D and not (_on as RigidBody3D).freeze):
		global_position = _on.global_transform * _on_at
		return
	_fall += 20.0 * dt
	global_position.y -= _fall * dt
	if _fall > 24.0:
		queue_free()


func _launch(who: Fighter) -> void:
	var t: Dictionary = ToyTuning.CUSHION
	Bus.arena_moment.emit(&"toy_cushion", global_position, 1.0)
	ToyFx.wind(global_position + Vector3.UP * 0.2)
	var speed := who.velocity()
	var credit := who.last_hit_by
	if who.take_hit(null, &"toy_cushion", t.power, global_position, Vector3.UP):
		if by != who and is_instance_valid(by) and not by.is_ally(who):
			credit = by
		if credit:
			who.note_hit(credit)
	if who.state != Fighter.State.OUT and who.state != Fighter.State.RECOVERING:
		var flat := Vector3(speed.x, 0, speed.z).limit_length(6.0)
		var up: float = t.up * ToyDrops.lightness()
		if who.state != Fighter.State.KNOCKED_OUT:
			who.hurt.tumble(0.4)
		who.body.fling(flat + Vector3.UP * up, Vector3(randf_range(-3, 3), randf_range(-5, 5), randf_range(-3, 3)) + Vector3(flat.z, 0, -flat.x) * 0.9)
		who.skin.set_mood(&"scared", 1.2)
	ToyFx.scrap(_look, Vector3.UP * 5.5 + global_basis.z * -2.0, 1.4, ToyFx.Goes.BALLOON)
	queue_free()


func _deflate() -> void:
	Bus.arena_moment.emit(&"toy_cushion_leak", global_position, 0.5)
	ToyFx.scrap(_look, Vector3.UP * 3.5, 1.2, ToyFx.Goes.BALLOON)
	queue_free()


## Breathing, so it is seen, and squashed under whoever has just made a mistake.
func _process(_delta: float) -> void:
	var puff := 1.0 + 0.05 * sin(_age * 4.0)
	var grow := Look.ease_back(clampf(_age / 0.3, 0.05, 1.0))
	var flat := 1.0 - 0.75 * clampf(_press / 0.07, 0.0, 1.0)
	_look.scale = Vector3((1.15 - 0.08 * (puff - 1.0)) * grow / sqrt(flat), 1.2 * puff * grow * flat, 1.15 * grow / sqrt(flat))
	if _normal.y < 0.999:
		_look.basis = Basis(Quaternion(Vector3.UP, global_basis.inverse() * _normal)) * Basis.from_scale(_look.scale)
