class_name Goody
extends RigidBody3D
## Something thrown from a cloud. It sails to its mark, where everybody can see it coming, and then a fish
## slaps, a peel lies in wait and a bomb fizzes. Whoever hits it out of the air sends it back where it came from.

enum Way { COMING, DOWN, BACK, GONE }

static var all: Array[Goody] = []
## Tests that throw things at bots turn this off.
static var bots_bat := true

var kind: StringName
## Who gets the credit: the rider's fighter, or whoever last kicked or threw a bomb.
var by: Fighter
var rider: CloudRider
var club: CloudClub
var way := Way.COMING
var to := Vector3.ZERO
var art := Node3D.new()

## Part of a big throw, so it does not count toward the next.
var free_of_charge := false
## How often it has been hit back down from a cloud, and who sent it up last.
var rally := 0
var sent_by: Fighter
var _tried := false

var _from := Vector3.ZERO
var _t := 0.0
var _long := 1.0
var _size := 0.5
var _age := 0.0
var _spin := Vector3.ZERO
var _mark: MeshInstance3D
var _normal := Vector3.UP
var _on: Node3D
var _on_at := Vector3.ZERO
var _fall := 0.0
var _tick := 0.0
var _met := {}
var _fuse: Node3D
## Which bots have seen it, decided once each.
var _seen := {}


func _init(which: StringName, from_rider: CloudRider, target: Vector3) -> void:
	kind = which
	rider = from_rider
	club = rider.club
	by = rider.me
	to = target
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	mass = CloudTuning.BOMB.mass
	can_sleep = false
	continuous_cd = true
	angular_damp = 1.2
	linear_damp = 0.4
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.35
	physics_material_override.friction = 0.7
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	# The replay remembers whatever is in here, and the toys sweep it up after a round.
	add_to_group(&"toy_bits")
	add_to_group(&"no_grab")


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)
	for fighter in Fighter.all:
		fighter.driver.ignore(self, false)


func _ready() -> void:
	_from = rider.paw()
	_size = rider.size()
	_long = CloudTuning.FLIGHT[kind]
	global_position = _from
	reset_physics_interpolation()
	var node := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = {fish = 0.26, peel = 0.24, bomb = 0.3}[kind]
	node.shape = ball
	node.position.y = 0.0 if kind != &"peel" else 0.12
	add_child(node)
	add_child(art)
	art.add_child(ToyArt.part(kind))
	if kind == &"bomb":
		_fuse = ToyArt.part(&"bomb_fuse")
		art.add_child(_fuse)
	for part: Node3D in art.get_children():
		part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	art.scale = Vector3.ONE * _size
	_spin = Vector3(randf_range(-6, 6), randf_range(-4, 4), randf_range(-6, 6))
	for fighter in Fighter.all:
		# Nobody trips over it, and nobody lying about pushes it.
		fighter.driver.ignore(self, true)
		for part in fighter.body.bodies:
			add_collision_exception_with(part)
	_mark = ToyChute.make_mark()
	_mark.top_level = true
	_mark.scale = Vector3.ONE
	add_child(_mark)
	_mark.set_instance_shader_parameter(&"tint", Look.of(rider.me))
	_mark.set_instance_shader_parameter(&"close", 0.0)
	# People watch for people and for bombs.
	_mark.set_instance_shader_parameter(&"show", 0.6 if rider.me.is_bot and kind != &"bomb" else 1.0)
	_place_mark()


func _place_mark() -> void:
	var side := _normal.cross(Vector3.BACK).normalized()
	var wide := 0.74 if kind != &"bomb" else 1.25
	_mark.global_transform = Transform3D(Basis(side, _normal, side.cross(_normal)).scaled_local(Vector3.ONE * wide), to + _normal * 0.05)


## Clever bots see most of these coming, the gentle ones walk right into them.
func is_noticed(who: Fighter, nous: float) -> bool:
	if not _seen.has(who):
		_seen[who] = randf() < 0.25 + 0.6 * nous
	return _seen[who]


