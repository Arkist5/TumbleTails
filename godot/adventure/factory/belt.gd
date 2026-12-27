class_name ToyBelt
extends Node3D
## The two stationary footboards are safe places to stand. The spinning
## rollers, moving tread and real ground all share one distance counter.

var owner_press := 0
var target := 0.0
var speed := 0.0
var heat := 0.0
var distance := 0.0
var tangent := Vector3.RIGHT
var roller_size := 0.8
var bed := StaticBody3D.new()
var chain: MeshInstance3D
var rollers: Array[MeshInstance3D] = []


func build(art: Trinkets, diagram: Dictionary, station: int, pace: float, at: Vector3,
		turn: float, rise: float, wide: bool, surface: ShaderMaterial) -> void:
	owner_press = station
	name = "Conveyor"
	var id := "belt_long" if wide else "belt_short"
	var spec: Dictionary = diagram.belt[id]
	var span: float = spec.length_m
	var length := Vector2(span, rise).length()
	transform = Transform3D(Basis(Vector3.UP,turn) * Basis(Vector3.BACK,atan2(rise,span)), at)
	tangent = basis.x
	target = pace
	roller_size = spec.roller_m
	var machine := Playset.root(self,Vector3.ZERO,"Machine")
	machine.scale.x = length / span
	art.prop(machine,id)
	chain = art.prop(machine,id + "_tread")
	chain.material_override = surface
	chain.extra_cull_margin = .12
	for axle: String in spec.rollers:
		var p: Array = diagram.origins[axle]
		rollers.append(art.prop(machine,axle,Vector3(p[0],p[1],p[2])))
	bed.collision_layer = Layers.WORLD
	bed.collision_mask = 0
	add_child(bed)
	var half: float = spec.half_width_m
	Playset.block(bed, Vector3.DOWN * .43, Vector3(length,.86,2. * half))
	var ledge := StaticBody3D.new()
	ledge.collision_layer = Layers.WORLD
	ledge.collision_mask = 0
	add_child(ledge)
	for sign_z in [-1,1]:
		var rail := Vector3(0.,-.43,sign_z * (half + 3.2) * .5)
		Playset.block(ledge,rail,Vector3(length,.86,3.2-half))
	reset()


func reset() -> void:
	distance = 0.
	speed = 0.
	heat = 0.
	pose()


func advance(dt: float, run: bool, factor := 1.0, flare := 0., rush := 0.) -> void:
	var desired := lerpf(target * factor, 6.64 if factor > 1. else 5.98, rush) if run else 0.
	# The brake has to stop even a red-hot drive in under a second.
	var rate := 8.32
	if run:
		rate = 9.16 if rush > .0 else 5.42 if speed > desired else 3.15
	speed = move_toward(speed,desired,dt*rate)
	if speed == 0. and bed.constant_linear_velocity == Vector3.ZERO and heat == .0:
		return
	heat = maxf(flare if run else 0., .76*smoothstep(target*factor,6.3,speed))
	distance += speed * dt
	pose()


func pose() -> void:
	bed.constant_linear_velocity = tangent * speed
	var travel := distance / chain.get_parent_node_3d().scale.x
	chain.set_instance_shader_parameter(&"grow",travel)
	chain.set_instance_shader_parameter(&"heat",heat)
	for roller in rollers:
		roller.rotation.z = -travel / roller_size
