class_name CloudRider
extends Node3D
## Somebody who is out, on a cloud between the camera and the fight. It keeps its place on the screen, moves a
## ring over the floor and throws things into it. The fighter's own body stays where it is, out of the game:
## this is a puppet that knows how to wave its arms.

enum Seat { AWAY, UP, LEAVING }

## Metres in front of the camera, and how big things are there.
const DEPTH := 6.0
const SIZE := Vector2(0.33, 0.215)
const HEIGHT := DEPTH * tan(deg_to_rad(FightCamera.FOV * 0.5))
## Places on the screen, -1..1 both ways. People have theirs by seat, bots fill the rest of the edges.
const PEOPLE: Array[Vector2] = [Vector2(-0.83, 0.1), Vector2(0.83, 0.1)]
const BOTS: Array[Vector2] = [
	Vector2(0.89, -0.67), Vector2(-0.89, -0.67), Vector2(0.60, 0.68), Vector2(-0.60, 0.68),
	Vector2(0.69, -0.67), Vector2(-0.69, -0.67), Vector2(0.49, -0.67),
]
## In split-screen the controls take the outside edge. Tuck the bots against the divider,
## first near the bottom, then below the score, then in the gap between them.
const BY_DIVIDER := [-0.56, 0.46, -0.05]
## Where the puppet really lives.
const FAR := Vector3(0, -900, 0)
const ARRIVES := 0.75
const LEAVES := 0.7
const THROW := 0.16
## Hip deep.
const STANDS := -0.12

var club: CloudClub
var me: Fighter
var where := Seat.AWAY
## Where on the screen it sits, and which of the bots' places that is.
var place := Vector2.ZERO
var slot := -1
## The spot on the floor it is throwing at.
var aim := Vector3.ZERO
## Seconds until each kind is ready, and how long that takes in all.
var rest: Dictionary[StringName, float] = {}
var longest: Dictionary[StringName, float] = {}
var splatted := 0.0
## Seconds since it last threw, and how often it did and how often that worked, this round.
var since := 99.0
var thrown := 0
var hits := 0
var age := 0.0
## Hits toward a big throw, which one that will be, and seconds since it has been ready.
var charge := 0
var big: StringName
var ready_for := 0.0
var _bag: Array[StringName] = []
## This press was for something on its way back.
var _swats := false

var _puppet := MotionStandIn.new()
var _cloud: MeshInstance3D
var _ring: MeshInstance3D
var _intent := Intent.new()
var _was: Dictionary[StringName, bool] = {}
var _squash := 0.0
var _squash_speed := 0.0
var _turn := 0.0
var _turn_to := 0.0
var _throwing := 0.0
var _next := {}
var _on_face: MeshInstance3D
var _scale := 1.0
var _floor_there := false
var _warm := 0.6
## Its turn to steer the claw, and it said drop this very tick.
var claw := false
var pulled := false
var claw_for := 0.0
# For bots.
var _prey: Fighter
var _want: StringName
var _ready_in := 0.0


func _init(of_club: CloudClub, fighter: Fighter) -> void:
	club = of_club
	me = fighter
	process_priority = 57
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	top_level = true
	_cloud = ToyArt.part(&"cloud")
	_cloud.material_override = CloudClub.fluff()
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud.set_instance_shader_parameter(&"tint", Look.of(me))
	_cloud.set_instance_shader_parameter(&"seed", me.seat * 1.9)
	add_child(_cloud)
	_puppet.quiet = true
	_puppet.float_free = true
	_puppet.animal = me.animal
	_puppet.height = func(_x: float, _z: float) -> float: return FAR.y
	add_child(_puppet)
	_puppet.top_level = true
	_puppet.global_transform = Transform3D(Basis.IDENTITY, FAR)
	Cast.dress(_puppet.skin, me.animal)
	_puppet.skin.wear(club.game.setup.outfit(me.seat))
	for mesh: GeometryInstance3D in _puppet.skin.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Dizzy stars are made only the first time something hits this rider.
	for part in _puppet.skin.get_children():
		if part is Halo:
			part.child_entered_tree.connect(_own_layer)
	_ring = ToyChute.make_mark()
	_ring.top_level = true
	_ring.set_instance_shader_parameter(&"tint", Look.of(me))
	_ring.set_instance_shader_parameter(&"close", 0.35)
	add_child(_ring)
	_ring.hide()
	# Once in view before the fight, or the first cloud would be felt.
	global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.1), Vector3.DOWN * 40.0)