func is_near(at: Vector3, reach: float) -> bool:
	return global_position.distance_squared_to(at) < reach * reach


# ---- On the way -------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	_age += dt
	match way:
		Way.COMING:
			_come(dt)
		Way.BACK:
			_go_back(dt)
		Way.DOWN:
			match kind:
				&"fish":
					_flop(dt)
				&"peel":
					_lurk(dt)
				&"bomb":
					_fizz(dt)
	if global_position.y < club.depth():
		queue_free()


func _path(t: float) -> Vector3:
	return _from.lerp(to, t) + Vector3.UP * CloudTuning.ARC[kind] * 4.0 * t * (1.0 - t)


func _come(dt: float) -> void:
	var before := global_position
	_t = minf(1.0, _t + dt / _long)
	# Floors rise and fall under it.
	_find_floor()
	global_position = _path(_t)
	art.scale = Vector3.ONE * lerpf(_size, 1.0, smoothstep(0.0, 0.7, _t))
	var ahead := (global_position - before).normalized()
	if kind == &"fish":
		# Nose first and wriggling.
		if ahead != Vector3.ZERO and absf(ahead.y) < 0.99:
			global_basis = Basis.looking_at(-ahead, Vector3.UP) * Basis(Vector3.UP, sin(_age * 38.0) * 0.35)
	else:
		rotate_object_local(_spin.normalized(), _spin.length() * dt * (1.0 - 0.6 * _t))
	_mark.set_instance_shader_parameter(&"close", _t)
	_place_mark()
	if _t > CloudTuning.LOW:
		collision_layer = Layers.PROP
		var batter := _batter()
		if batter:
			send_back(batter)
			return
		if kind != &"peel" and _meet(before, global_position, ahead):
			return
	if _t >= 1.0:
		_land(ahead)


func _find_floor() -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to + Vector3.UP * 1.2, to + Vector3.DOWN * 4.0, Layers.WORLD))
	_on = null
	if hit:
		to.y = hit.position.y
		_normal = hit.normal
		_on = hit.collider as Node3D
		_on_at = _on.global_transform.affine_inverse() * (hit.position as Vector3)


## Somebody swinging at it. The moment is what counts, not the exact height of a paw. Bots have to really hit it.
func _batter() -> Fighter:
	for other in Fighter.all:
		if other.is_bot and not rider.me.is_bot and _bot_bats(other):
			return other
		if other.is_bot or other.state != Fighter.State.ACTIVE or not other.is_node_ready() or not other.strikes.is_quick():
			continue
		var gap := global_position - other.center()
		if gap.length() < CloudTuning.BAT and (Vector2(gap.x, gap.z).length() < 0.35 or other.forward().dot(Vector3(gap.x, 0, gap.z).normalized()) > 0.1):
			return other
	return null


## Bots make up their minds once, when it is nearly there.
func _bot_bats(bot: Fighter) -> bool:
	if not bots_bat or _met.has(-bot.seat - 1) or bot.state != Fighter.State.ACTIVE or not bot.is_node_ready() or bot.is_ally(by):
		return false
	var gap := global_position - bot.center()
	if gap.length() > 1.5:
		return false
	_met[-bot.seat - 1] = true
	if bot.strikes.move != &"" or bot.holding() or bot.held_by() or not bot.is_grounded():
		return false
	var c: Dictionary = CloudTuning.BOT_BATS
	if randf() > float(c.plain) + float(c.nous) * float(Persona.LEVELS[club.game.setup.level].nous) + (float(c.rally) if rally else 0.0):
		return false
	bot.strikes.begin(&"punch", Vector3(gap.x, 0, gap.z).normalized())
	return true


