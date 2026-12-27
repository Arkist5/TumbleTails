class_name EmberHammer
extends Node3D
## The great steam hammer: hisses, drops on the anvil on a steady beat, bounces the whole middle
## floor and squashes anybody underneath flat for a moment.

const LIFT := 4.4
const TELL := 1.6
const DROP := 0.17
const STAY := 0.55
const RISE := 1.9
const BOUNCE := 6.4
const SQUASH := 13.0
const FLAT_FOR := 1.5
const HELD_FLAT := 0.6

var arena: Ember
var middle := Vector3.ZERO
var radius := 1.25
var top := 0.0
## Seconds to the next blow.
var due := 0.0
var since := 99.0
var body: AnimatableBody3D
var _shape: CollisionShape3D
var _hissed := false
var _flat := {}
## Who rang the anvil for the blow that is coming.
var caller: Fighter


func setup(in_arena: Ember, art: Node3D) -> void:
	# The fighters write their skins every frame; the pancake is pressed after that.
	process_priority = 100
	arena = in_arena
	var data: Dictionary = arena.map.data.hammer
	var anvil: Dictionary = arena.map.data.blocks[0]
	middle = Vector3(data.x, arena.map.data.chunks[0].y, data.z)
	radius = data.radius
	top = anvil.y + anvil.size[1]
	body = AnimatableBody3D.new()
	body.name = "Head"
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.05, 1.3, 1.5)
	_shape.shape = box
	_shape.position.y = 0.65
	body.add_child(_shape)
	body.add_child(art)
	add_child(body)
	_add_bell_push(anvil)
	reset()


## The anvil itself is part of the floor; this thin skin round it feels a blow.
func _add_bell_push(anvil: Dictionary) -> void:
	var skin := EmberAnvil.new()
	skin.name = "Anvil"
	skin.hammer = self
	skin.collision_layer = 1
	skin.collision_mask = 0
	skin.position = Vector3(anvil.x, anvil.y + anvil.size[1] / 2.0, anvil.z)
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(anvil.size[0] + 0.06, anvil.size[1] - 0.04, anvil.size[2] + 0.06)
	holder.shape = box
	skin.add_child(holder)
	add_child(skin)


func reset() -> void:
	due = arena.map.data.hammer.first
	since = 99.0
	caller = null
	_hissed = false
	for fighter: Variant in _flat:
		if is_instance_valid(fighter):
			fighter.skin.scale = Vector3.ONE
	_flat.clear()
	_place(LIFT)
	body.reset_physics_interpolation()


## 0 no sign of it .. 1 it is falling.
func warmth() -> float:
	return clampf(1.0 - due / TELL, 0.0, 1.0)


func advance(delta: float) -> void:
	due -= delta
	since += delta
	if due < TELL and not _hissed:
		_hissed = true
		Bus.arena_moment.emit(&"ember_steam", middle + Vector3.UP * 3.0, 0.3)
	if due <= 0.0:
		_strike()
	_place(_height())


func _height() -> float:
	if since < STAY:
		return 0.0
	if since < STAY + RISE:
		return LIFT * smoothstep(0.0, 1.0, (since - STAY) / RISE)
	if due < DROP:
		var fall := due / DROP
		return (LIFT + 0.35) * (1.0 - (1.0 - fall) * (1.0 - fall))
	if due < TELL:
		# A wind-up: it draws back and trembles before it drops.
		var pull := 1.0 - (due - DROP) / (TELL - DROP)
		return LIFT + 0.35 * smoothstep(0.0, 0.7, pull) + sin(due * 70.0) * 0.025 * pull
	return LIFT


func _place(height: float) -> void:
	body.position = Vector3(middle.x, top + height, middle.z)
	# Solid only when at rest above or well settled below, so nobody is wedged under it.
	var solid := height > 2.6 or since > 0.3 and since < STAY and not _somebody_under()
	if _shape.disabled == solid:
		_shape.set_deferred(&"disabled", not solid)


func _somebody_under() -> bool:
	for fighter in Fighter.all:
		if fighter.state != Fighter.State.OUT and _is_under(fighter, 0.4):
			return true
	return false


func _is_under(fighter: Fighter, more := 0.0) -> bool:
	var gap := fighter.center() - middle
	return absf(gap.x) < radius + more and absf(gap.z) < radius * 0.75 + more and gap.y > 0.0 and gap.y < 3.0