func size() -> float:
	return (SIZE.y if me.is_bot else SIZE.x) * _scale


## Bots take turns between the two views. A person always
## throws from their own half, even if both are out at once.
func pane_seat() -> int:
	return me.seat if slot < 0 else int(place.x > 0.0)


func eye() -> Camera3D:
	if Pane.now.size() == 1:
		return Pane.now[0].camera
	var pane := Pane.of_seat(pane_seat())
	return pane.camera if pane else club.game.camera


func _own_layer(part: Node) -> void:
	if part is VisualInstance3D:
		part.layers = CloudClub.LEFT << pane_seat()


func is_up() -> bool:
	return where == Seat.UP and visible


## Where things leave from, and come back to.
func paw() -> Vector3:
	return global_transform * Vector3(0.0, 1.15, 0.35)


# ---- Coming and going -------------------------------------------------------------------

func take_place(at_slot: int) -> void:
	slot = at_slot
	place = PEOPLE[me.seat % 2] if slot < 0 else BOTS[slot % BOTS.size()]
	for part in find_children("*", "VisualInstance3D", true, false):
		_own_layer(part)
	_ring.visible = not me.is_bot


func rise(at_slot: int) -> void:
	take_place(at_slot)
	where = Seat.UP
	age = 0.0
	since = 99.0
	thrown = 0
	hits = 0
	splatted = 0.0
	_throwing = 0.0
	_prey = null
	_want = &""
	_ready_in = randf_range(0.4, 1.4)
	for kind in CloudTuning.KINDS:
		_wait(kind, CloudTuning.FIRST[kind])
		_was[kind] = true
	_was[&"big"] = true
	_puppet.motion.stop()
	_puppet.skin.set_glow(Color.BLACK, 0.0)
	_wake(true)
	aim = _first_aim()
	_floor_under()
	Bus.arena_moment.emit(&"cloud_up", aim, 0.35 if me.is_bot else 0.7)


## The claw follows the ring from now on.
func take_claw() -> void:
	claw = true
	claw_for = 0.0
	_was[&"claw"] = true
	_want = &""
	_prey = null
	if not me.is_bot:
		Bus.arena_moment.emit(&"claw_turn", aim, 0.8)
		if club.game.players:
			club.game.players.buzz(me.seat, 0.5, 0.3, 0.2)


func give_claw() -> void:
	claw = false
	pulled = false


func leave() -> void:
	give_claw()
	if where == Seat.UP:
		where = Seat.LEAVING
		age = 0.0
		_ring.hide()


func vanish() -> void:
	where = Seat.AWAY
	give_claw()
	_wake(false)


func _wake(on: bool) -> void:
	visible = on
	_puppet.skin.visible = on
	_puppet.skin.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	_ring.visible = on and not me.is_bot
	if is_instance_valid(_on_face):
		_on_face.queue_free()
	if on:
		_puppet.skin.settle()


func _first_aim() -> Vector3:
	var foes := club.foes(me)
	if foes.is_empty():
		return club.game.arena.focus().get_center()
	return (foes.pick_random() as Fighter).global_position


# ---- Playing ----------------------------------------------------------------------------

