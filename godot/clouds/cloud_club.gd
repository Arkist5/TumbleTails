class_name CloudClub
extends Node3D
## Nobody sits out. Whoever is out of a round gets a cloud at the edge of the picture and throws fish, banana
## peels and bombs at whoever is left. The match adds one of these in every mode where out means out.

## `who` hit something out of the air and it went back to `thrower`.
signal returned(who: Fighter, thrower: Fighter)
signal launched(goody: Goody)

## Visual layers 18 and 19. Riders sit in front of one lens, never in the other player's
## arena. The things they throw, including the warning marks, are still for everybody.
const LEFT := 1 << 17
const BOTH := LEFT | (LEFT << 1)

static var _fluff: ShaderMaterial

var game: Match
var riders: Dictionary[Fighter, CloudRider] = {}
var big := BigThrow.new(self)

## Seconds until somebody who just went out is sitting up there.
var _coming: Dictionary[Fighter, float] = {}
var _own_fx: ToyFx
var _room := 0.0


static func fluff() -> ShaderMaterial:
	if _fluff == null:
		_fluff = ShaderMaterial.new()
		_fluff.shader = load("res://clouds/cloud.gdshader")
	return _fluff


func _init(of_match: Match) -> void:
	game = of_match
	# SplitView puts the eyes in place at 55. Riders sit down at 57, before the HUD at 60.
	process_priority = 56


func _ready() -> void:
	if ToyFx.here == null:
		_own_fx = ToyFx.new()
		add_child(_own_fx)
	# With the toys turned off nothing comes by itself, but a big throw still needs its duck.
	if game.surprises == null:
		game.surprises = SkySurprises.new(game, null)
		game.add_child(game.surprises)
	add_child(big)
	for fighter in game.fighters:
		var rider := CloudRider.new(self, fighter)
		riders[fighter] = rider
		add_child(rider)
	game.retired.connect(_on_retired)
	game.phase_changed.connect(_on_phase)


func _on_retired(fighter: Fighter) -> void:
	if game.phase == Match.Phase.FIGHT and game.fallen.has(fighter) and not game.waiting.has(fighter):
		_coming[fighter] = CloudTuning.COMES


func _on_phase(phase: Match.Phase) -> void:
	if phase == Match.Phase.FIGHT:
		return
	_coming.clear()
	if phase == Match.Phase.ROUND_OVER or phase == Match.Phase.DONE:
		for rider: CloudRider in riders.values():
			rider.leave()
		if _own_fx:
			clear()
		return
	# A restart can skip the time a solo camera would take to ease back in.
	_room = 0.0
	for rider: CloudRider in riders.values():
		rider.vanish()
	clear()


## Everything they threw is gone.
func clear() -> void:
	big.clear()
	for goody in Goody.all.duplicate():
		goody.queue_free()
	if _own_fx:
		_own_fx.clear()


func _process(_delta: float) -> void:
	for pane in Pane.now:
		var visible_layers := BOTH if Pane.now.size() == 1 else LEFT << pane.seat
		var mask := (pane.camera.cull_mask & ~BOTH) | visible_layers
		if pane.camera.cull_mask != mask:
			pane.camera.cull_mask = mask


func _physics_process(dt: float) -> void:
	if game.phase != Match.Phase.FIGHT:
		return
	for fighter: Fighter in _coming.keys():
		_coming[fighter] -= dt
		if _coming[fighter] <= 0.0:
			_coming.erase(fighter)
			seat(fighter)
	if game.arena is ClawCabinet:
		(game.arena as ClawCabinet).welcome(self)
	for rider: CloudRider in riders.values():
		if rider.where == CloudRider.Seat.UP:
			if rider.me.is_bot and rider.slot < 0:
				# Someone handed their controller over while already on a cloud.
				rider.take_place(_free_slot())
			rider.play(dt)


func seat(fighter: Fighter) -> void:
	riders[fighter].rise(_free_slot() if fighter.is_bot else -1)


func _free_slot() -> int:
	var taken := riders.values().filter(func(rider: CloudRider) -> bool: return rider.where == CloudRider.Seat.UP).map(func(rider: CloudRider) -> int: return rider.slot)
	var slot := 0
	while taken.has(slot):
		slot += 1
	return slot


## Somebody whose seat a bot has taken over meanwhile.
func rider_of(fighter: Fighter) -> CloudRider:
	return riders.get(fighter)


func is_up(fighter: Fighter) -> bool:
	return riders.has(fighter) and riders[fighter].is_up()


func bots_up() -> int:
	return riders.values().filter(func(rider: CloudRider) -> bool: return rider.me.is_bot and rider.is_up()).size()


func people_up() -> int:
	return riders.values().filter(func(rider: CloudRider) -> bool: return not rider.me.is_bot and rider.is_up()).size()


## Some person up there is having fun, so there is no hurry to end a round between bots.
func is_busy() -> bool:
	return riders.values().any(func(rider: CloudRider) -> bool: return not rider.me.is_bot and rider.is_up() and rider.since < 5.0)


## How much of the picture's sides the camera leaves to the clouds of people, 0..1 of half a screen.
func side_room(delta: float) -> float:
	_room = move_toward(_room, 0.16 if people_up() > 0 and game.phase == Match.Phase.FIGHT else 0.0, delta * 0.2)
	return _room


