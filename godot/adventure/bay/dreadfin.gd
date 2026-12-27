class_name Dreadfin
extends Node3D
## A black-hulled corsair alongside the Islander. Each port in her
## broadside has a real muzzle position, even as the hull tacks and heels.

const DECK := 28.63
const PORT := .413
const OUTLET := 5.046
const GUNS := [-7.6,-3.8,.0,3.8,7.6]

var side := -1
var heel := 0.
var bearing := .0
var away := false
var _size := 1.
var _run := 0.
var _back := 0.
var _sail: MeshInstance3D
var _ship: MeshInstance3D
var _wake: MeshInstance3D
var _silk: ShaderMaterial
var _stun := 0.
var _weather := -1.


func build(art: Trinkets, sea: BayWater, direction: int) -> void:
	side = direction
	name = "Dreadfin" if side < 0 else "Blackthorn"
	_size = .864 if side < 0 else .736
	scale = Vector3.ONE*_size
	_ship = art.prop(self,&"enemy",Vector3.ZERO,.0,1.,false)
	art.prop(self,&"enemy_lights",Vector3.ZERO,.0,1.,false)
	_sail = art.prop(self,&"enemy_sails",Vector3.ZERO,.0,1.,false)
	_sail.extra_cull_margin = .67
	var old := _sail.mesh.surface_get_material(0) as BaseMaterial3D
	_silk = ShaderMaterial.new()
	_silk.shader = load(Islander.CANVAS)
	_silk.set_shader_parameter(&"sail",1)
	_silk.set_shader_parameter(&"paint",old.albedo_color)
	_silk.set_shader_parameter(&"rival",side>0)
	_silk.set_shader_parameter(&"gloss",old.roughness)
	_sail.set_surface_override_material(0,_silk)
	for piece: MeshInstance3D in find_children("*","MeshInstance3D",false,false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake = sea.wake(name + "Slipstream",2)
	_wake.scale = Vector3(_size,1.,_size)
	reset(sea)


func reset(sea: BayWater) -> void:
	_back = 0.
	heel = 0.
	_stun = 0.
	_run = 0.
	away = false
	_ship.set_instance_shader_parameter(&"glow",Color(1.,1.,1.,0.))
	sail(sea,.0)
	reset_physics_interpolation()


func sail(sea: BayWater, dt: float) -> void:
	var t := sea.clock
	var breeze := sea.weather
	heel += _back * dt
	_back -= (31.4*heel+4.26*_back)*dt
	var a := t*.326 + side*1.415
	if away:
		_run = minf(2.7,_run+dt)
	var x := (5.12*sin(a) - side*1.71) * (1.-_run*.366) - side*pow(_run,2.)*1.07
	var z := side*(DECK+1.31*cos(.241*t+side) + .37*sin(a))
	position = Vector3(x,.104*sin(1.51*t+side)+sea.crest(x,z)-BayWater.SEA*_size,z)
	bearing = .076*sin(.573*t+1.73*side) + (PI if side > 0 else 0.)
	rotation = Vector3(.039*sin(t*1.776+.55*side)+heel,bearing,.0173*cos(t*1.261+side))
	_wake.rotation.y = bearing
	_wake.position = Vector3(x,BayWater.SEA,z)
	_sail.set_instance_shader_parameter(&"grow",t+side)
	if _weather != breeze:
		_weather = breeze
		_sail.set_instance_shader_parameter(&"warn",breeze)
	_sail.set_instance_shader_parameter(&"ring",smoothstep(.83,1.91,t))
	if _stun > 0.:
		_stun = maxf(.0,_stun-dt)
		_ship.set_instance_shader_parameter(&"glow",Color(1.,.875+.125*(1.-_stun*4.),.74+.26*(1.-_stun*4.),_stun*1.46))


## +Z faces the Islander on both ships.
func tube(x: float) -> int:
	var local := to_local(Vector3(x,0.,0.))
	return clampi(roundi(local.x/3.8)+2,0,4)


func gun(id: int) -> Vector3:
	return to_global(Vector3(GUNS[id],PORT,OUTLET))


func kick() -> void:
	_back += .19


func struck() -> void:
	_stun = .25
	_back -= .413
