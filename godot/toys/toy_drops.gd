class_name ToyDrops
extends Node3D
## Sends toys down during a round: when, which one, and where it is fair and safe to land.
## The match adds one of these. It listens to Bus and to the match, and asks the arena about floors.

const TRIES := 26
const STEPS := 14

static var _arena_now: Arena

## Whatever the toys are for; its arena is asked for places, freshly each time.
var game: Match
var arena: Arena
var on := false

var fx := ToyFx.new()
var _next := 0.0
var _tried := 0
var _best := Vector3.INF
var _most := -INF
var _bag: Array[StringName] = []
var _chutes: Array[ToyChute] = []


func _init(for_match: Match = null) -> void:
	game = for_match


func _ready() -> void:
	_warm_up()
	add_child(fx)
	Bus.round_started.connect(func(_number: int) -> void: _begin())
	Bus.round_ended.connect(func(_winner: Fighter) -> void: _stop())
	if game:
		game.phase_changed.connect(func(phase: Match.Phase) -> void:
			if phase == Match.Phase.INTRO or phase == Match.Phase.COUNT or phase == Match.Phase.IDLE:
				clear())


## One of everything, down where nobody looks, so no shader has to be made ready in the middle of a fight.
func _warm_up() -> void:
	var shelf := Node3D.new()
	shelf.position = Vector3.DOWN * 40.0
	add_child(shelf)
	for part in ToyArt.names():
		shelf.add_child(ToyArt.part(part))
	shelf.add_child(ToyArt.soap_ball(1.0))
	shelf.add_child(ToyIce.make_look())
	shelf.add_child(ToySlick.make_look())
	shelf.add_child(ToyArt.soap_film(0.3))
	shelf.add_child(ToyChute.make_mark())
	get_tree().create_timer(1.0, false).timeout.connect(shelf.queue_free)


func _exit_tree() -> void:
	clear()
	_arena_now = null


## How much higher things fly here than usual: on the moon a cushion must not send anybody into space.
static func lightness() -> float:
	if not is_instance_valid(_arena_now):
		return 1.0
	var gravity: Variant = _arena_now.get(&"gravity")
	if gravity is Node and &"force" in (gravity as Node):
		return clampf(sqrt(float((gravity as Node).get(&"force")) / Tuning.GRAVITY), 0.55, 1.15)
	return 1.0


func _begin() -> void:
	on = true
	_arena_now = place()
	_forget_best()
	_next = randf_range(ToyTuning.FIRST_DROP.x, ToyTuning.FIRST_DROP.y)


## The round is decided: what is left goes up in little puffs.
func _stop() -> void:
	on = false
	for fighter in Fighter.all:
		fighter.hand.reset()
	for toy: Toy in Toy.all.duplicate():
		toy.fall_apart(true)
	_sweep_up()


## Everything gone at once, for a new round or another arena.
func clear() -> void:
	on = false
	for fighter in Fighter.all:
		fighter.hand.reset()
	for toy: Toy in Toy.all.duplicate():
		toy.where = Toy.Where.GONE
		toy.queue_free()
	_sweep_up()
	fx.clear()


func _sweep_up() -> void:
	for chute in _chutes:
		if is_instance_valid(chute):
			chute.queue_free()
	_chutes.clear()
	if is_inside_tree():
		for bit in get_tree().get_nodes_in_group(&"toy_bits"):
			if bit is ToyTrap:
				(bit as ToyTrap).pop(true)
			else:
				bit.queue_free()


func place() -> Arena:
	return game.arena if game else arena


func _physics_process(delta: float) -> void:
	if not on:
		return
	_next -= delta
	if _next > 0.0:
		return
	var loose := Toy.all.filter(func(toy: Toy) -> bool: return toy.is_free()).size()
	if loose >= ToyTuning.MOST_LOOSE or Toy.all.size() >= ToyTuning.MOST_AT_ALL:
		_next = 1.5
		return
	# One place a tick: looking everywhere at once would be felt.
	if _tried < TRIES:
		_try_somewhere()
		return
	var spot := _best
	_forget_best()
	if spot == Vector3.INF or place() and not place().is_safe(spot + Vector3.UP * 0.05, 3.0):
		_next = 0.7
		return
	_next = randf_range(ToyTuning.BETWEEN.x, ToyTuning.BETWEEN.y)
	send(draw(), spot)