func _strike() -> void:
	var data: Dictionary = arena.map.data.hammer
	due = lerpf(data.beat, data.last_beat, clampf(arena.map.clock / 70.0, 0.0, 1.0))
	since = 0.0
	_hissed = false
	var point := Vector3(middle.x, top, middle.z)
	Bus.arena_moment.emit(&"ember_hammer", point, 1.0)
	arena.look.clang(point)
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT:
			continue
		if _is_under(fighter):
			_squash(fighter)
		elif _on_the_middle_floor(fighter):
			EmberHeat.hop(fighter, BOUNCE)
	for prop in arena.props:
		if not prop.is_gone() and _over_middle(prop.global_position) and prop.global_position.y < middle.y + 1.2:
			prop.apply_central_impulse(Vector3.UP * prop.mass * 4.6)
			prop.apply_torque_impulse(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * prop.mass * 0.25)
	caller = null


func _over_middle(at: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), arena.map.surfaces[0].poly)


## A well timed jump is how you beat it.
func _on_the_middle_floor(fighter: Fighter) -> bool:
	var feet := fighter.driver.global_position
	if not _over_middle(feet) or feet.y < middle.y - 0.3 or feet.y > top + 0.4:
		return false
	return fighter.is_grounded() or fighter.is_limp()


func _squash(fighter: Fighter) -> void:
	var out := fighter.center() - middle
	out.y = 0.0
	if out.length() < 0.15:
		out = Vector3(0, 0, 1)
	# Out toward the camera side, where everybody can see the pancake.
	out = (out.normalized() + Vector3(0, 0, 0.6)).normalized()
	var by := caller if is_instance_valid(caller) and caller != fighter else null
	if fighter.take_hit(by, &"prop", SQUASH, fighter.center() + Vector3.UP * 0.5, out):
		# Held where it was hit, not flung: the joke is that it is stuck there, flat.
		fighter.body.fling(Vector3.ZERO, Vector3.ZERO)
		_flat[fighter] = 0.0
		arena.look.puff(fighter.center(), 1.3)
		Bus.arena_moment.emit(&"ember_squash", fighter.center(), 0.5)


func threatens(at: Vector3, ahead: float) -> bool:
	if due > ahead + 0.7 and since > 0.4:
		return false
	return absf(at.x - middle.x) < radius + 0.55 and absf(at.z - middle.z) < radius + 0.35 and at.y > middle.y - 0.5 and at.y < middle.y + 2.5


## The pancake: flat at once, held a moment, then springs back with a wobble.
func _process(delta: float) -> void:
	for who: Variant in _flat.keys():
		if not is_instance_valid(who):
			_flat.erase(who)
			continue
		var fighter: Fighter = who
		_flat[fighter] += delta
		var t: float = _flat[fighter]
		if t >= HELD_FLAT and t - delta < HELD_FLAT:
			# Boing: it peels off the anvil and flops out to the front.
			var side := (fighter.center() - middle) * Vector3(1, 0, 0.4) + Vector3(0, 0, 1.4)
			EmberHeat.hop(fighter, 5.4, side.limit_length(2.4))
			Bus.arena_moment.emit(&"ember_boing", fighter.center(), 0.3)
		if t > FLAT_FOR or fighter.state == Fighter.State.OUT:
			fighter.skin.scale = Vector3.ONE
			_flat.erase(fighter)
			continue
		var tall := 0.2
		if t > HELD_FLAT:
			var back := (t - HELD_FLAT) / (FLAT_FOR - HELD_FLAT)
			tall = 1.0 - 0.8 * exp(-5.0 * back) * cos(back * 16.0)
		# A skin hangs half a metre under the hips; flattened, it has to come up by as much.
		fighter.skin.global_position.y += 0.5 * (1.0 - tall)
		fighter.skin.scale = Vector3(1.0 + (1.0 - tall) * 0.6, tall, 1.0 + (1.0 - tall) * 0.6)


## The anvil rings: the hammer comes early, on the account of whoever rang it.
func ring(by: Fighter) -> void:
	if not arena.running or due < TELL + 0.4 or since < STAY + RISE:
		return
	caller = by
	due = TELL
	Bus.arena_moment.emit(&"ember_hammer_ring", Vector3(middle.x, top, middle.z), 0.6)


func chances() -> Array[Chance]:
	var out: Array[Chance] = []
	if due < 1.0 and due > 0.0:
		out.append(Chance.trap(&"hammer", Vector3(middle.x, top, middle.z), 0.9))
	if not arena.running or due < TELL + 1.0 or since < STAY + RISE:
		return out
	for side: float in [-1.0, 1.0]:
		var stand := Vector3(middle.x + side * 1.95, middle.y, middle.z)
		var chance := Chance.make(StringName("anvil%d" % int(side)), &"kick", stand, stand - Vector3(side, 0, 0))
		chance.delay = TELL
		chance.worth = 0.05
		chance.catches = func(at: Vector3, _after: float) -> float:
			var gap := at - middle
			if absf(gap.x) < radius and absf(gap.z) < radius and gap.y > 0.4:
				return 1.0
			return 0.15 if _over_middle(at) and absf(gap.y) < 0.5 else 0.0
		out.append(chance)
	return out