## Once a physics tick while the fight is on.
func play(dt: float) -> void:
	since += dt
	pulled = false
	claw_for += dt
	ready_for = ready_for + dt if charge >= needs() else 0.0
	splatted = maxf(0.0, splatted - dt)
	for kind in CloudTuning.KINDS:
		rest[kind] = maxf(0.0, rest[kind] - dt)
	if _throwing > 0.0:
		_throwing -= dt
		if _throwing <= 0.0:
			_let_fly()
	if age < 0.35:
		return
	var move := Vector3.ZERO
	var pressed: StringName = &""
	var view := eye()
	_swats = false
	if me.is_bot:
		move = _steer() if claw else _think(dt)
		pressed = _want if _ready_in <= 0.0 and not claw else &""
	elif club.game.players:
		club.game.players.fill(_intent, me.seat, view.global_rotation.y if view else 0.0)
		move = Vector3(_intent.move.x, 0, _intent.move.y)
		for kind in CloudTuning.KINDS:
			var down: bool = _intent.get(CloudTuning.BUTTON[kind])
			if down and not _was[kind] and _hit_back():
				_swats = true
			# Held is fine too: it goes as soon as it is ready.
			if down and (not _was[kind] or rest[kind] <= 0.0 and since > 0.4):
				pressed = kind
			_was[kind] = down
		var on: bool = _intent.get(CloudTuning.BIG_BUTTON)
		if on and not _was[&"big"] and charge >= needs():
			pressed = &"big"
		_was[&"big"] = on
		var yank: bool = _intent.get(CloudTuning.CLAW_BUTTON)
		pulled = claw and yank and not _was.get(&"claw", false)
		_was[&"claw"] = yank
	aim += move * CloudTuning.AIM_SPEED * dt
	_keep_in_view(view)
	_floor_under()
	if pressed and can_throw(pressed) and not _swats:
		toss(pressed)


func can_throw(kind: StringName) -> bool:
	if kind == &"big":
		return where == Seat.UP and splatted <= 0.0 and _throwing <= 0.0 and charge >= needs()
	return where == Seat.UP and splatted <= 0.0 and _throwing <= 0.0 and rest[kind] <= 0.0 and club.room_for(kind)


## What it threw, coming back at it.
func incoming() -> Goody:
	for goody in Goody.all:
		if goody.rider == self and goody.way == Goody.Way.BACK:
			return goody
	return null


func _hit_back() -> bool:
	for goody in Goody.all:
		if goody.rider == self and goody.is_in_reach():
			goody.hit_again()
			return true
	return false


func swung() -> void:
	_squash_speed -= 6.0
	since = 0.0
	_puppet.motion.play(&"throw_forward", 1 if randf() < 0.5 else -1)
	if not me.is_bot and club.game.players:
		club.game.players.buzz(me.seat, 0.4, 0.4, 0.12)


func toss(kind: StringName) -> void:
	_next = {kind = kind, at = aim}
	_throwing = THROW
	since = 0.0
	thrown += 1
	if kind == &"big":
		_next.kind = big
		_next.big = true
		charge = 0
		_puppet.motion.play(&"throw_forward", 1)
		return
	_wait(kind, CloudTuning.REST[kind] * (CloudTuning.BOT_REST + CloudTuning.BOT_CROWD * club.bots_up() if me.is_bot else 1.0))
	_puppet.motion.play(&"throw_forward", 1 if randf() < 0.5 else -1)


func _wait(kind: StringName, seconds: float) -> void:
	rest[kind] = seconds
	longest[kind] = maxf(seconds, 0.01)


func _let_fly() -> void:
	_squash_speed -= 5.0
	if _next.has("big"):
		club.big.throw(_next.kind, self, _next.at)
	else:
		club.launch(_next.kind, self, _next.at)
	if not me.is_bot and club.game.players:
		club.game.players.buzz(me.seat, 0.25, 0.1, 0.08)


func needs() -> int:
	return CloudTuning.BIG.bots_need if me.is_bot else CloudTuning.BIG.needs


