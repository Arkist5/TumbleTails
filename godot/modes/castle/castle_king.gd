class_name CastleKing
extends RigidBody3D
## The royal hamster: round, spoiled and worth stealing. Every cake makes him heavier. He cannot walk,
## or says he cannot. Anybody may carry him off, two together go faster, and his own side carries him home.

signal ate(king: CastleKing)
signal went_home(king: CastleKing, why: StringName)

const RADIUS := 0.52
const FATTER := 0.075
const MOST := 4
## Share of the ordinary carrying pace, by cakes eaten, for one alone.
const PACE: Array[float] = [1.0, 0.86, 0.7, 0.54, 0.4]
## What every helping paw adds, up to the pace of an empty king and a bit.
const HELP := 0.36
const PACE_MOST := 1.12
const SLIMS_AFTER := 32.0
## Left lying about for this long he has had enough and goes home by himself.
const SULKS_AFTER := 13.0
## Full reach to the high deck peaks below 13 m. Leave room for a
## bounce, but don't add an entire pumpkin blast on top of that shot.
const HIGH_ARC := 14.0

var side := 0
var bites := 0
var by: Fighter
var home := Vector3.ZERO
## Seconds nobody has held him while away.
var alone := 0.0
var look: CastleKingLook
var relay := CastleRelay.new(self)
var temper: CastleTemper

var _slim := 0.0
var _shape := SphereShape3D.new()
var _flying := 0.0


func setup(for_side: int) -> void:
	side = for_side
	name = "King%d" % side
	home = CastleMap.at(side, CastleMap.THRONE)
	collision_layer = Layers.PROP
	collision_mask = Layers.WORLD | Layers.PROP
	continuous_cd = true
	max_contacts_reported = 3
	contact_monitor = true
	can_sleep = false
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	angular_damp = 3.0
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	var soft := PhysicsMaterial.new()
	soft.friction = 0.95
	soft.bounce = 0.32
	physics_material_override = soft
	var holder := CollisionShape3D.new()
	holder.shape = _shape
	add_child(holder)
	add_to_group(&"shared")
	look = CastleKingLook.new()
	add_child(look)
	look.setup(self)
	temper = CastleTemper.new(self)
	Bus.thrown.connect(_on_thrown)
	_weigh()
	go_home(&"start")


func radius() -> float:
	return RADIUS + FATTER * bites


func _weigh() -> void:
	mass = 10.0 + 4.6 * bites
	_shape.radius = radius()


func is_home() -> bool:
	return carrier() == null and Vector2(global_position.x - home.x, global_position.z - home.z).length() < 1.15 and global_position.y > CastleMap.HIGH - 0.2


## Whoever has him in both paws, helpers not counted.
func carrier() -> Fighter:
	return Grip._who_holds(self)


func helpers() -> int:
	return Fighter.all.reduce(func(sum: int, fighter: Fighter) -> int: return sum + int(fighter.grip.prop == self and fighter.grip.helping), 0)


func is_stolen() -> bool:
	return not is_home() and carrier() != null and carrier().team != side


# ---- Asked by Grip ----------------------------------------------------------------------

## His own side leaves him on his throne. Nobody plucks him out of a rival's arms: see to the rival first.
func may_grab(who: Fighter) -> bool:
	if is_flying():
		return false
	var lead := carrier()
	return lead.team == who.team if lead else who.team != side or not is_home()


func pace() -> float:
	return minf(PACE_MOST, PACE[bites] + HELP * helpers())


## Held against the belly, paws just off the ground.
func carried_at(who: Fighter) -> Vector3:
	return who.driver.global_position + who.forward() * (0.34 + radius()) + Vector3.UP * (radius() + 0.2)


## Stamina a second. Stopping for breath is part of it, but only with a really full king.
func toil() -> float:
	return (2.0 + 1.5 * bites) / (1.0 + helpers())


# ---- Life -------------------------------------------------------------------------------

func eat() -> void:
	bites = mini(MOST, bites + 1)
	_slim = 0.0
	_weigh()
	look.gulp()
	ate.emit(self)
	Bus.mode_moment.emit(&"king_eat", global_position, 0.8)


func go_home(why: StringName) -> void:
	for fighter in Fighter.all:
		if fighter.grip.prop == self:
			fighter.grip.let_go()
	alone = 0.0
	by = null
	_flying = 0.0
	relay.reset()
	look.reset_gags()
	temper.reset()
	Crowd.land(self)
	var high := 0.0 if why in [&"start", &"rescued"] else 4.5
	var at := Transform3D(Basis(Vector3.UP, -CastleMap.way(side) * PI * 0.5), home + Vector3.UP * (radius() + 0.05 + high))
	transform = at
	if is_inside_tree():
		PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
		reset_physics_interpolation()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	if high > 0.0:
		look.appear()
	if why in [&"sulk", &"fell"]:
		Bus.mode_moment.emit(&"king_pout", home, 0.8)
	went_home.emit(self, why)


func reset() -> void:
	bites = 0
	_slim = 0.0
	_weigh()
	go_home(&"start")


## Flung by a catapult or by somebody: nothing slows him down until he lands.
func fly(seconds: float) -> void:
	relay.reset()
	_flying = seconds
	Bus.mode_moment.emit(&"king_fly", global_position, 0.9)


func is_flying() -> bool:
	return _flying > 0.0


func _on_thrown(who: Fighter, what: Node3D, _power: float) -> void:
	if what == self:
		by = who
		var duration := relay.throw_to(who)
		_flying = duration if duration > 0.0 else 0.5


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var speed := state.linear_velocity
	if speed.y <= 0.0:
		return
	# Only take off the excess upward speed. Falling, travel along the
	# ground and every ordinary catapult arc keep their full momentum.
	var rise := maxf(0.0, HIGH_ARC - state.transform.origin.y)
	var limit := 2.0 * Tuning.GRAVITY * rise
	if speed.y * speed.y > limit:
		speed.y = sqrt(limit)
		state.linear_velocity = speed


func _physics_process(delta: float) -> void:
	_flying = maxf(0.0, _flying - delta)
	if relay.target:
		relay.advance(delta)
		_flying = relay.left
	var carrying := carrier()
	var held := carrying != null
	if held:
		by = carrying
	linear_damp = 0.0 if held or _flying > 0.0 else 1.6
	if bites > 0:
		_slim += delta
		if _slim > SLIMS_AFTER:
			_slim = 0.0
			bites -= 1
			_weigh()
	if global_position.y < CastleMap.FORD - 1.4 or absf(global_position.x) > CastleMap.LONG + 6.0 or absf(global_position.z) > CastleMap.DEEP + 6.0:
		go_home(&"fell")
		return
	if held or is_home():
		alone = 0.0
		if not held and _flying <= 0.0:
			# Shuffles back into the middle of his cushion.
			var gap := home - global_position
			linear_velocity.x = gap.x * 5.0
			linear_velocity.z = gap.z * 5.0
		return
	alone += delta
	if alone > SULKS_AFTER:
		go_home(&"sulk")
