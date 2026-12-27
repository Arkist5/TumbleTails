class_name CastlePumpkin
extends RigidBody3D
## Goes off when it lands, once somebody has thrown it or a catapult has. Lying about it is only a pumpkin.

const WIDE := 3.1
const HARD := 11.2
const SOFT := 6.0

var by: Fighter
var spot := 0
var live := false
var gone := false
var _age := 0.0
var _lit := 0.0
var _art := Node3D.new()
var _skin: MeshInstance3D
var _spark: MeshInstance3D
var _beat := 0.0


func setup(at: Vector3, from_spot: int) -> void:
	spot = from_spot
	mass = 6.0
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP | Layers.BODY
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	angular_damp = 1.0
	position = at + Vector3.UP * 0.5
	var holder := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.38
	holder.shape = shape
	add_child(holder)
	add_child(_art)
	_art.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_skin = CastleKingArt.part("Pumpkin", _art, "glow")
	CastleKingArt.part("Stem", _art)
	_spark = CastleKingArt.part("Spark", _art)
	_spark.visible = false
	_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group(&"castle_pumpkins")
	Bus.thrown.connect(_on_thrown)
	body_entered.connect(_on_touch)


func carrier() -> Fighter:
	return Grip._who_holds(self)


func _on_thrown(who: Fighter, what: Node3D, _power: float) -> void:
	if what == self:
		light(who)


func light(who: Fighter) -> void:
	by = who
	live = true
	_lit = 0.0
	Bus.mode_moment.emit(&"pumpkin_lit", global_position, 0.7)


func _physics_process(delta: float) -> void:
	_age += delta
	if live:
		_lit += delta
		if _lit > 5.0:
			_go_off()
	if global_position.y < -6.0:
		vanish()


## Lit, it fizzes at the stalk, swells and glows, faster and faster.
func _process(delta: float) -> void:
	var hot := clampf(_lit / 2.0, 0.0, 1.0) if live else 0.0
	_beat += delta * lerpf(16.0, 44.0, hot)
	var beat := 0.5 + 0.5 * sin(_beat)
	var swell := 1.0 + (0.05 + 0.20 * hot + 0.09 * beat if live else 0.0)
	_art.scale = Vector3(swell, lerpf(swell, 1.0, 0.35), swell) * Look.ease_back(clampf(_age / 0.35, 0.05, 1.0))
	_skin.set_instance_shader_parameter(&"glow", (0.25 + 0.9 * hot) * (0.35 + 0.65 * beat) if live else 0.0)
	_spark.visible = live
	if live:
		_spark.basis = Basis.from_euler(Vector3(_beat * 0.7, _beat, 0)) * Basis.from_scale(Vector3.ONE * randf_range(0.9, 1.9))
		ToyFx.sparks(_spark.global_position, Vector3.UP)


func _on_touch(body: Node) -> void:
	if not live or _lit < 0.07:
		return
	# Not on the one who has just let go of it.
	if is_instance_valid(by) and body is RigidBody3D and by.body.bodies.has(body) and _lit < 0.5:
		return
	_go_off.call_deferred()


func _go_off() -> void:
	if gone:
		return
	var at := global_position
	vanish()
	ToyFx.bang(at)
	Bus.arena_moment.emit(&"castle_bang", at, 1.0)
	Bus.mode_moment.emit(&"bomb_bang", at, 0.9)
	var who := by if is_instance_valid(by) else null
	for fighter: Fighter in Fighter.all.duplicate():
		if fighter.state == Fighter.State.OUT:
			continue
		var gap := fighter.center() - at
		var far := gap.length()
		if far < WIDE:
			var way := Vector3(gap.x, 0, gap.z).normalized() + Vector3.UP * 0.55
			fighter.take_hit(who if who != fighter else null, &"prop", lerpf(HARD, SOFT, far / WIDE), at + gap * 0.8, way.normalized())
			if who and who.team != fighter.team:
				Bus.dared.emit(who, &"castle_bomb")
	for group: StringName in [&"castle_cakes", &"castle_pumpkins", &"shared"]:
		for thing: RigidBody3D in get_tree().get_nodes_in_group(group):
			var gap := thing.global_position - at
			if thing != self and gap.length() < WIDE and Grip._who_holds(thing) == null:
				thing.apply_central_impulse((gap.normalized() + Vector3.UP) * thing.mass * 3.2)


func vanish() -> void:
	if gone:
		return
	gone = true
	for fighter in Fighter.all:
		if fighter.grip.prop == self:
			fighter.grip.let_go()
	queue_free()
