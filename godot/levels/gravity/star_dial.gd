class_name StarDial
extends StaticBody3D
## The brass dial in the middle. Its face turns to the state that rules now; the lamps round the
## rim count down to the next. Hit it, or throw something at it, and it comes round early.

var gravity: StarGravity
var face: Node3D
var _wobble := 0.0
var _angle := 0.0
var _from := 0.0
var _to := 0.0
var _turn := 1.0
var _turn_time := 1.0


func setup(rules: StarGravity) -> void:
	gravity = rules
	collision_layer = 1
	collision_mask = 0
	var holder := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.0
	shape.height = 0.8
	holder.shape = shape
	holder.position.y = 0.4
	add_child(holder)
	var ear := Area3D.new()
	ear.collision_layer = 0
	ear.collision_mask = 4 | 8
	var near := CollisionShape3D.new()
	var wide := CylinderShape3D.new()
	wide.radius = 1.12
	wide.height = 0.75
	near.shape = wide
	near.position.y = 0.55
	ear.add_child(near)
	ear.body_entered.connect(_bumped)
	add_child(ear)
	gravity.turning.connect(func(to: int, seconds: float) -> void:
		_from = _angle
		_to = _from + wrapf(-to * TAU / 3.0 - _from, 0.0, TAU) - TAU * (2.0 if seconds < StarGravity.TELL - 0.1 else 1.0)
		_turn = 0.0
		_turn_time = seconds)


func reset() -> void:
	_angle = 0.0
	_from = 0.0
	_to = 0.0
	_turn = 1.0
	_wobble = 0.0


func struck(by: Fighter, _move: StringName, power: float, point: Vector3, _direction: Vector3) -> void:
	_ring(by, point, power)


func _ring(by: Fighter, point: Vector3, power: float) -> void:
	_wobble = clampf(power / 8.0, 0.4, 1.2)
	Bus.arena_moment.emit(&"dial_chime", point, clampf(power / 10.0, 0.2, 0.9))
	gravity.strike(by)


## Anything thrown hard enough counts, animals too.
func _bumped(other: Node3D) -> void:
	var fighter := RuinsBell.fighter_of(other)
	if fighter:
		if fighter.is_limp() and fighter.body.mean_velocity().length() > 5.0:
			_ring(fighter.last_hit_by if is_instance_valid(fighter.last_hit_by) else null, fighter.center(), 8.0)
	elif other is RuinsProp and (other as RuinsProp).linear_velocity.length() > 4.0:
		_ring((other as RuinsProp).thrower, other.global_position, 8.0)


func _process(delta: float) -> void:
	if face == null:
		return
	_wobble = maxf(0.0, _wobble - delta * 1.4)
	if _turn < 1.0:
		_turn = minf(1.0, _turn + delta / _turn_time)
		var share := 1.0 - (1.0 - _turn) ** 3.0
		_angle = lerpf(_from, _to, share + sin(share * PI * 3.0) * 0.03 * (1.0 - share))
	var t := Time.get_ticks_msec() * 0.001
	face.rotation = Vector3(sin(t * 31.0) * 0.05 * _wobble, _angle, cos(t * 27.0) * 0.05 * _wobble)


## Heavy brings down whoever is in the air, and the moon carries off whoever stands near the rim.
func chances(map: StarMap) -> Array[Chance]:
	var out: Array[Chance] = []
	if not gravity.can_strike() or gravity.left < 2.5:
		return out
	var next := gravity.next()
	for side in 4:
		var way := Vector3(sin(side * TAU / 4.0 + 0.7), 0, cos(side * TAU / 4.0 + 0.7))
		var chance := Chance.make(StringName("dial%d" % side), &"kick", global_position + way * 1.5, global_position)
		chance.delay = StarGravity.SPIN
		chance.worth = [0.1, 0.2, 0.3][next]
		chance.catches = func(at: Vector3, _after: float) -> float:
			var flat := Vector2(at.x, at.z)
			var past := flat.length() - map.rim(flat.angle())
			return 0.5 if next == StarGravity.Pull.HEAVY and past > 0.0 else 0.25 if next == StarGravity.Pull.MOON and past > -2.0 else 0.0
		out.append(chance)
	return out