## Every kind comes round before any comes twice.
func draw() -> StringName:
	if _bag.is_empty():
		_bag = Toy.KINDS.duplicate()
		_bag.shuffle()
	return _bag.pop_back()


func send(kind: StringName, spot: Vector3) -> Toy:
	var toy := Toy.make(kind)
	var chute := ToyChute.new(self, toy, spot)
	_chutes = _chutes.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	_chutes.append(chute)
	add_child(toy)
	add_child(chute)
	return toy


# ---- Where ------------------------------------------------------------------------------

## Level floor that will still be there, that somebody can walk to, a fair way from everybody.
func find_spot(near := Vector3.INF, within := 0.0) -> Vector3:
	_forget_best()
	for i in TRIES:
		_try_somewhere(near, within)
	return _best


func _forget_best() -> void:
	_tried = 0
	_best = Vector3.INF
	_most = -INF


func _try_somewhere(near := Vector3.INF, within := 0.0) -> void:
	_tried += 1
	var on_arena := place()
	var area := on_arena.focus() if on_arena else AABB(Vector3(-6, 0, -6), Vector3(12, 4, 12))
	var at := Vector3(area.position.x + randf() * area.size.x, 0, area.position.z + randf() * area.size.z)
	if near != Vector3.INF:
		var turn := randf() * TAU
		at = near + Vector3(sin(turn), 0, cos(turn)) * within * sqrt(randf())
	var floor_ := land_at(at, area)
	if floor_ == Vector3.INF:
		return
	var living := Fighter.all.filter(func(fighter: Fighter) -> bool: return fighter.state != Fighter.State.OUT)
	var closest := 99.0
	for fighter: Fighter in living:
		closest = minf(closest, Vector2(fighter.global_position.x - floor_.x, fighter.global_position.z - floor_.z).length())
	# Not on anybody's head, and not so far off that nobody bothers.
	var score := randf() * 2.5 - _off_middle(floor_, area) * 2.0 + minf(closest, 3.0) - maxf(0.0, closest - 6.0)
	if near != Vector3.INF:
		score -= floor_.distance_to(near)
	if score > _most and _can_be_reached(floor_, living, on_arena):
		_most = score
		_best = floor_


## The floor under this place, or INF when it is no place for a toy.
func land_at(at: Vector3, area: AABB) -> Vector3:
	var space := get_world_3d().direct_space_state
	var top := area.end.y + ToyTuning.DROP_FROM
	var low := area.position.y - 3.0
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, top, at.z), Vector3(at.x, low, at.z), Layers.WORLD | Layers.PROP))
	if hit.is_empty() or hit.normal.y < 0.93 or hit.collider is RigidBody3D and not (hit.collider as RigidBody3D).freeze:
		return Vector3.INF
	var spot: Vector3 = hit.position
	var on_arena := place()
	for step: Vector3 in [Vector3.ZERO, Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
		if on_arena and not on_arena.is_safe(spot + step + Vector3.UP * 0.05, 5.0 if step == Vector3.ZERO else 1.0):
			return Vector3.INF
	return spot


static func _off_middle(at: Vector3, area: AABB) -> float:
	var middle := area.get_center()
	return Vector2((at.x - middle.x) / maxf(1.0, area.size.x), (at.z - middle.z) / maxf(1.0, area.size.z)).length() * 2.0


## Walk the arena's own directions from somebody and see whether they arrive.
func _can_be_reached(spot: Vector3, living: Array, on_arena: Arena) -> bool:
	if on_arena == null or living.is_empty():
		return true
	var here: Vector3 = (living.pick_random() as Fighter).global_position
	for i in STEPS:
		if Vector2(here.x - spot.x, here.z - spot.z).length() < 1.2 and absf(here.y - spot.y) < 1.0:
			return true
		var step := on_arena.path_step(here, spot)
		if step.distance_to(here) < 0.1:
			return false
		here = step
	return false
