class_name BayAttack
extends RefCounted
## Both a boarding shark and a shot from the Dreadfin give the crew a
## window to man a gun. A reservation lasts only until its shot arrives.

signal impact(attack: BayAttack)

var ship: Islander
var sea: BayWater
var side := 1
var pump := -1
var jaws := false
var span := 0.
var due := INF
var reserved := false
var clock := 0.


func incoming() -> bool:
	return is_finite(due)


func available() -> bool:
	return not incoming()


func order(station: int, seconds: float) -> void:
	assert(available() and (station < 3) == (side == -1))
	pump = station
	span = seconds
	due = seconds
	reserved = false


func at_risk() -> Vector3:
	return ship.to_global(ship.pumps[pump])


func spray_point() -> Vector3:
	return ship.to_global(ship.pumps[pump]+Vector3(0.,.74,-.83*side))


func predict(_seconds: float) -> Vector3:
	return at_risk()


func _strike() -> void:
	due = INF
	reserved = false
	impact.emit(self)


func repel() -> void:
	due = INF
	reserved = false


func advance(_dt: float) -> void:
	pass


func reset() -> void:
	pump = -1
	due = INF
	span = 0.
	clock = 0.
	reserved = false
