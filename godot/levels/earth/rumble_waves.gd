class_name RumbleWaves
extends RefCounted
## The mountain's temper. A hard landing on a lit paw rune sends a wave through the columns round
## it: they sink and glow, then throw whoever stands on them. Whoever stomped gets the credit.

## How hard a landing has to be. Any jump will do; walking down a step will not.
const STOMP := 4.4
## The first ring goes after this long, each one after it a little later.
const FUSE := 1.35
const SPREAD := 0.24
const REST := 6.5
## Every rune sleeps through the first moments of a round, so nobody is thrown off by surprise.
const DAWN := 4.5
## For each ring: blow, throw upward in metres a second, and how much of the full wave shows.
const RINGS: Array[Array] = [[9.6, 1.5, 1.0], [7.2, 2.5, 0.8], [0.0, 0.0, 0.3]]

## A rising column shoves harder than any paw. Nobody leaves it faster than this, so they stay in the picture.
const TOP_SPEED := 9.4

var arena: RumbleRise
var map: RumbleMap
## column index -> seconds until it is lit again. 0 is ready.
var runes := {}
## Column index -> [who stomped, where the rune is, ring].
var _waves := {}
## Fighter -> how much longer their climb is held to TOP_SPEED.
var _flying := {}


func _init(of: RumbleRise) -> void:
	arena = of
	map = of.map
	for column in arena.columns:
		if column.is_rune:
			runes[column.index] = 0.0


func reset() -> void:
	_waves.clear()
	_flying.clear()
	for index: int in runes:
		runes[index] = DAWN
		map.lit.erase(index)


func on_landed(fighter: Fighter, speed: float) -> void:
	if speed < STOMP or not arena.running:
		return
	var at := fighter.center() if fighter.is_limp() else fighter.driver.global_position
	# Somebody thrown onto a rune sets it off for the one who threw them.
	var by := fighter
	if fighter.is_limp() and is_instance_valid(fighter.last_hit_by):
		by = fighter.last_hit_by
	stomp(at, by, fighter)


## Returns whether there was a lit rune to set off.
func stomp(at: Vector3, by: Fighter, safe: Fighter = null) -> bool:
	var index := map.column_at(at.x, at.z)
	if not runes.has(index) or runes[index] > 0.0:
		return false
	var column := arena.columns[index]
	if column.state >= RumbleColumn.State.FALLING or at.y > column.height + 1.2 or at.y < column.height - 0.6:
		return false
	runes[index] = REST
	map.lit.erase(index)
	map.forget_ways()
	column.press()
	for other in arena.columns:
		var ring := RumbleMap.away(other.cell, column.cell)
		if ring < 1 or ring > RINGS.size():
			continue
		var after := FUSE + SPREAD * (ring - 1)
		other.ripple(after, RINGS[ring - 1][2])
		if RINGS[ring - 1][0] > 0.0:
			_waves[other.index] = [by, column.position, ring, safe]
			map.pops[other.index] = map.clock + after - RumbleColumn.RISE
	var top := column.position
	arena.look.stomp(top)
	Bus.arena_moment.emit(&"rumble_stomp", top, 0.8)
	return true


func advance(dt: float) -> void:
	for fighter: Fighter in _flying.keys():
		_flying[fighter] -= dt
		if _flying[fighter] <= 0.0:
			_flying.erase(fighter)
			continue
		var over := fighter.velocity().y - TOP_SPEED
		if over > 0.0:
			fighter.push(Vector3.DOWN * over / dt)
	for index: int in runes:
		if runes[index] > 0.0:
			runes[index] -= dt
			if runes[index] <= 0.0 and arena.columns[index].state < RumbleColumn.State.FALLING:
				runes[index] = 0.0
				map.lit[index] = true
				map.forget_ways()
				Bus.arena_moment.emit(&"rune_lit", arena.columns[index].position, 0.15)
		arena.look.set_rune(index, 1.0 - clampf(runes[index] / REST, 0.0, 1.0))


## A column has just shot up: throw everything that was on it.
func throw_from(column: RumbleColumn) -> void:
	map.pops[column.index] = INF
	if not _waves.has(column.index):
		return
	var wave: Array = _waves[column.index]
	_waves.erase(column.index)
	var by: Fighter = wave[0] if is_instance_valid(wave[0]) else null
	var ring: Array = RINGS[wave[2] - 1]
	for fighter in arena.fighters():
		if not _stands_on(fighter, column):
			continue
		# Whoever stomped has no one else to blame.
		var from := null if fighter == by else by
		var out := fighter.center() - (wave[1] as Vector3)
		out.y = 0.0
		out = out.normalized()
		fighter.take_hit(from, &"ripple", ring[0], fighter.center() + Vector3.DOWN * 0.6, (out + Vector3.UP * 0.8).normalized())
		fighter.push(Vector3.UP * float(ring[1]) * Engine.physics_ticks_per_second)
		_flying[fighter] = 0.4
	for prop in arena.props:
		if not prop.is_gone() and map.column_at(prop.global_position.x, prop.global_position.z) == column.index and absf(prop.global_position.y - column.height) < 0.9:
			prop.thrower = by
			prop.sleeping = false
			prop.linear_velocity = (prop.global_position - (wave[1] as Vector3)).normalized() * 3.0 + Vector3.UP * 7.5
	arena.look.burst(column.position, 1.0 if wave[2] == 1 else 0.6)
	if not arena.said_this_tick:
		arena.said_this_tick = true
		Bus.arena_moment.emit(&"heave", wave[1], 1.0 if wave[2] == 1 else 0.6)


## Feet or belly on the column. Jump at the right moment and the wave goes by underneath.
func _stands_on(fighter: Fighter, column: RumbleColumn) -> bool:
	if fighter.state == Fighter.State.OUT:
		return false
	var at := fighter.center()
	if map.column_at(at.x, at.z) != column.index:
		return false
	if fighter.is_limp():
		return at.y - column.height < 0.95
	return fighter.is_grounded()


## Every lit rune: come down on it, and whoever stands on the columns round it flies.
func chances() -> Array[Chance]:
	var out: Array[Chance] = []
	for index: int in map.lit:
		var column := arena.columns[index]
		if column.state >= RumbleColumn.State.SHAKING:
			continue
		var chance := Chance.make(StringName("rune%d" % index), &"stomp", column.position)
		chance.delay = FUSE
		chance.worth = 0.05
		chance.catches = func(at: Vector3, _after: float) -> float:
			var under := map.column_at(at.x, at.z)
			var ring := RumbleMap.away(map.cells[under], column.cell) if under >= 0 else 9
			return 0.8 if ring == 1 else 0.4 if ring == 2 else 0.0
		out.append(chance)
	return out
