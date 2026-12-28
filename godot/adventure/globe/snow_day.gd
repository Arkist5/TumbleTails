class_name SnowDay
extends Node3D
## He only wanted somebody to play with. Flurry pops up beside the winners,
## waves both paws and bounces along with them.

const SIZE := .54
const HELLO := .55

var flurry := Flurry.new()
var _clock := .0
var _glad := FlurryMove.new(FlurryMove.Kind.SURRENDER,2,false,Vector3.ZERO,Vector3.BACK,.0)


func _init() -> void:
	name = "SnowDay"
	scale = Vector3.ONE*SIZE


func _ready() -> void:
	add_child(flurry)
	flurry.build()
	step(.0)


func step(dt: float) -> void:
	_clock += dt
	var t := maxf(.0,_clock-HELLO)
	var up := smoothstep(.0,.42,t)
	# One hop out of the hill, a wobble, then a slow, happy wave.
	var hop := sin(PI*clampf(t/.62,.0,1.))*1.5
	var p := _glad.picture(_glad.length,_clock)
	var beat := absf(sin(_clock*3.1))
	p.at = Vector3(.0,-8.5*(1.-up)+hop+.16*beat,.0)
	p.squash = -.10*sin(PI*clampf(t/.62,.0,1.))+.12*exp(-5.*maxf(.0,t-.6))*cos((t-.6)*15.)*float(t>.6)+.05*(1.-beat)
	p.roll = 4.*sin(_clock*3.1)
	p.nod = -7.+3.*sin(_clock*1.7)
	p.look = 9.*sin(_clock*.83)
	p.left = Vector3(.4,3.1+.45*sin(_clock*6.2),.0)
	p.right = Vector3(-.4,3.1+.45*sin(_clock*6.2+1.7),.0)
	p.jaw = 33.+6.*sin(_clock*4.)
	p.lids = .12+.8*float(fmod(_clock,3.7)<.13)
	p.brow = -2.1
	flurry.dress(p)
