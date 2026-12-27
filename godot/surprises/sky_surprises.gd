class_name SkySurprises
extends Node3D
## Once a round or so the sky has something for everybody: a rain of fish, a rubber duck as big as a car, or a
## piñata. The match adds one of these wherever toys come down; it says when, what and where.

var game: Match
var drops: ToyDrops
var on := false

var _next := 0.0
var _bag: Array[StringName] = []
var _last: StringName
## Looking for a place: what for, how often, and the best so far.
var _wanted: StringName
var _tries := 0
var _best := Vector3.INF
var _most := -INF
var _rain := -1.0
var _drop_in := 0.0
var _middle := Vector3.ZERO
## Which bots care about the piñata, decided once each.
var _keen := {}


func _init(for_match: Match, with: ToyDrops) -> void:
	game = for_match
	drops = with


func _ready() -> void:
	_warm_up()
	Bus.round_started.connect(func(_number: int) -> void: _begin())
	Bus.round_ended.connect(func(_winner: Fighter) -> void: _stop())
	game.phase_changed.connect(func(phase: Match.Phase) -> void:
		if phase == Match.Phase.INTRO or phase == Match.Phase.COUNT or phase == Match.Phase.IDLE:
			clear())


## Shown once where nobody looks, so that nothing has to be made ready in the middle of a fight.
func _warm_up() -> void:
	var shelf := Node3D.new()
	shelf.position = Vector3.DOWN * 40.0
	add_child(shelf)
	for part in SkyArt.names():
		shelf.add_child(SkyArt.part(part))
	get_tree().create_timer(1.0, false).timeout.connect(shelf.queue_free)


func _begin() -> void:
	clear()
	on = true
	_next = randf_range(SkyTuning.FIRST.x, SkyTuning.FIRST.y)


func _stop() -> void:
	on = false
	_rain = -1.0
	for child in get_children():
		if child.has_method(&"leave"):
			child.call(&"leave")


func clear() -> void:
	on = false
	_rain = -1.0
	_wanted = &""
	_keen.clear()
	for child in get_children():
		if child.has_method(&"leave"):
			child.queue_free()


func is_busy() -> bool:
	return _rain >= 0.0 or duck() != null or pinata() != null


func duck() -> SkyDuck:
	return _only(func(child: Node) -> bool: return child is SkyDuck)


func pinata() -> SkyPinata:
	return _only(func(child: Node) -> bool: return child is SkyPinata)


## What the camera should have in the picture, or INF.
func watch() -> Vector3:
	var big := duck()
	if big:
		return (big.spot if big.is_up() else big.global_position) + Vector3.UP * 1.3
	var prize := pinata()
	if prize and prize.way < SkyPinata.Way.LEAVING:
		return prize.spot + Vector3.UP * 1.6
	return Vector3.INF


func _only(such: Callable) -> Node:
	for child in get_children():
		if such.call(child) and not child.is_queued_for_deletion():
			return child
	return null


func _physics_process(dt: float) -> void:
	if not on or game.phase != Match.Phase.FIGHT:
		return
	if _rain >= 0.0:
		_pour(dt)
	if _wanted:
		_look_for_a_place()
		return
	if drops == null:
		return
	_next -= dt
	if _next <= 0.0 and not is_busy():
		_want(_draw())


## All of them come round before any comes twice, and never the same twice running.
func _draw() -> StringName:
	if _bag.is_empty():
		_bag = SkyTuning.KINDS.duplicate()
		_bag.shuffle()
		if _bag[-1] == _last:
			_bag.push_front(_bag.pop_back())
	return _bag.pop_back()


func _want(kind: StringName) -> void:
	_wanted = kind
	_tries = 0
	_best = Vector3.INF
	_most = -INF


## One place a tick.
func _look_for_a_place() -> void:
	_tries += 1
	var near := _crowd()
	var turn := randf() * TAU
	var at := near + Vector3(sin(turn), 0, cos(turn)) * 7.0 * sqrt(randf())
	var spot := drops.land_at(at, game.arena.focus())
	if spot != Vector3.INF and absf(spot.y - near.y) < 3.0:
		var room := 1.0 if _wanted == &"fish" else _room_at(spot, SkyTuning.DUCK.room)
		var score := room * 6.0 - Vector2(spot.x - near.x, spot.z - near.z).length() * 0.35 + randf()
		if room > 0.7 and score > _most:
			_most = score
			_best = spot
	if _tries < 40:
		return
	var kind := _wanted
	_wanted = &""
	if _best == Vector3.INF:
		# No room for anything big here now.
		if kind != &"fish":
			_bag.push_front(kind)
		_next = 3.0
		return
	send(kind, _best)


## Where it is worth happening: around some person who is still in, or else around anybody.
func _crowd() -> Vector3:
	var left := game.living()
	var people := left.filter(func(fighter: Fighter) -> bool: return not fighter.is_bot)
	var them := people if people else left
	if them.is_empty():
		return game.arena.focus().get_center()
	return (them[_tries % them.size()] as Fighter).global_position


## How much of the ring around here is level floor, 0..1.
func _room_at(spot: Vector3, wide: float) -> float:
	var good := 0
	for i in 8:
		var at := spot + Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0)) * wide
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.6, at + Vector3.DOWN * 0.5, Layers.WORLD))
		good += int(not hit.is_empty() and absf(hit.position.y - spot.y) < 0.3)
	return good / 8.0


