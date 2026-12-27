class_name CastleLauncher
extends StaticBody3D
## Hit the lit, team-coloured machine to start it. The windup is a promise:
## neither the rolling pin nor the cannon can change targets after that.

signal used(kind: StringName, by: Fighter)
signal landed(kind: StringName, by: Fighter, on: Fighter)

var team := 0
var kind: StringName
var by: Fighter
var look := SiegeLook.new()
var full := 1.0
var charge := 0.0
var kick := 0.0
var running := false
var windup: float
var refill: float
var _plate := MeshInstance3D.new()
var _glaze := StandardMaterial3D.new()
var _lit := Color.WHITE


func mount(type: StringName, side: int, body: Shape3D, height: float) -> void:
	name = ("Pin" if type == &"pin" else "Piper") + str(side)
	team = side
	kind = type
	collision_mask = 0
	collision_layer = Layers.WORLD
	var holder := CollisionShape3D.new()
	holder.shape = body
	holder.position.y = height
	add_child(holder)
	add_child(look)
	look.setup(type, team)
	# A coaster stays behind when the pin leaves its berth. It fills in
	# with colour while the machine is getting ready again.
	var rim := TorusMesh.new()
	rim.inner_radius = 0.92
	rim.outer_radius = 1.06
	rim.rings = 32
	rim.ring_segments = 8
	_plate.mesh = rim
	_plate.position.y = 0.022
	_plate.scale.y = 0.38
	_plate.material_override = _glaze
	_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lit = CastleArena.TEAMS[team].lerp(Color.WHITE, 0.18)
	_glaze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glaze.albedo_color = _lit
	add_child(_plate)


func reset() -> void:
	full = 1.0
	kick = 0.0
	running = false
	charge = 0.0
	by = null
	_glaze.albedo_color = _lit
	look.show()
	look.pose(1.0, 0.0, 0.0, 0.0)


func ready_for(who: Fighter) -> bool:
	return full >= 1.0 and who.team == team and not who.grip.is_busy()


func next_to(who: Fighter) -> bool:
	var gap := global_position + Vector3.UP * 0.72 - who.center()
	return ready_for(who) and gap.length_squared() < 4.62 and gap.dot(who.forward()) > -0.05


func struck(who: Fighter, _move: StringName, _power: float, _point: Vector3, _direction: Vector3) -> void:
	if not who or not ready_for(who):
		return
	by = who
	running = true
	charge = 0.0
	full = 0.0
	_lock_on()
	Bus.mode_moment.emit(&"pin_wind" if kind == &"pin" else &"cream_wind", global_position, 0.86)


func advance(delta: float) -> void:
	kick = maxf(0.0, kick - 3.7 * delta)
	if running:
		charge = minf(1.0, charge + delta / windup)
		_glaze.albedo_color = _lit.lerp(Look.SUN, charge)
		if charge >= 1.0:
			running = false
			charge = 0.0
			kick = 1.0
			_fire()
			used.emit(kind, by)
			Bus.mode_moment.emit(&"pin_roll" if kind == &"pin" else &"cream_fire", global_position, 0.95)
	elif full < 1.0:
		full = minf(1.0, full + delta / refill)
		_glaze.albedo_color = Color("705467").lerp(_lit, full)
		if full >= 1.0:
			ToyFx.glint(global_position + Vector3.UP * 1.3, Look.SUN)
	_step(delta)


func _lock_on() -> void:
	pass


func _fire() -> void:
	pass


func _step(_delta: float) -> void:
	pass
