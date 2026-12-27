class_name EmberGrates
extends Node3D
## Every floor grate: resting, glowing up as a warning, then roaring. The forge fires them on its
## own in a pattern; a bellows lever fires a whole side at once, credited to whoever hit it.

enum State { REST, TELL, ROAR }

const TELL := 1.7
## A lever's grates light up at once but still give everybody a fair chance.
const LEVER_TELL := 1.2
const ROAR := 1.5
const RADIUS := 1.05
const TALL := 2.3
## The forge's own rhythm: seconds between turns, early and late in a round.
const PAUSE := Vector2(4.6, 2.4)
const FIRST := 4.0

class Grate:
	var id: StringName
	var side: StringName
	var chunk: StringName
	var at := Vector3.ZERO
	var state := State.REST
	var time := 0.0
	var tell := TELL
	var by: Fighter

	## 0 cold .. 1 about to roar.
	func warmth() -> float:
		match state:
			State.TELL:
				return clampf(time / tell, 0.0, 1.0)
			State.ROAR:
				return 1.0
		return 0.0

var arena: Ember
var all: Array[Grate] = []
var _next := FIRST
var _chance := RandomNumberGenerator.new()
var _last: Array[StringName] = []


func setup(in_arena: Ember) -> void:
	arena = in_arena
	for entry: Dictionary in arena.map.data.grates:
		var grate := Grate.new()
		grate.id = entry.id
		grate.side = entry.side
		grate.chunk = entry.chunk
		grate.at = Vector3(entry.at[0], entry.at[1], entry.at[2])
		all.append(grate)


func reset() -> void:
	_next = FIRST
	_last.clear()
	calm()


func calm() -> void:
	for grate in all:
		grate.state = State.REST
		grate.time = 0.0
		grate.by = null


func works(grate: Grate, ahead := 0.0) -> bool:
	var fall: float = arena.map.falls[grate.chunk]
	return fall <= 0.0 or arena.map.clock + ahead < fall


func light(grate: Grate, tell: float, by: Fighter = null) -> void:
	if grate.state != State.REST or not works(grate, tell):
		return
	grate.state = State.TELL
	grate.time = 0.0
	grate.tell = tell
	grate.by = by
	Bus.arena_moment.emit(&"ember_tell", grate.at, 0.12)


func fire_side(side: StringName, by: Fighter) -> void:
	for grate in all:
		if grate.side == side or grate.side == &"both":
			if grate.state == State.TELL:
				grate.by = by
			light(grate, LEVER_TELL, by)


func advance(delta: float) -> void:
	_next -= delta
	if _next <= 0.0:
		var late := clampf(arena.map.clock / 70.0, 0.0, 1.0)
		_next = lerpf(PAUSE.x, PAUSE.y, late)
		_take_turn(2 if late < 0.35 else 3)
	for grate in all:
		if grate.state == State.REST:
			continue
		grate.time += delta
		if not works(grate):
			grate.state = State.REST
		elif grate.state == State.TELL and grate.time >= grate.tell:
			grate.state = State.ROAR
			grate.time = 0.0
			Bus.arena_moment.emit(&"ember_flame", grate.at, 0.4)
		elif grate.state == State.ROAR:
			if grate.time >= ROAR:
				grate.state = State.REST
				grate.by = null
			else:
				_scorch(grate)


## Grates that have not just had a go, so the pattern moves around the forge.
func _take_turn(count: int) -> void:
	var ready: Array[Grate] = []
	for grate in all:
		if grate.state == State.REST and works(grate, 4.0) and not _last.has(grate.id):
			ready.append(grate)
	_last.clear()
	for i in mini(count, ready.size()):
		var pick: Grate = ready.pop_at(_chance.randi() % ready.size())
		_last.append(pick.id)
		light(pick, TELL)


func _scorch(grate: Grate) -> void:
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT:
			continue
		var gap := fighter.center() - grate.at
		if gap.y > -0.2 and gap.y < TALL and Vector2(gap.x, gap.z).length() < RADIUS:
			arena.heat.catch_fire(fighter, grate.by)


func threatens(at: Vector3, ahead: float) -> bool:
	for grate in all:
		if grate.state == State.REST or absf(at.y - grate.at.y) > 1.2:
			continue
		if grate.state == State.TELL and grate.tell - grate.time > ahead + 0.5:
			continue
		if Vector2(at.x - grate.at.x, at.z - grate.at.z).length() < RADIUS + 0.35:
			return true
	return false


## Is this spot on one of the grates a lever would set off?
func would_catch(at: Vector3, side: StringName) -> bool:
	for grate in all:
		if (grate.side == side or grate.side == &"both") and grate.state != State.ROAR and works(grate, LEVER_TELL):
			if absf(at.y - grate.at.y) < 1.4 and Vector2(at.x - grate.at.x, at.z - grate.at.z).length() < RADIUS + 0.25:
				return true
	return false


## Grates that glow or roar are somewhere to put people.
func traps() -> Array[Chance]:
	var out: Array[Chance] = []
	for grate in all:
		if grate.state == State.TELL and grate.tell - grate.time < 0.9 or grate.state == State.ROAR and grate.time < ROAR - 0.7:
			out.append(Chance.trap(grate.id, grate.at, 0.8))
	return out