## Somebody is in the way. True when that is the end of its flight.
func _meet(from: Vector3, now: Vector3, ahead: Vector3) -> bool:
	for other in Fighter.all:
		if other.state == Fighter.State.OUT or other.safe > 0.0 or other.is_ally(by) or _met.has(other) or not other.is_node_ready():
			continue
		if other.center().distance_squared_to(now) > 5.0:
			continue
		var close := INF
		for part in Ragdoll.COUNT:
			close = minf(close, other.body.sweep(part, from, now))
		if close > CloudTuning.FISH.reach:
			continue
		_met[other] = true
		var flat := Vector3(ahead.x, 0, ahead.z).normalized()
		if other.hand.shields(null, 2.0, now, flat):
			_bounce_off(-flat)
			return true
		if other.is_guarding() and other.forward().dot(flat) < -0.2:
			var perfect := other.strikes.perfect
			Bus.blocked.emit(other, by, 3.0, now, perfect)
			if perfect:
				other.strikes.perfect = false
				send_back(other)
			else:
				_bounce_off(-flat)
			return true
		if kind == &"bomb":
			# Bonk, and it drops at their feet.
			if other.take_hit(null, &"prop", 2.4, now, flat):
				other.note_hit(by)
			_land(-flat * 0.2)
			return true
		if other.take_hit(null, &"toy_fish", CloudTuning.FISH.power * (1.0 + CloudTuning.RALLY.harder * rally), now, (flat + Vector3.UP * 0.25).normalized()):
			other.note_hit(by)
			_slap(now, -flat)
			rider.scored(other)
			return true
	return false


func _slap(at: Vector3, back: Vector3) -> void:
	Bus.arena_moment.emit(&"cloud_slap", at, 0.8)
	ToyFx.shout(["Slap!", "Fishy!", "Splat!"].pick_random(), at + Vector3.UP * 0.5, Color("8fd3ff"))
	ToyFx.soap(at, 0.3)
	_leave_art(back * 2.4 + Vector3.UP * 5.0, 1.2)


func _bounce_off(back: Vector3) -> void:
	if kind == &"bomb":
		_land(back * 0.6)
	else:
		_leave_art(back * 3.0 + Vector3.UP * 4.0, 1.1)


## The last of it, tumbling away.
func _leave_art(speed: Vector3, life: float) -> void:
	way = Way.GONE
	collision_layer = 0
	for part in art.get_children():
		ToyFx.scrap(part as Node3D, speed, life)
	queue_free()


# ---- Back to sender ---------------------------------------------------------------------

## Strikes calls this for anything a paw or foot runs into.
func struck(who: Fighter, _move: StringName, _power: float, _point: Vector3, direction: Vector3) -> void:
	match way:
		Way.COMING:
			send_back(who)
		Way.DOWN:
			if kind == &"bomb":
				# Not mine any more.
				by = who
				club.batted(self, who)
			else:
				_leave_art(direction * 6.0 + Vector3.UP * 4.0, 1.0)


func send_back(who: Fighter) -> void:
	way = Way.BACK
	sent_by = who
	_tried = false
	collision_layer = 0
	_from = global_position
	_t = 0.0
	_mark.hide()
	Bus.arena_moment.emit(&"cloud_return", global_position, 1.0)
	ToyFx.shout("Return to sender!" if rally == 0 else "Rally x%d!" % (rally * 2 + 1), global_position + Vector3.UP * 0.7, Color("ffd21f"))
	ToyFx.gust(global_position, Vector3.UP)
	club.returned.emit(who, rider.me)


## Can whoever sits up there hit it now?
func is_in_reach() -> bool:
	return way == Way.BACK and _t > CloudTuning.RALLY.from and is_instance_valid(sent_by)


## And down it goes again, at whoever sent it.
func hit_again() -> void:
	rally += 1
	way = Way.COMING
	_from = global_position
	_size = art.scale.x
	_t = 0.0
	_met.clear()
	_long = maxf(CloudTuning.RALLY.shortest, float(CloudTuning.FLIGHT[kind]) * pow(CloudTuning.RALLY.faster, rally))
	var speed := sent_by.velocity()
	to = sent_by.global_position + Vector3(speed.x, 0, speed.z) * _long * 0.5
	_mark.show()
	Bus.arena_moment.emit(&"cloud_rally", global_position, 1.0 if rally > 1 else 0.5)
	ToyFx.shout("Rally x%d!" % (rally * 2), global_position + Vector3.UP * 0.3, Color("8fe8ff"))
	rider.swung()