## One more toward the big one. All three come round before any comes twice.
func _count() -> void:
	if charge >= needs():
		return
	if big == &"" or charge == 0:
		if _bag.is_empty():
			_bag = CloudTuning.BIGS.duplicate()
			_bag.shuffle()
			if _bag[-1] == big:
				_bag.push_front(_bag.pop_back())
		big = _bag.pop_back()
	charge += 1
	if charge >= needs() and not me.is_bot:
		Bus.arena_moment.emit(&"cloud_big_ready", aim, 0.8)
		if club.game.players:
			club.game.players.buzz(me.seat, 0.5, 0.5, 0.25)


## It hit somebody. What a big one hits does not count toward the next.
func scored(_other: Fighter, counts := true) -> void:
	hits += 1
	if counts:
		_count()
	if splatted > 0.0:
		return
	_puppet.skin.set_mood(&"happy", 1.4)
	_puppet.motion.play(&"laugh" if randf() < 0.5 else &"cheer")
	if not me.is_bot and club.game.players:
		club.game.players.buzz(me.seat, 0.3, 0.5, 0.14)


## Its own throw, right back in the face.
func splat(kind: StringName, _at: Vector3) -> void:
	splatted = CloudTuning.SPLATTED
	_throwing = 0.0
	_squash_speed -= 9.0
	_puppet.skin.set_mood(&"dizzy", splatted)
	_puppet.motion.stop()
	if kind == &"bomb":
		_puppet.skin.set_glow(Color("15100e"), 0.82)
	else:
		_on_face = ToyArt.part(kind)
		add_child(_on_face)
		_own_layer(_on_face)
		_on_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Bus.arena_moment.emit(&"cloud_splat", aim, 0.6)
	if not me.is_bot and club.game.players:
		club.game.players.buzz(me.seat, 0.6, 0.8, 0.3)


func _keep_in_view(view: Camera3D) -> void:
	var area := club.game.arena.focus().grow(1.5)
	aim.x = clampf(aim.x, area.position.x, area.end.x)
	aim.z = clampf(aim.z, area.position.z, area.end.z)
	if view == null or not view.is_inside_tree():
		return
	# A bot in a corner can still see the rest of the arena. A player spinning
	# their camera beside it shouldn't steer its throws.
	if me.is_bot and (view is FollowCamera or not Pane.now.is_empty()):
		return
	# The picture moves on with the fight, and takes the ring along.
	var seen := view.get_viewport().get_visible_rect().size
	var behind := view.is_position_behind(aim)
	var on := seen * 0.5 if behind else view.unproject_position(aim)
	var inside := on.clamp(seen * 0.05, seen * 0.95)
	if not behind and on.distance_to(inside) < 1.0:
		return
	var way := view.project_ray_normal(inside)
	if way.y < -0.05:
		var from := view.project_ray_origin(inside)
		var there := from + way * ((aim.y - from.y) / way.y)
		aim = Vector3(clampf(there.x, area.position.x, area.end.x), aim.y, clampf(there.z, area.position.z, area.end.z))


func _floor_under() -> void:
	var top := club.game.arena.focus().position.y + 3.4
	for other in club.game.living():
		if Vector2(other.global_position.x - aim.x, other.global_position.z - aim.z).length() < 2.5:
			top = maxf(top, other.global_position.y + 2.0)
	var hit := club.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(aim.x, top, aim.z), Vector3(aim.x, club.depth(), aim.z), Layers.WORLD))
	_floor_there = not hit.is_empty() and hit.normal.y > 0.5
	if _floor_there:
		aim.y = hit.position.y
		var normal: Vector3 = hit.normal
		var side := normal.cross(Vector3.BACK).normalized()
		_ring.global_transform = Transform3D(Basis(side, normal, side.cross(normal)).scaled_local(Vector3.ONE * 0.62), aim + normal * 0.06)
	else:
		_ring.global_position = aim


# ---- Bots -------------------------------------------------------------------------------

