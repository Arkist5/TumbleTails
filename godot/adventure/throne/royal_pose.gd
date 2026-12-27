class_name RoyalPose
## One drawing of the king. Offsets and intentions live here so a pose
## can be reproduced from the chapter clock, including a frozen windup.
## All angles except yaw and gaze are in degrees.

var time := .0
var yaw := .0
var gaze := Vector3(.0,1.,8.)
var turn := .0
var pace := .0
var step := .0
var tall := 1.
var lift := .0
var chest := Vector3.ZERO
var weight := Vector3.ZERO
var nod := Vector3.ZERO
var glower := .0
var tease := .0
var smile := .0
var mouth := .0
var close := .0
var flinch := .0
var astonished := .0
var bounce := .0
var pant := .0
var salute := .0
var bow := .0
var open := .0
var hit := .0
var dazed := .0
var flash := .0
var dazzle := .0
var loosen := .0
var tumble := Vector3.ZERO
var crown_position := Vector3.ZERO
var crown_angles := Vector3.ZERO
var crown_size := 1.
var paws: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var roll: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var plant := Vector2.ZERO
var squash := Vector2.ZERO


func _init(at := .0, bearing := .0, target := Vector3(.0,.96,10.)) -> void:
	time = at
	yaw = bearing
	gaze = target


func paw(side: float, to: Vector3, tilt: Vector3, amount := 1., pressure := .0) -> void:
	var index := 0 if side > .0 else 1
	paws[index] = to
	roll[index] = tilt
	plant[index] = clampf(amount,.0,1.)
	squash[index] = clampf(pressure,.0,1.)


func both(distance: float, height: float, reach: float, angles: Vector3, amount: float, pressure := .0) -> void:
	for side: float in [1.,-1.]:
		paw(side,Vector3(side*distance,height,reach),Vector3(angles.x,angles.y*side,angles.z*side),amount,pressure)


func view(there: Vector3) -> Vector3:
	return there.rotated(Vector3.UP,-yaw)


static func tip(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * (PI/180.),EULER_ORDER_ZYX)
