class_name RoyalLens
## The king is seven metres tall and often within a metre of a player.
## Keep the tell above the controls. Hands off the right stick, orbit
## around the fixed spool. Move in a little for the open heart.

const CURTAIN := 46.5
var low := .0
var lean := .0
var away := .0
var _shift := Vector3.ZERO
var _tumble := .0


func reset() -> void:
	low = .0
	lean = .0
	away = .0
	_shift = Vector3.ZERO
	_tumble = .0


func step(stage: RoyalCourt, hero: Fighter, delta: float) -> void:
	var dir := stage.king.basis.z
	var across := Vector3.UP.cross(dir)
	var here := hero.driver.global_position.slide(Vector3.UP)
	var side := here.dot(across)
	var aim := clampf(-side*2.14,-1.,1.) * .67
	# See between a head and the stone when punching head-on.
	if absf(side)<.28:
		aim = (.54 if hero.seat==0 else -.54) if absf(lean)<.012 else signf(lean)*.54
	# The other partner can be a whole court from the jewel. Turn toward
	# the landing spot on the approach, then ease aside in the last steps.
	var line := here-dir*RoyalMove.STONE
	var turn := atan2(side*RoyalMove.STONE,maxf(1.,here.dot(line)))
	var distance := smoothstep(1.87,4.51,line.length())
	away = lerpf(away,distance,1.-exp(-delta*6.3))
	aim = lerpf(aim,clampf(turn,-.805,.805),distance)
	low = move_toward(low,stage.dip,delta*(2.127 if low>stage.dip else 1.51))
	lean = lerpf(lean,aim,1.-exp(-delta*4.14))


func heading(hero: Fighter, angle: float, strength: float, delta: float) -> float:
	if strength<.01:
		return angle
	var here := hero.center()
	var offset := atan2(here.x,here.z)+lean*smoothstep(.0,1.,low)
	var rate := minf(2.041,.64+strength*.194)
	var catch_up := 1.-exp(-delta*(2.32+.696*strength))
	var yaw := angle_difference(angle,offset)*catch_up
	return angle+clampf(yaw,-rate*delta,rate*delta)


func elevation(preference: float) -> float:
	return deg_to_rad(maxf(4.,preference-6.86+(27.41-10.74*away)*smoothstep(.0,1.,low)))


func arm(distance: float) -> float:
	return maxf(7.04,distance+1.27-(1.438-1.746*away)*smoothstep(.0,1.,low))


func extra(welcome: float, manual: float, boom: float) -> float:
	var leave := 1.-smoothstep(.07,.47,absf(manual))
	# A checkpoint returns the player above the deck. Retain the upper
	# margin so the crown stays visible during that short descent.
	var follow := 1.-.128*smoothstep(.0,.94,welcome)
	var amount := lerpf(2.068,.338,smoothstep(.0,1.,low))
	return amount*leave*follow*minf(1.,boom/9.8)


## Allow a little sideways travel while the orbit catches up. Keep both
## the runner and the jewel inside a narrow split. Release on manual aim.
func compose(eye: Vector3, view: Basis, lens: float, aspect: float, king: KingBobbin,
		hero: Fighter, auto: bool, delta: float) -> Vector3:
	var want := Vector3.ZERO
	if auto and hero.center().y>.0:
		var rim := king.heart()+Vector3.UP*.612*(1.-low)
		var both := PackedVector3Array([hero.center(),rim])
		var fit := Framing.contain(eye,both,view,lens,aspect,1.27,Vector3(.133,.28,.16))
		want = (fit-eye).limit_length(3.48)
	var rate := 13.6 if want.length_squared()>_shift.length_squared() else 7.4
	_shift = _shift.move_toward(_shift.lerp(want,1.-exp(-delta*rate)),12.67*delta)
	# Once someone slips through a hole the crown's headroom can
	# push the last metre of their tumble below the picture. Ease
	# back along the boom, staying above the rim of the gift box.
	# Unwind gradually during the trip to the next safe patch.
	var drop := smoothstep(.231,3.71,-hero.center().y) if auto else .0
	_tumble = move_toward(_tumble,drop,(3.84 if drop>_tumble else 1.91)*delta)
	var out := (view.z*2.319-view.y*1.084)*smoothstep(.0,1.,_tumble)
	return eye+_shift+out


## First catch the wind-up of the crown, then the second, much smaller
## bounce when it lands. See the hero at the start and the face at the end.
static func finish(t: float, yaw: float) -> Transform3D:
	var focus := smoothstep(.07,.996,t)
	var settle := smoothstep(1.28,2.62,t)
	var bow := smoothstep(1.66,2.16,t)
	var a := Vector3(7.1,3.37,12.3)
	var b := Vector3(4.02,3.977,13.52)
	var c := Vector3(1.37,1.52,4.896)
	var eye := a.lerp(b,focus).lerp(c,settle)
	eye.x += 1.548*sin(PI*settle)
	var aim := Vector3(.0,2.19,2.619).lerp(Vector3(.0,4.68,1.683),focus)
	aim = aim.lerp(Vector3(.0,1.302,.0),.6*settle+.4*bow)
	var shake := maxf(.0,t-2.188)
	aim.y -= .084*sin(shake*23.)*exp(-shake*8.3)
	return Transform3D(Basis(Vector3.UP,yaw),Vector3.ZERO) * Transform3D(Basis.IDENTITY,eye).looking_at(aim)