## Everybody still in who is not on this one's side.
func foes(fighter: Fighter) -> Array[Fighter]:
	return game.living().filter(func(other: Fighter) -> bool: return other != fighter and not game.allies(other, fighter))


## What falls below here is gone.
func depth() -> float:
	return game.arena.kill_height - 1.0


# ---- Throwing ---------------------------------------------------------------------------

func room_for(kind: StringName) -> bool:
	return Goody.all.filter(func(goody: Goody) -> bool: return goody.kind == kind and goody.way < Goody.Way.BACK).size() < CloudTuning.MOST[kind]


func launch(kind: StringName, rider: CloudRider, at: Vector3) -> Goody:
	var goody := Goody.new(kind, rider, at)
	add_child(goody)
	Bus.arena_moment.emit(&"cloud_throw", at, 0.25 if rider.me.is_bot else 0.5)
	launched.emit(goody)
	return goody


## Somebody kicked a fizzing bomb along.
func batted(goody: Goody, _who: Fighter) -> void:
	Bus.arena_moment.emit(&"cloud_bat", goody.global_position, 0.6)


func bang(goody: Goody) -> void:
	var at := goody.global_position
	var by := goody.by if is_instance_valid(goody.by) else null
	bang_look(at, 1.0)
	Bus.mode_moment.emit(&"bomb_bang", at, 0.9)
	Bus.arena_moment.emit(&"bomb", at, 1.1)
	if game.tempo:
		game.tempo.hit_stop(0.06)
	var reach: float = CloudTuning.BOMB.reach
	for other in game.living():
		if other.state == Fighter.State.OUT or by and other != by and game.allies(other, by):
			continue
		var gap := other.center() - at
		if gap.length() > reach:
			continue
		var near := 1.0 - gap.length() / reach
		gap.y = 0.0
		var power: Vector2 = CloudTuning.BOMB.power
		if other.take_hit(null, &"prop", lerpf(power.x, power.y, near), other.center(), (gap.normalized() + Vector3.UP * 0.5).normalized()) and by:
			if other != by:
				other.note_hit(by)
			if is_instance_valid(goody.rider) and goody.rider.me == by:
				goody.rider.scored(other, not goody.free_of_charge)
	for other: Goody in Goody.all.duplicate():
		if other != goody and other.is_near(at, reach):
			other.hurry()
	for toy in Toy.all:
		if not toy.freeze and toy.global_position.distance_to(at) < reach:
			toy.apply_central_impulse(((toy.global_position - at).normalized() * 4.0 + Vector3.UP * 4.0) * toy.mass)
	goody.queue_free()


func bang_look(at: Vector3, big: float) -> void:
	if ToyFx.here == null:
		return
	var sparks := ToyFx.here.bursts
	sparks.one(Bursts.Kind.FLASH, Color("fff6d0"), at, Vector3.ZERO, 0.2, {size = 2.4 * big})
	sparks.one(Bursts.Kind.RING, Color.WHITE, at, Vector3.ZERO, 0.4, {size = 0.7 * big, growth = 5.4})
	sparks.spray(Bursts.Kind.STAR, TickMode.FIRE, 26, at, Vector3.ZERO, 7.0 * big, 4.6 * big, 0.7, {size = 0.21 * big, gravity = 9.0 * big, drag = 1.2, spin = 9.0})
	sparks.spray(Bursts.Kind.PUFF, TickMode.SMOKE, 18, at, Vector3.ZERO, 4.4 * big, 2.0 * big, 0.8, {size = 0.5 * big, drag = 3.0, growth = 2.0})
	sparks.spray(Bursts.Kind.STREAK, TickMode.FIRE, 12, at, Vector3.ZERO, 12.0 * big, 3.6 * big, 0.28, {size = 0.09 * big, drag = 2.5, stretch = 7.0})


# ---- Bots on the ground -----------------------------------------------------------------

## The way a bot is going, bent round whatever it has noticed lying about.
func steer(who: Fighter, way: Vector3, nous: float) -> Vector3:
	var here := who.global_position
	for goody in Goody.all:
		if goody.way > Goody.Way.DOWN or absf(goody.to.y - here.y) > 2.5:
			continue
		var gap := here - (goody.to if goody.way == Goody.Way.COMING else goody.global_position)
		gap.y = 0.0
		var far := gap.length()
		if far > 3.6 or not goody.is_noticed(who, nous):
			continue
		if goody.kind == &"bomb":
			if far < CloudTuning.BOMB.reach + 0.5:
				return gap.normalized() if far > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, who.seat * 1.3)
		elif goody.way == Goody.Way.COMING:
			if far < 0.9 and way.length() < 0.6:
				return gap.normalized() if far > 0.05 else Vector3.RIGHT
		elif goody.kind == &"peel" and far < 1.8 and way.length() > 0.1 and way.normalized().dot(-gap.normalized()) > 0.6:
			var side := way.cross(Vector3.UP).normalized()
			return (way + side * way.length() * (1.2 if gap.dot(side) >= 0.0 else -1.2)).limit_length(way.length())
	return way