func _think(dt: float) -> Vector3:
	var skill: Dictionary = Persona.LEVELS[club.game.setup.level]
	_ready_in -= dt
	if charge >= needs() and _want != &"big" and _throwing <= 0.0:
		_want = &"big"
		_ready_in = randf_range(0.6, 1.6)
	if _want == &"" or not is_instance_valid(_prey) or club.game.fallen.has(_prey):
		var foes := club.foes(me)
		if foes.is_empty():
			return Vector3.ZERO
		_prey = foes.pick_random()
		_want = [&"fish", &"fish", &"peel", &"peel", &"bomb"].pick_random()
		_ready_in = randf_range(0.5, 1.3) + skill.react
		_turn = randf() * TAU
	var flight: float = CloudTuning.FLIGHT.get(_want, 1.2) + THROW
	var speed := _prey.velocity()
	# Guessing where they will be, more or less.
	var goal: Vector3 = _prey.global_position + Vector3(speed.x, 0, speed.z) * flight * skill.lead
	goal += Vector3(sin(_turn), 0, cos(_turn)) * (0.25 + skill.aim * 4.0)
	if _want == &"peel":
		goal += Vector3(speed.x, 0, speed.z).limit_length(1.0) * 0.8
	var gap: Vector3 = goal - aim
	gap.y = 0.0
	if _ready_in <= 0.0 and rest.get(_want, 0.0) <= 0.0 and gap.length() > (1.6 if _want != &"big" else 2.8):
		_ready_in = 0.1
	if thrown and since < dt * 1.5:
		_want = &""
	return (gap * 0.6).limit_length(1.0)


## With the claw: over somebody, and drop once they are in the light.
func _steer() -> Vector3:
	var skill: Dictionary = Persona.LEVELS[club.game.setup.level]
	if not is_instance_valid(_prey) or club.game.fallen.has(_prey):
		var foes := club.foes(me)
		if foes.is_empty():
			return Vector3.ZERO
		_prey = foes.pick_random()
		_turn = randf() * TAU
	var speed := _prey.velocity()
	var gap: Vector3 = _prey.global_position + Vector3(speed.x, 0, speed.z) * 0.8 * skill.lead - aim
	gap += Vector3(sin(_turn), 0, cos(_turn)) * skill.aim * 2.4
	gap.y = 0.0
	pulled = claw_for > 0.7 + skill.react * 2.0 and gap.length() < 0.7
	return (gap * 0.55).limit_length(0.85)


# ---- Looks ------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _warm > 0.0:
		_warm -= delta
		if _warm <= 0.0 and where == Seat.AWAY:
			vanish()
		return
	if where == Seat.AWAY:
		return
	age += delta
	var view := eye()
	if view == null or not view.is_inside_tree():
		return
	if where == Seat.LEAVING and age > LEAVES:
		vanish()
		return
	_sit(view, delta)
	_act(view, delta)


