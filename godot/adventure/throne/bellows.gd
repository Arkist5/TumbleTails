class_name RoyalSleeve
extends Node3D
## The king's cuff stays attached to the shoulder. Turn a little along
## the weave while raising a paw, then pay out the coil for a far slam.
##
## Keep the wrist rotation and length on a separate, axis-aligned pivot.
## A shear on the mesh itself would lose its aim in replay interpolation.

const WIRE := "res://adventure/throne/spring.gdshader"
const REACH := 2.69
const TURNS := 11

var side := 1.
var spring: MeshInstance3D
var fabric: MeshInstance3D
var span: Vector3
var across: Basis
var pin: Vector3
var extension := 0.


static func wind() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var normals := PackedVector3Array()
	var faces := PackedInt32Array()
	const N := 8
	const R := TURNS * 18
	for section in R + 1:
		var f := float(section) / R
		for corner in N:
			vertices.append(Vector3(.0,.0,f))
			uv.append(Vector2(f*TAU*TURNS,TAU*corner/N))
			normals.append(Vector3.FORWARD)
			if section==R:
				continue
			var i := section*N + corner
			var j := section*N + (corner+1)%N
			faces.append_array(PackedInt32Array([i,i+N,j,j,i+N,j+N]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = faces
	var coil := ArrayMesh.new()
	coil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	coil.surface_set_material(0,Clockwork.wash(WIRE))
	return coil


func build(arm: MeshInstance3D, sign_: float, coil: ArrayMesh) -> void:
	side = sign_
	fabric = arm
	name = "Sleeve" + arm.name.right(2)
	position = arm.position
	var trunk := arm.get_parent() as Node3D
	trunk.add_child(self)
	span = Vector3(.92*side,-1.59,1.10)
	across = Basis(Quaternion(Vector3.BACK,span.normalized()))
	arm.reparent(self,false)
	arm.transform = Transform3D(across.transposed(),Vector3.ZERO)
	spring = MeshInstance3D.new()
	spring.name = "Spring" + arm.name.right(2)
	trunk.add_child(spring)
	spring.mesh = coil
	spring.custom_aabb = AABB(Vector3(-.76,-.76,-.76),Vector3(20.,5.5,1.52))
	spring.set_instance_shader_parameter(&"glow",Color(1.,1.,1.,.0))
	spring.set_instance_shader_parameter(&"ring",Vector4(1.,.0,.0,.0))
	spring.hide()


## The coordinates of the hand and the lift vector are relative to the
## chest. Aim the seam along the wire tangent where it leaves the cuff.
func stretch(hand: Vector3, up: Vector3, flex: float) -> void:
	var delta := hand - position
	var d := maxf(.05,delta.length())
	var length := minf(REACH,d)
	extension = maxf(d - REACH,.0)
	var lift := smoothstep(.0,2.15,extension) * minf(extension*.318,2.49)
	var point := (delta + up*(lift*3.7)).normalized()
	var swing := Basis(Quaternion(span.normalized(),point))
	basis = (swing*across).scaled_local(Vector3(1.,1.,length/span.length()))
	var stretch_by := 1.-smoothstep(.0,1.36,extension)
	var bend := Vector3(side*.184,-.047,-.253) * (flex*stretch_by)
	fabric.set_instance_shader_parameter(&"ring",Vector4(bend.x,bend.y,bend.z,side))
	pin = position + point*length
	spring.visible = extension>.19
	if not spring.visible:
		return
	var start := pin - point*.294
	var axis := hand - start
	var x := axis.normalized()
	var z := x.cross(up)
	var height := lift*z.length()
	if z.length_squared()<.00001:
		z = x.cross(Vector3.RIGHT)
	z = z.normalized()
	spring.transform = Transform3D(Basis(x,z.cross(x),z),start)
	spring.set_instance_shader_parameter(&"ring",Vector4(axis.length(),.0,.0,height))
