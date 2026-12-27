class_name RoyalWish
extends PlushPuppet
## A button-eyed wishing star, with an embroidered front and a royal
## seal on the back. Perfect guards return it to the king's crown.

const DIR := "res://adventure/throne/"
const HOME := .692
const RAISE := .723
const LIFT := 3.86
const HOP := 3.12

var body: MeshInstance3D
var stream: MeshInstance3D
var dial: MeshInstance3D
var live := false
var returned := false
var age := .0
var index := -1
var target := Vector3.ZERO
var first := Vector3.ZERO
var touch := 0.
var start := 0.
var last := Vector3.ZERO
var sender: Fighter
var side := 1.
var face := .0


func build(ribbons: ArrayMesh) -> void:
	sew(DIR+"wish.glb",["wish"])
	body = bones[&"wish"]
	stream = MeshInstance3D.new()
	stream.name = "Streamers"
	stream.mesh = ribbons
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.custom_aabb = AABB(Vector3(-18.,-.46,-18.),Vector3(36.,14.,36.))
	add_child(stream)
	dial = RoyalInsignia.seal(self,RoyalInsignia.Shape.WISH,Vector2.ONE*3.84)
	dial.set_instance_shader_parameter(&"ring",Vector4(RoyalMove.STAR,.0,.0,.0))
	_length(Vector3.ZERO,Vector3.UP,.0,.0,1.)
	rest_star()


static func weave() -> ArrayMesh:
	var cord := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	for lane in range(-1,2):
		for step in 21:
			var i := vertices.size()
			for edge in 2:
				vertices.append(Vector3(2.*edge-1.,.0,lane))
				uvs.append(Vector2(float(edge),.05*step))
			if step<20:
				ids.append_array(PackedInt32Array([i,i+1,i+2,i+1,i+3,i+2]))
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = vertices
	all[Mesh.ARRAY_TEX_UV] = uvs
	all[Mesh.ARRAY_INDEX] = ids
	cord.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,all)
	cord.surface_set_material(0,Clockwork.wash(DIR+"stream.gdshader"))
	return cord


func rest_star() -> void:
	live = false
	age = .0
	returned = false
	sender = null
	index = -1
	body.hide()
	stream.hide()
	dial.hide()


func cast(id: int, origin: Vector3, floor_point: Vector3, flight: float, turn_side: float) -> void:
	rest_star()
	index = id
	live = true
	first = origin
	target = floor_point.slide(Vector3.UP)
	last = target + Vector3.UP*RAISE
	face = atan2(target.x,target.z)
	start = 0.
	touch = flight
	side = turn_side
	dial.position = target + Vector3.UP*(.058+.003*id)
	dial.rotation.y = face
	pose(.0,0)
	body.reset_physics_interpolation()
	stream.reset_physics_interpolation()
	dial.reset_physics_interpolation()


func reflect(who: Fighter, place: Vector3, stone: Vector3) -> void:
	sender = who
	returned = true
	first = place
	last = stone
	start = touch
	touch += HOME
	face = atan2(place.x,place.z)
	side *= -1.
	dial.hide()
	body.reset_physics_interpolation()


func arriving(in_time: float) -> float:
	return touch-in_time if live else INF


static func arc(origin: Vector3, end: Vector3, width: float, height: float, t: float) -> Vector3:
	var diff := end-origin
	var left := Vector3(-diff.z,.0,diff.x+.00001).normalized()
	var share := t*(2.-t)
	var p := origin + diff*Vector3(share,t,share)
	return p+(left*width+Vector3.UP*height)*(4.*t*(1.-t))


func pose(at: float, holes: int, stone := Vector3.INF) -> void:
	if not live:
		return
	age = at
	if returned and stone.is_finite():
		last = stone
	var t := clampf((at-start)/(touch-start),.0,1.)
	var land := clampf((at-touch)/.194,.0,1.)
	var high := HOP if returned else LIFT
	var width := side*(.79 if returned else 1.14)
	var here := arc(first,last,width,high,t)
	var turn_ := side*t*(1.64 if returned else 1.35)
	# Spin around the patch normal. His eyes stay on the player when
	# he pitches upwards to land, even right at the top of the arc.
	var tilt := Vector3(.11-.61*t,face+.143*side*sin(PI*t),turn_ + .42*sin(t*6.9))
	var face_up := Basis.from_euler(tilt,EULER_ORDER_YXZ)
	var scale_by := lerpf(.21,.828,smoothstep(.0,.234,t))*(1.-.995*land*land)
	var press := sin(land*PI)
	var cloth := Vector3(1.+.173*press,1.-.375*press,1.+.243*press)
	here.y += land*.234-.187*press
	body.transform = Transform3D(face_up.scaled_local(cloth*scale_by),here)
	body.show()
	var colour := Color(.127,1.,.674,.251) if returned else Color(1.,.552,.136,.037+.026*cos(t*17.3))
	body.set_instance_shader_parameter(&"glow",colour.lerp(Color.WHITE,land))
	stream.visible = t>.001 and t<1.
	_length(first,last,t,high,width)
	if not returned:
		var shape := Vector4(RoyalMove.STAR,.0,.0,.0)
		RoyalInsignia.stamp(dial,shape,holes,t,land)


func _length(origin: Vector3, end: Vector3, t: float, high: float, width: float) -> void:
	stream.set_instance_shader_parameter(&"ring",Vector4(origin.x,origin.y,origin.z,t))
	stream.set_instance_shader_parameter(&"glow",Vector4(end.x,end.y,end.z,width))
	stream.set_instance_shader_parameter(&"heat",high)
	stream.set_instance_shader_parameter(&"grow",1. if returned else .0)
	stream.set_instance_shader_parameter(&"warn",maxf(.01,touch-start))