func _go_back(dt: float) -> void:
	_t += dt / (CloudTuning.BACK * pow(CloudTuning.RALLY.faster, rally))
	if rider.me.is_bot and _t > 0.75 and not _tried and is_in_reach():
		_tried = true
		if rider.is_up() and randf() < CloudTuning.RALLY.bots + CloudTuning.RALLY.bots_nous * float(Persona.LEVELS[club.game.setup.level].nous) - rally * 0.08:
			hit_again()
			return
	if not rider.is_up():
		_leave_art(Vector3.UP * 5.0, 1.0)
		return
	var goal := rider.paw()
	global_position = _from.lerp(goal, minf(_t, 1.0)) + Vector3.UP * 1.2 * sin(minf(_t, 1.0) * PI)
	art.scale = Vector3.ONE * lerpf(1.0, rider.size(), smoothstep(0.2, 1.0, _t))
	rotate_object_local(Vector3.RIGHT, 16.0 * dt)
	if _t >= 1.0:
		way = Way.GONE
		rider.splat(kind, goal)
		if kind == &"bomb":
			club.bang_look(goal, rider.size())
		queue_free()


# ---- Down -------------------------------------------------------------------------------

func _land(ahead: Vector3) -> void:
	way = Way.DOWN
	_age = 0.0
	art.scale = Vector3.ONE
	_mark.hide()
	if _on == null or global_position.y < to.y - 0.5:
		# Nothing there. Down it goes.
		if kind != &"bomb":
			_leave_art(ahead * 4.0 + Vector3.DOWN * 3.0, 1.4)
			return
	match kind:
		&"bomb":
			remove_from_group(&"no_grab")
			collision_layer = Layers.PROP
			collision_mask = Layers.WORLD | Layers.PROP
			freeze = false
			global_position.y = maxf(global_position.y, to.y + 0.31) if _on else global_position.y
			linear_velocity = Vector3(ahead.x, 0, ahead.z).normalized() * 1.6 + Vector3.UP * 2.0
			angular_velocity = Vector3(ahead.z, 0, -ahead.x) * 5.0
			Bus.arena_moment.emit(&"cloud_bomb_down", global_position, 0.5)
		&"peel":
			collision_layer = Layers.PROP
			global_position = to
			global_basis = Basis(Quaternion(Vector3.UP, _normal)) * Basis(Vector3.UP, randf() * TAU)
			Bus.arena_moment.emit(&"cloud_peel_down", to, 0.4)
		&"fish":
			collision_layer = Layers.PROP
			global_position = to + _normal * 0.14
			Bus.arena_moment.emit(&"cloud_fish_down", to, 0.4)
	ToyFx.poof(to + Vector3.UP * 0.1)
	reset_physics_interpolation()


## On its side, slapping the floor with its tail, less and less.
func _flop(dt: float) -> void:
	_follow_floor(dt)
	var left := 1.0 - _age / CloudTuning.FISH.flops
	if left <= 0.0:
		_leave_art(Vector3.UP * 3.0, 0.7)
		return
	var beat := absf(sin(_age * 11.0))
	art.position.y = beat * 0.34 * left
	art.rotation = Vector3(0.0, _age * 3.0 * left, PI * 0.5 + sin(_age * 22.0) * 0.5 * left)


