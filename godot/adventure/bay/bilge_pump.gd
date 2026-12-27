class_name BilgePump
extends DeckStation
## A warning counts down on the boards. Once the gasket tears the spray
## comes through the actual nozzle. A second pair of paws can finish a job
## left half done when the first worker got knocked over.

const SPRAY := "res://adventure/bay/leak.gdshader"

var broken := false
var work := 0.
var rescue := .0
var danger: BayAttack
var wheel: MeshInstance3D
var piston: MeshInstance3D
var _flow: MultiMeshInstance3D
var _tick := 0.
var _turn := 0.
var _floor := 0.
var _warning := -1.


func build(art: Trinkets, slot: int, at: Vector3) -> void:
	name = "Bilge%d" % slot
	install(slot,at,1.93)
	target.size_disc(.53,.96,Vector3(0.,.48,.0))
	art.prop(self,&"pump")
	wheel = art.prop(self,&"pump_wheel",Vector3(.0,.537,-.366))
	piston = art.prop(self,&"pump_plunger",Vector3(.0,.838,.036))
	light_on(piston,"pump beacon")
	_nozzle()
	reset()


func _nozzle() -> void:
	var drop := SphereMesh.new()
	drop.radius = 1.
	drop.height = 2.
	drop.radial_segments = 8
	drop.rings = 4
	var stream := ShaderMaterial.new()
	stream.shader = load(SPRAY)
	drop.material = stream
	var spout := MultiMesh.new()
	spout.transform_format = MultiMesh.TRANSFORM_3D
	spout.use_custom_data = true
	spout.mesh = drop
	spout.instance_count = 42
	var dice := RandomNumberGenerator.new()
	dice.seed = 4321 + id
	for i in spout.instance_count:
		spout.set_instance_transform(i,Transform3D.IDENTITY)
		spout.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
	_flow = MultiMeshInstance3D.new()
	_flow.multimesh = spout
	_flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flow.custom_aabb = AABB(Vector3(-1.4,-1.,-2.7),Vector3(2.8,3.43,2.82))
	_flow.name = "BurstSeal"
	add_child(_flow)
	_flow.set_instance_shader_parameter(&"heat",.0)
	_flow.set_instance_shader_parameter(&"grow",.0)
	_flow.set_instance_shader_parameter(&"warn",.0)


func reset() -> void:
	broken = false
	work = 0.
	rescue = .0
	_tick = 0.
	_turn = 0.
	_floor = 0.
	danger = null
	mark(Sign.NONE)
	light(Lamp.TEAL,.21)
	_flow.visible = false
	wheel.rotation.z = .0
	piston.position.y = .838


func leak() -> void:
	broken = true
	work = 0.
	rescue = .0
	_flow.visible = true
	_flow.set_instance_shader_parameter(&"heat",.0)


func patch(part: float) -> bool:
	if not broken:
		return false
	work = minf(1.,work+part)
	_flow.set_instance_shader_parameter(&"heat",work)
	if work < .9999:
		return false
	broken = false
	work = 0.
	mark(Sign.NONE)
	_flow.visible = false
	rescue = 1.04
	return true


func advance(dt: float, storm: float) -> void:
	_tick += dt
	rescue = maxf(.0,rescue-dt)
	if danger and not danger.incoming():
		danger = null
	var strain := 1.-danger.due / danger.span if danger else 0.
	if danger:
		mark(Sign.SHARK if danger.jaws else Sign.SHELL,strain,_tick)
		light(Lamp.GOLD,.73+.38*sin(_tick*9.52))
	elif broken:
		mark(Sign.SEAL,work,_tick)
		light(Lamp.RED,.88+.48*sin(_tick*7.62))
	else:
		mark(Sign.NONE)
		light(Lamp.TEAL,.21+rescue*1.46)
	if broken:
		_flow.set_instance_shader_parameter(&"grow",_tick)
		if _warning != storm:
			_flow.set_instance_shader_parameter(&"warn",storm)
			_warning = storm
		_turn = move_toward(_turn,work*TAU*1.96,12.6*dt)
		_floor = .047*sin(3.72*_tick)+.058
	elif rescue > 0.:
		_turn += dt*rescue*6.19
		_floor = .043*rescue
	else:
		_floor = .0
	var wobble := .106*strain*sin(_tick*16.3)
	wheel.rotation.z = _turn+wobble
	piston.position.y = .838 + clampf(.5*_floor+.079*absf(sin(_turn)),.0,.14)
