class_name Chomper
extends PlushPuppet
## A pirate with a missing incisor. Lead with the bead eyes, bank with
## the pectoral fins, then follow through with the bandana and tail.

const PILE := ["body","jaw","fin_L","fin_R","dorsal","tail"]
const RED := Color.WHITE
const MINT := Color("37e7de")

var wake: MeshInstance3D
var mouth := 0.
var blink := 0.
var glare := .0
var rush := 0.
var watch := Vector2.ZERO
var _tint := Color(1.,1.,1.,0.)
var eyes: Array[Array] = []


func build(sea: BayWater, other := false) -> void:
	name = "Molar" if other else "Chomper"
	# A dry, toy-sized guest in the epilogue.
	if sea:
		wake = sea.wake(name+"Foam")
	sew("res://adventure/bay/chomper.glb",PILE,true,MINT if other else RED)
	for suffix in ["_L","_R"]:
		var set: Array[StringName] = []
		for pivot in ["eye","lid","lower","brow","fin"]:
			set.append(StringName(pivot + suffix))
		eyes.append(set)


func pose(at: Vector3, yaw: float, pitch: float, bank: float, stroke: float, flash := 0.) -> void:
	position = at
	if wake:
		wake.position = Vector3(at.x,BayWater.SEA,at.z)
		wake.rotation.y = yaw
		var in_water := smoothstep(-1.76,-.75,at.y-BayWater.SEA) * (1.-smoothstep(.34,1.94,at.y-BayWater.SEA))
		wake.set_instance_shader_parameter(&"heat",in_water*(.69+.52*rush))
	var beat := sin(stroke)
	var swim := lerpf(.053,.10,rush)
	var curl := lerpf(.23,.302,rush)*beat
	var rock := bank+.031*cos(stroke-.22)
	basis = Basis(Vector3.UP,yaw + swim*sin(stroke-1.98)) * Basis(Vector3.BACK,rock) * Basis(Vector3.RIGHT,pitch)
	bones[&"body"].set_instance_shader_parameter(&"heat",curl)
	bones[&"tail"].position = rest[&"tail"].origin + Vector3.RIGHT * curl
	bones[&"tail"].rotation.y = -.48 * sin(stroke-.44)
	bones[&"dorsal"].rotation = Vector3(0.,.061*sin(stroke-.21),clampf(-.27*bank,-.13,.13)+.078*beat)
	bones[&"jaw"].rotation.x = clampf(mouth,-.035,.738)
	bones[&"tongue"].rotation.x = clampf(.08*sin(stroke+.2)-mouth*.33,-.27,.09)
	for i in 2:
		var keys := eyes[i]
		var side := 1. if i == 0 else -1.
		var squint := clampf(blink,0.,1.)
		turn(keys[0],Basis(Vector3.UP,watch.x) * Basis(Vector3.RIGHT,-watch.y))
		turn(keys[1],Basis(Vector3.RIGHT,.733*squint))
		turn(keys[2],Basis(Vector3.RIGHT,-1.326*squint))
		turn(keys[3],Basis(Vector3.BACK,side*lerpf(-.18,.286,glare)))
		var flap := -.044+(.174+.168*rush)*cos(.5*stroke-.531+side*.21) - side*rock*.31
		var sweep := -.016 + rush*.361 + .085*sin(stroke-.6)
		turn(keys[4],Basis(Vector3.UP,sweep*side)*Basis(Vector3.BACK,side*clampf(flap,-.28,.44)))
	var colour := Color(1.,.87,.63,clampf(flash,0.,.684))
	if _tint != colour:
		tint(colour)
		_tint = colour


func snout() -> Vector3:
	return to_global(Vector3(0.,.092,1.775))


## Pose him swimming through ordinary chop, without a visible target yet.
func cruise(sea: BayWater, at: Vector2, bearing: float, t: float, high := .0) -> void:
	var x := at.x
	var z := at.y
	var wobble := .08*sin(t*2.617)
	mouth = .061+wobble*.48+high*.201
	blink = 1.-smoothstep(.028,.101,absf(fposmod(t+1.3,3.72)-1.61))
	glare = .174+.115*sin(t*2.07)
	rush = .13 + .077*sin(1.88*t)
	watch = Vector2(.17*cos(t*1.264),.176+.048*sin(2.*t))
	var up := sea.crest(x,z)-.94+.241*sin(.89*t+.79)+wobble*.41+high*1.13
	pose(Vector3(x,up,z),bearing,-.089*cos(t*1.83)-.48*high,.119*sin(t*1.7),5.48*t)
