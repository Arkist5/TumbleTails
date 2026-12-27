class_name Field
extends RefCounted
## What all bots in a match share: a coarse map of where there is floor, and where everybody was
## a moment ago, so each bot can react late like a person does.

const CELL := 1.25
const RAYS_PER_TICK := 10
const HISTORY := 40
## A flank needs this much more height than its surroundings to count as high ground.
const HIGH := 1.0

var game: Match
## Floor spots, and how safe each was when last looked at.
var spots: Array[Vector3] = []
var floor_seen: Array[bool] = []
var safe: Array[bool] = []
var last_out := -99.0
var time := 0.0

## When each kind of trick was last pulled, by whichever bot.
var _pulled: Dictionary[StringName, float] = {}
var _next := 0
var _offers: Array[Chance] = []
var _offers_until := -1.0
var _arena: Arena
var _past: Array[PackedVector3Array] = []
var _tick := 0
var _base := 0.0


func _init(match_node: Match) -> void:
	game = match_node
	Bus.fell_out.connect(_on_fell_out)


func begin_round() -> void:
	time = 0.0
	last_out = -99.0
	_offers.clear()
	_offers_until = -1.0
	_pulled.clear()
	_past.clear()
	var area := game.arena.focus()
	_base = area.position.y
	if _arena != game.arena:
		_arena = game.arena
		spots.clear()
		floor_seen.clear()
		safe.clear()
		var wide := maxi(1, int(area.size.x / CELL))
		var deep := maxi(1, int(area.size.z / CELL))
		for x in wide:
			for z in deep:
				spots.append(Vector3(area.position.x + (x + 0.5) * area.size.x / wide, area.end.y + 1.0, area.position.z + (z + 0.5) * area.size.z / deep))
				floor_seen.append(false)
				safe.append(false)
	_next = 0


## Called sixty times a second by whichever bot thinks first.
func advance(delta: float) -> void:
	time += delta
	_tick += 1
	var now := PackedVector3Array()
	for fighter in game.fighters:
		now.append(fighter.center())
	_past.push_front(now)
	if _past.size() > HISTORY:
		_past.pop_back()
	# The first look is all at once; after that the map is refreshed a few cells at a time.
	var looks := spots.size() if _tick <= 1 or time <= delta * 1.5 else RAYS_PER_TICK
	var space := game.get_world_3d().direct_space_state
	var top := game.arena.focus().end.y + 3.0
	for look in looks:
		var spot := spots[_next]
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(spot.x, top, spot.z), Vector3(spot.x, game.arena.kill_height, spot.z), 1))
		floor_seen[_next] = not down.is_empty()
		if down:
			spots[_next].y = down.position.y
		safe[_next] = floor_seen[_next] and game.arena.is_safe(spots[_next], 1.5)
		_next = (_next + 1) % spots.size()


## What the arena offers, a tenth of a second old at most.
func chances() -> Array[Chance]:
	if time >= _offers_until:
		_offers_until = time + 0.1
		_offers = game.arena.chances()
	return _offers


func chance(id: StringName) -> Chance:
	for offer in chances():
		if offer.id == id:
			return offer
	return null


func pulled(kind: StringName) -> void:
	_pulled[kind] = time


## A trick somebody just did is old hat for a while, so it is a fist fight with tricks in it and
## not the other way round. 0..1
func fresh(kind: StringName) -> float:
	return clampf((time - _pulled.get(kind, -99.0)) / 9.0, 0.0, 1.0)


## Where a fighter seemed to be `ago` seconds back.
func seen(fighter: Fighter, ago: float) -> Vector3:
	if _past.is_empty():
		return fighter.center()
	return _past[clampi(int(ago * 60.0), 0, _past.size() - 1)][fighter.seat]


## How far you can go this way before the floor ends, up to `most` metres.
func room(from: Vector3, way: Vector3, most := 6.0, ahead := 0.4) -> float:
	var gone := 0.6
	while gone < most:
		if not game.arena.is_safe(from + way * gone, ahead):
			return gone
		gone += 0.6
	return most


## The nearest way out of the arena: [direction, distance].
func nearest_drop(from: Vector3) -> Array:
	var best := Vector3.FORWARD
	var least := 99.0
	for turn in 12:
		var way := Vector3(sin(turn * TAU / 12.0), 0, cos(turn * TAU / 12.0))
		var free := room(from, way, 9.0)
		if free < least:
			least = free
			best = way
	return [best, least]


## The way with the most floor ahead, up to `most`: [direction, distance].
func widest(from: Vector3, most: float) -> Array:
	var best := Vector3.FORWARD
	var top := -1.0
	for turn in 12:
		var way := Vector3(sin(turn * TAU / 12.0), 0, cos(turn * TAU / 12.0))
		var free := room(from, way, most)
		if free > top:
			top = free
			best = way
	return [best, top]


## The safe floor spot that scores best. `worth` takes a spot and returns a number.
func best_spot(worth: Callable) -> Vector3:
	# The map is a fifth of a second old at most, so the winner is asked about once more.
	for attempt in 4:
		var best := -1
		var top := -INF
		for index in spots.size():
			if not safe[index]:
				continue
			var score: float = worth.call(spots[index])
			if score > top:
				top = score
				best = index
		if best < 0:
			break
		if game.arena.is_safe(spots[best], 1.5):
			return spots[best]
		safe[best] = false
	return Vector3.INF


func is_high(spot: Vector3) -> bool:
	return spot.y > _base + HIGH


func _on_fell_out(_fighter: Fighter, _by: Fighter) -> void:
	last_out = time
