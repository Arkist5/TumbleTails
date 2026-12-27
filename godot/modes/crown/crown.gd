class_name Crown
extends RigidBody3D
## The crown itself: it drops in on a beam of light, sits on whoever picks it up, and tumbles off
## when they are knocked out.

enum Where { AWAY, COMING, LOOSE, WORN }

const FALL := 11.0
const FALL_TIME := 1.15
const HOP := 0.24
const LOOSE_SIZE := 1.7

var where := Where.AWAY
var wearer: Fighter
## Seconds in the present state.
var age := 0.0
var home := Vector3.ZERO

var _look: Node3D
var _beam: MeshInstance3D
var _light: ShaderMaterial
var _from := Transform3D()
var _spin := 0.0


func _init() -> void:
	mass = 1.2
	collision_layer = 0
	collision_mask = 1
	angular_damp = 1.2
	linear_damp = 0.15
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	var bounce := PhysicsMaterial.new()
	bounce.bounce = 0.45
	bounce.friction = 0.7
	physics_material_override = bounce
	var shape := CylinderShape3D.new()
	shape.radius = 0.42
	shape.height = 0.5
	var round_it := CollisionShape3D.new()
	round_it.shape = shape
	add_child(round_it)
	_look = (load("res://modes/crown/crown.glb") as PackedScene).instantiate()
	_look.top_level = true
	_look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_look)
	_beam = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.75
	tube.bottom_radius = 0.75
	tube.height = 9.0
	tube.radial_segments = 32
	tube.cap_top = false
	tube.cap_bottom = false
	_beam.mesh = tube
	_beam.top_level = true
	_beam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = ShaderMaterial.new()
	_light.shader = load("res://modes/crown/beam.gdshader")
	_beam.material_override = _light
	add_child(_beam)
	hide_away()


func hide_away() -> void:
	_leave_head()
	_enter(Where.AWAY)
	freeze = true
	_look.visible = false
	_beam.visible = false


## Down out of the sky onto this spot.
func drop_in(at: Vector3) -> void:
	_leave_head()
	home = at + Vector3.UP * 0.55
	_enter(Where.COMING)
	freeze = true
	_look.visible = true


func put_on(fighter: Fighter) -> void:
	_from = _look.global_transform
	wearer = fighter
	fighter.skin.set_glow(Color("ffb400"), 0.16)
	fighter.skin.lift_hat(true)
	freeze = true
	_enter(Where.WORN)


## Off the head and into the air.
func pop_off(way: Vector3) -> void:
	var at := _seat_on(wearer).origin if wearer else _look.global_position
	_leave_head()
	_enter(Where.LOOSE)
	freeze = false
	global_transform = Transform3D(_look.global_basis.orthonormalized(), at)
	reset_physics_interpolation()
	linear_velocity = Vector3(way.x, 0, way.z).limit_length(4.5) + Vector3.UP * 6.0
	angular_velocity = Vector3(randf_range(-7, 7), randf_range(-4, 4), randf_range(-7, 7))


## Where it is for people looking at it.
func spot() -> Vector3:
	return _look.global_position


func _enter(next: Where) -> void:
	where = next
	age = 0.0


func _leave_head() -> void:
	if is_instance_valid(wearer):
		wearer.skin.set_glow(Color("ffb400"), 0.0)
		wearer.skin.lift_hat(false)
	wearer = null


func _physics_process(delta: float) -> void:
	age += delta
	if where == Where.COMING:
		var t := clampf(age / FALL_TIME, 0.0, 1.0)
		global_position = home + Vector3.UP * FALL * (1.0 - t * t)
		if t >= 1.0:
			global_basis = Basis()
			_enter(Where.LOOSE)
			freeze = false
			linear_velocity = Vector3.UP * 3.0
			angular_velocity = Vector3(0, 3, 0)
	elif where == Where.WORN and is_instance_valid(wearer):
		global_position = wearer.center()


func _process(delta: float) -> void:
	_spin += delta
	match where:
		Where.COMING:
			_look.global_transform = Transform3D(Basis(Vector3.UP, _spin * 5.0).scaled(Vector3.ONE * LOOSE_SIZE), get_global_transform_interpolated().origin + Vector3.DOWN * 0.25)
		Where.LOOSE:
			var body := get_global_transform_interpolated()
			_look.global_transform = Transform3D(body.basis.orthonormalized().scaled(Vector3.ONE * LOOSE_SIZE), body * Vector3(0, -0.25, 0))
		Where.WORN:
			if not is_instance_valid(wearer):
				return
			var seat := _seat_on(wearer)
			var t := clampf(age / HOP, 0.0, 1.0)
			if t < 1.0:
				var mixed := _from.interpolate_with(seat, smoothstep(0.0, 1.0, t))
				mixed.origin += Vector3.UP * sin(t * PI) * 0.7
				seat = mixed
			_look.global_transform = seat
			_look.visible = wearer.skin.visible
	var show := where == Where.COMING or where == Where.LOOSE
	_beam.visible = show
	if show:
		var foot := home if where == Where.COMING else _look.global_position
		_beam.global_position = foot + Vector3.UP * 4.0
		_light.set_shader_parameter(&"strength", clampf(age * 3.0, 0.0, 1.0) if where == Where.COMING else clampf(1.2 - linear_velocity.length() * 0.12, 0.25, 1.0))


static func _seat_on(fighter: Fighter) -> Transform3D:
	var bones := Anatomy.skeleton(fighter)
	var index := bones.find_bone(&"head") if bones else -1
	if index < 0:
		return Transform3D(Basis(), fighter.center() + Vector3.UP * 0.9)
	var head := bones.global_transform * bones.get_bone_global_pose(index)
	var size := Looks.head(fighter.animal)
	return Transform3D(head.basis.orthonormalized().scaled(Vector3.ONE * (0.86 + size.x * 0.68)), head * Vector3(0, 0.26 + size.y, 0.01))