func _sit(view: Camera3D, delta: float) -> void:
	var seen := view.get_viewport().get_visible_rect().size
	var at := place
	if Pane.now.size() > 1:
		if slot >= 0:
			at = Vector2(-signf(place.x) * 0.80, BY_DIVIDER[(slot >> 1) % BY_DIVIDER.size()])
		else:
			at = Vector2(signf(place.x) * 0.72, 0.14)
	var side := signf(at.x)
	if where == Seat.UP:
		at.x += side * 0.5 * (1.0 - Look.ease_back(clampf(age / ARRIVES, 0.0, 1.0)))
	else:
		var go := clampf(age / LEAVES, 0.0, 1.0)
		at.x += side * go * go * 0.6
		at.y += go * go * 0.3
	at.y += sin(Time.get_ticks_msec() * 0.0014 + me.seat * 2.1) * 0.016
	at.x += sin(Time.get_ticks_msec() * 0.0009 + me.seat * 1.3) * 0.006
	_squash_speed += (-_squash * 190.0 - _squash_speed * 13.0) * minf(delta, 0.033)
	_squash += _squash_speed * minf(delta, 0.033)
	var pixel := Vector2(1.0 + at.x, 1.0 - at.y) * seen * 0.5
	var spot := view.project_position(pixel, DEPTH)
	# When a camera tucks in against scenery, keep the cloud in front of it.
	# A low corner over the edge of a cliff still needs to throw from above.
	var depth := DEPTH
	if view is FollowCamera or not Pane.now.is_empty():
		var low := club.game.arena.focus().position.y + 0.7
		if spot.y < low and spot.y < view.global_position.y:
			depth *= inverse_lerp(view.global_position.y, spot.y, low)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(view.global_position, spot, Layers.WORLD))
		if hit:
			depth = minf(depth, -view.to_local(hit.position).z * 0.85)
		depth = clampf(depth, 0.8, DEPTH)
		if depth < DEPTH:
			spot = view.project_position(pixel, depth)
	# Match the HUD as the lens widens or the window grows taller than 16:9.
	var aspect := 16.0 / 9.0 if Pane.now.size() < 2 else 8.0 / 9.0
	_scale = depth / (view.get_camera_projection().y.y * HEIGHT) * minf(1.0, seen.aspect() / aspect)
	if slot >= 0 and Pane.now.size() > 1:
		_scale *= 0.8
	spot += view.global_basis.y * (_squash * 0.25 * size())
	# Turned toward the middle of the picture, and further round to throw.
	var inward := -side * (1.35 if _throwing > 0.0 or since < 0.35 else 0.62)
	_turn_to = lerp_angle(_turn_to, inward, 1.0 - exp(-14.0 * delta))
	var face := Basis(Vector3.UP, view.global_rotation.y) * Basis(Vector3.RIGHT, minf(0.0, view.global_rotation.x - FightCamera.PITCH))
	global_transform = Transform3D((face * Basis(Vector3.UP, _turn_to)).scaled(Vector3.ONE * size()), spot)
	_cloud.scale = Vector3(1.0 - _squash * 0.4, 1.0 + _squash, 1.0 - _squash * 0.4)


func _act(view: Camera3D, delta: float) -> void:
	_puppet.motion.inputs.dizzy = minf(1.0, splatted)
	if splatted <= 0.0:
		var look := global_transform.affine_inverse() * (view.global_position if since > 4.0 and fmod(age, 7.0) < 2.0 else aim)
		_puppet.motion.wits.notice(FAR + look, 0.2, 1)
	_puppet.global_position = FAR
	_puppet.facing = 0.0
	_puppet.speed = Vector3.ZERO
	_puppet.grounded = true
	_puppet.tick(minf(delta, 0.05))
	_puppet.show_pose()
	_puppet.skin.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0, STANDS + _squash * 0.3, 0) - FAR) * _puppet.motion.frame
	var show := 0.0
	if not me.is_bot and where == Seat.UP:
		show = (1.0 if _floor_there else 0.35) * smoothstep(0.2, 0.6, age) * (0.3 if splatted > 0.0 else 1.0)
	_ring.set_instance_shader_parameter(&"show", show)
	if is_instance_valid(_on_face):
		_wear_it()
	if splatted < 0.4 and splatted > 0.0:
		_puppet.skin.set_glow(Color("15100e"), 0.0)


## A fish or a peel, hanging off its head until it slides down.
func _wear_it() -> void:
	var gone := 1.0 - splatted / CloudTuning.SPLATTED
	if gone > 0.62:
		ToyFx.scrap(_on_face, Vector3.DOWN * 0.6, 0.7)
		_on_face = null
		return
	var bones := _puppet.skin.skeleton
	var head := bones.global_transform * bones.get_bone_global_pose(bones.find_bone(&"head"))
	head.basis = head.basis.orthonormalized().scaled(Vector3.ONE * size() * 1.15)
	_on_face.top_level = true
	_on_face.global_transform = head * Transform3D(Basis(Vector3.UP, 1.4) * Basis(Vector3.FORWARD, 0.3), Vector3(0.0, 0.52 - 0.24 * smoothstep(0.35, 0.62, gone), 0.16 * gone))
