class_name CastleStorm
extends RefCounted
## Greed gets the kingdoms into trouble. The fountain spills, the bells
## call the final minute and the two castles lose matching pieces together.

const FIRST := 23.0
const BETWEEN := 44.0
const FASTER := 21.0
const TELL := 1.75
const DROP_AT := [5.0, 13.0, 21.0, 30.0, 39.0, 48.0, 56.0]
const SECTIONS := [2, 6, 0, 1, 3, 5, 4]

var mode: CastleMode
var flood: CastleFlood
var next := FIRST
var finale := false
var elapsed := 0.0
var fallen := 0
var _warning := false
var _tracks: Dictionary[Fighter, float] = {}
var _wet: Dictionary[Fighter, bool] = {}


func _init(match_mode: CastleMode) -> void:
	mode = match_mode
	flood = mode.place.look.flood


func reset() -> void:
	next = FIRST
	finale = false
	elapsed = 0.0
	fallen = 0
	_warning = false
	_tracks.clear()
	_wet.clear()
	flood.clear()
	mode.place.look.set_finale(0.0)


func advance(delta: float) -> void:
	if not finale and (mode.game.clock <= 60.0 or mode.golden):
		finale = true
		next = 3.6 if flood.age < 0.0 else maxf(5.0, FASTER - flood.age)
		mode._count("alarms")
		Bus.arena_warning.emit(&"castle_rush", "Last minute! The walls are crumbling!")
		Bus.mode_moment.emit(&"castle_alarm", Vector3(0, 2, 0), 1.0)
	if finale:
		_crumble(delta)
	next -= delta
	if next <= 0.0:
		next = FASTER if finale else BETWEEN
		flood.at_time(0.0, 0.0)
		mode._count("floods")
		Bus.arena_warning.emit(&"flood", "Chocolate flood! The tunnel stays dry")
		Bus.mode_moment.emit(&"choc_rush", Vector3(0, 0.2, 0), 0.9)
	if flood.age < 0.0:
		return
	if flood.age + delta >= CastleFlood.LENGTH:
		flood.clear()
		_wet.clear()
		return
	var before := flood.age
	flood.at_time(before + delta, delta)
	if before < 3.6 and flood.age >= 3.6:
		Bus.mode_moment.emit(&"choc_wave", Vector3(0, 0.2, 0), 0.86)
	if flood.visible:
		_slip(delta)


func _slip(delta: float) -> void:
	for fighter in mode.game.fighters:
		if not fighter.is_grounded():
			continue
		var at := fighter.driver.global_position
		var deep := flood.cover(at)
		if deep <= 0.0:
			_wet.erase(fighter)
			continue
		var braced := fighter.is_guarding()
		fighter.slip(lerpf(1.0, 0.68 if braced else 0.22, deep))
		if not braced:
			fighter.push(Vector3.BACK * 1.45 * deep)
		var time: float = _tracks.get(fighter, 0.0) - delta
		if not _wet.has(fighter):
			_wet[fighter] = true
			mode._count("spills")
			time = 0.0
		if time <= 0.0 and fighter.velocity().length_squared() > 2.0:
			flood.footstep(at)
			mode.place.look.skid(at, fighter.velocity())
			time = 0.17
		_tracks[fighter] = time


func _crumble(delta: float) -> void:
	elapsed += delta
	var heat := smoothstep(0.0, 2.0, elapsed) * (0.3 + 0.7 * smoothstep(0.0, 57.0, elapsed))
	mode.place.look.set_finale(heat)
	if fallen >= SECTIONS.size():
		return
	var due: float = DROP_AT[fallen]
	if elapsed < due - TELL:
		return
	var index: int = SECTIONS[fallen]
	for wall in mode.place.walls:
		var part := wall.sections[index]
		if part.left <= 0.0:
			continue
		if not _warning:
			Bus.mode_moment.emit(&"wafer_rattle", part.global_position, 0.8)
		wall.warn(index, smoothstep(due - TELL, due, elapsed))
		if elapsed >= due:
			wall.hit(index, part.maximum, part.global_position, &"finale")
	_warning = true
	if elapsed >= due:
		fallen += 1
		_warning = false


func music_rate() -> float:
	if not finale:
		return 1.0
	return 1.0 + 0.035 * smoothstep(0.0, 2.0, elapsed) + 0.085 * smoothstep(0.0, 58.0, elapsed)