func _lurk(dt: float) -> void:
	_follow_floor(dt)
	var p: Dictionary = CloudTuning.PEEL
	if _age > p.lies:
		_leave_art(Vector3.UP * 2.5, 0.8)
		return
	# Settles with a wobble, and shivers before it goes.
	var wobble := exp(-_age * 5.0) * sin(_age * 24.0) * 0.3
	art.scale = Vector3(1.0 + wobble, 1.0 - wobble, 1.0 + wobble)
	art.visible = _age < p.lies - 2.0 or fmod(_age, 0.24) < 0.15
	if _age < 0.25:
		return
	for other in Fighter.all:
		if other.state != Fighter.State.ACTIVE or other.safe > 0.0 or other.roll > 0.12 or not other.is_grounded() or other.held_by() or other.hand.trap:
			continue
		var gap := other.global_position - global_position
		if absf(gap.y) > 0.4 or Vector2(gap.x, gap.z).length() > p.reach:
			continue
		var speed := other.velocity()
		if Vector2(speed.x, speed.z).length() < p.speed:
			continue
		_slip(other, Vector3(speed.x, 0, speed.z))
		return


func _slip(who: Fighter, speed: Vector3) -> void:
	var p: Dictionary = CloudTuning.PEEL
	var line := speed.normalized()
	var fast := maxf(speed.length() * 1.15, p.slide)
	Bus.arena_moment.emit(&"cloud_slip", global_position, 0.7)
	ToyFx.shout(["Whoops!", "Slip!", "Wheee!"].pick_random(), who.center() + Vector3.UP * 0.8, Color("ffd21f"))
	if by != who and not who.is_ally(by):
		who.note_hit(by)
	who.spend(p.tired)
	who.grip.let_go()
	who.hurt.tumble(p.limp)
	# Feet first, head last.
	who.body.fling(line * fast + Vector3.UP * p.up * ToyDrops.lightness(), Vector3(-line.z, 0, line.x) * p.spin)
	who.skin.set_mood(&"scared", 1.2)
	club.game.final_blow.on_blow(who, 6.0)
	if is_instance_valid(rider):
		rider.scored(who)
	_leave_art(-line * 5.0 + Vector3.UP * 4.5, 1.2)


## Floors here rise, tilt, fall and flood.
func _follow_floor(dt: float) -> void:
	if is_instance_valid(_on) and _on.is_inside_tree() and not (_on is RigidBody3D and not (_on as RigidBody3D).freeze):
		global_position = _on.global_transform * _on_at + (_normal * 0.14 if kind == &"fish" else Vector3.ZERO)
		return
	_fall += 20.0 * dt
	global_position.y -= _fall * dt


func _fizz(dt: float) -> void:
	var left: float = CloudTuning.BOMB.fuse - _age
	_tick -= dt
	if _tick <= 0.0:
		_tick = clampf(left * 0.16, 0.08, 0.34)
		Bus.mode_moment.emit(&"bomb_tick", global_position, 0.5)
	var hot := clampf(1.0 - left / CloudTuning.BOMB.fuse, 0.0, 1.0)
	var beat := absf(sin(_age * _age * 5.0 + _age * 5.0))
	art.scale = Vector3.ONE * (1.0 + 0.1 * beat + 0.28 * hot * hot)
	for part in art.get_children():
		(part as MeshInstance3D).set_instance_shader_parameter(&"flash", beat * (0.25 + 0.75 * hot))
	if ToyFx.here and _fuse:
		var tip := _fuse.global_transform * Vector3(0.1, 0.54, 0.0)
		ToyFx.here.bursts.one(Bursts.Kind.STAR, ToyFx.GOLD[randi() % 3], tip, Vector3(randf_range(-1, 1), 1.8, randf_range(-1, 1)), 0.25, {size = 0.07, gravity = 5.0, spin = 8.0})
	for fighter in Fighter.all:
		if fighter.grip.prop == self:
			by = fighter
	if left <= 0.0:
		way = Way.GONE
		club.bang(self)


## Something went off beside it.
func hurry() -> void:
	if way == Way.DOWN and kind == &"bomb":
		_age = maxf(_age, CloudTuning.BOMB.fuse - 0.12)
	elif way == Way.DOWN:
		_leave_art(Vector3(randf_range(-4, 4), 7.0, randf_range(-4, 4)), 1.0)