func send(kind: StringName, spot: Vector3) -> void:
	_last = kind
	_next = randf_range(SkyTuning.BETWEEN.x, SkyTuning.BETWEEN.y)
	Bus.arena_warning.emit(&"sky", {fish = "Fish rain! Watch your head!", duck = "Giant duck incoming!", pinata = "Piñata time! Whack it!"}[kind])
	Bus.mode_moment.emit(StringName("sky_" + kind), spot + Vector3.UP * 3.0, 0.9)
	match kind:
		&"fish":
			_rain = 0.0
			_middle = spot
			_drop_in = SkyTuning.FISH.warn
		&"duck":
			add_child(SkyDuck.new(self, spot))
		&"pinata":
			_keen.clear()
			add_child(SkyPinata.new(self, spot))


# ---- Fish -------------------------------------------------------------------------------

func _pour(dt: float) -> void:
	var t: Dictionary = SkyTuning.FISH
	_rain += dt
	if _rain > float(t.warn) + float(t.lasts):
		if get_children().any(func(child: Node) -> bool: return child is SkyFish and (child as SkyFish).is_up()):
			return
		_rain = -1.0
		return
	_drop_in -= dt
	if _drop_in > 0.0:
		return
	_drop_in = float(t.gap) * randf_range(0.6, 1.4)
	var at := Vector3.INF
	# Some of them mean somebody.
	var left := game.living()
	if randf() < t.aim and left:
		var who: Fighter = left.pick_random()
		at = who.global_position + who.velocity() * Vector3(0.7, 0, 0.7) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	else:
		var turn := randf() * TAU
		at = _crowd_soft() + Vector3(sin(turn), 0, cos(turn)) * float(t.wide) * sqrt(randf())
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 5.0, at + Vector3.DOWN * 7.0, Layers.WORLD))
	if hit and hit.normal.y > 0.6:
		add_child(SkyFish.new(self, hit.position, hit.normal))


## The cloud drifts after whoever is running from it.
func _crowd_soft() -> Vector3:
	_middle = _middle.lerp(_crowd(), 0.06)
	return _middle


# ---- Sweets and toys --------------------------------------------------------------------

func scatter(at: Vector3, count: int, hard: float) -> void:
	var there := get_children().filter(func(child: Node) -> bool: return child is SkyCandy).size()
	for i in mini(count, int(SkyTuning.CANDY.most) - there):
		var turn := randf() * TAU
		add_child(SkyCandy.new(self, at, Vector3(sin(turn), 0, cos(turn)) * randf_range(0.35, 1.0) * hard + Vector3.UP * randf_range(3.5, 7.5)))


func pop_toys(at: Vector3, count: int) -> void:
	for i in count:
		var toy := Toy.make(drops.draw())
		drops.add_child(toy)
		toy.global_position = at
		var turn := randf() * TAU
		toy.let_fall(Vector3(sin(turn) * 2.6, 6.0, cos(turn) * 2.6), Vector3(randf_range(-3, 3), 2.0, randf_range(-3, 3)))
		toy.slippery = 0.5


# ---- Bots -------------------------------------------------------------------------------

## The way a bot is going, bent by whatever is coming down or hanging about.
func steer(who: Fighter, way: Vector3, nous: float) -> Vector3:
	if not on:
		return way
	var here := who.global_position
	for child in get_children():
		if child is SkyFish:
			var fish := child as SkyFish
			if fish.is_up() and _flat(here - fish.spot).length() < 0.8 and fish.is_noticed(who, nous) and way.length() < 0.6:
				var out := _flat(here - fish.spot)
				return out.normalized() if out.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, who.seat * 1.3)
		elif child is SkyDuck:
			var big := child as SkyDuck
			var gap := _flat(here - big.spot)
			if big.is_up() and gap.length() < 2.4 and big.is_noticed(who, nous):
				return gap.normalized() if gap.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, who.seat * 1.3)
		elif child is SkyCandy and who.stamina < 65.0 and who.holding() == null:
			var sweet := child as SkyCandy
			var gap := _flat(sweet.global_position - here)
			if sweet.is_down() and gap.length() < 3.2 and absf(sweet.global_position.y - here.y) < 0.8:
				return gap.normalized()
	var prize := pinata()
	if prize and prize.is_ready_to_hit() and who.holding() == null and is_keen(who):
		var gap := _flat(prize.global_position - here)
		if gap.length() < 9.0 and absf(prize.spot.y - here.y) < 0.8:
			return gap.normalized() * clampf((gap.length() - 0.75) * 2.0, 0.12, 1.0)
	return way


## Should this bot swing at the piñata now?
func wants_to_hit(who: Fighter) -> bool:
	var prize := pinata()
	if prize == null or not prize.is_ready_to_hit() or not is_keen(who) or who.holding():
		return false
	var gap := _flat(prize.global_position - who.global_position)
	return gap.length() < 1.45 and absf(prize.spot.y - who.global_position.y) < 0.8 and who.forward().dot(gap.normalized()) > 0.5


func is_keen(who: Fighter) -> bool:
	if not _keen.has(who):
		# Never all of them: the rest go on fighting.
		_keen[who] = randf() < 0.45
	return _keen[who]


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
