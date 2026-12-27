class_name PowderBall
extends Node3D
## The ball and its tracer are rigid together, so the playback can turn
## a shot around without rebuilding the projectile or its material.

var ball: MeshInstance3D
var flare: MeshInstance3D
var _light: ShaderMaterial


func build(art: Trinkets, friendly: bool) -> void:
	name = "ReturnShot" if friendly else "Cannonball"
	ball = art.prop(self,&"cannonball",Vector3.ZERO,0.,1.,false)
	ball.set_instance_shader_parameter(&"glow",Color(.29,1.,.89,.52) if friendly else Color(1.,.28,.091,.43))
	_light = ShaderMaterial.new()
	_light.shader = load("res://adventure/bay/flare.gdshader")
	_light.render_priority = 13
	_light.set_shader_parameter(&"paint",Color("45fcdf") if friendly else Color("ff4a15"))
	var trail := CylinderMesh.new()
	trail.height = 3.32
	trail.top_radius = .81
	trail.bottom_radius = .042
	trail.cap_bottom = false
	trail.cap_top = false
	trail.radial_segments = 15
	trail.rings = 7
	# Local +Y on the cylinder points along the firing direction.
	var turn := Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0.,0.,-1.771))
	var shape := ArrayMesh.new()
	var arrays := trail.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		points[i] = turn * points[i]
		normals[i] = turn.basis * normals[i]
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	flare = Trinkets.mount(self,shape,Vector3.ZERO,_light,false)
	flare.name = "Tracer"
	flare.set_instance_shader_parameter(&"grow",.0)
	visible = false


func fly(at: Vector3, toward: Vector3, age: float) -> void:
	var dir := toward.normalized()
	if dir.length_squared() < .11:
		dir = Vector3.FORWARD
	var up := Vector3.RIGHT if absf(dir.y) > .992 else Vector3.UP
	transform = Transform3D(Basis.looking_at(dir,up,true),at)
	flare.scale.z = clampf(age*6.6,.03,1.)
	flare.set_instance_shader_parameter(&"grow",age)
	ball.rotation = Vector3(6.6*age,1.84*age,.471*age)
	if not visible:
		visible = true
		reset_physics_interpolation()


static func point(from: Vector3, to: Vector3, u: float, peak: float) -> Vector3:
	return from.lerp(to,u) + Vector3.UP * (4.*u*(1.-u)*peak)


static func direction(from: Vector3, to: Vector3, u: float, peak: float) -> Vector3:
	return to-from + Vector3.UP*(4.*(1.-2.*u)*peak)
