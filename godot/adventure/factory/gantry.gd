class_name Gantry
extends RefCounted
## Fixed ironwork. Two tracks hang from the ceiling. The shuttle runs
## under each pair of rails. Combine all the struts by finish at load.

const PAINT := ["154258","cf6340","f9b44f","352a43","ffdb89"]
const LINES := [Vector3(0.,8.56,9.6),Vector3(0.,9.11,-3.2)]
const END := 16.54

var _parts: Array[SurfaceTool] = []


func build(parent: Node3D, columns: Array[ToyPress]) -> void:
	for i in PAINT.size():
		_parts.append(SurfaceTool.new())
	for col in columns:
		var base := col.position + Vector3.UP*10.
		_bolt(base,.46)
		for side: float in [-1,1]:
			var hinge := base + col.basis.x*(side*1.21)
			_cylinder(2,hinge,hinge+Vector3.UP*.23,.22)
			_cylinder(1,hinge+Vector3.UP*.19,base+Vector3.UP*1.38,.091)
			_cylinder(3,hinge+Vector3.UP*.19,hinge+Vector3.UP*29.,.039)
	for rail: Vector3 in LINES:
		_rail(rail + Vector3.UP*2.)
	for i in PAINT.size():
		var coat := Clockwork.wash("res://adventure/factory/overhead.gdshader")
		coat.set_shader_parameter(&"varnish",Color(PAINT[i]))
		coat.set_shader_parameter(&"metallic",.29 if i in [0,3] else .56)
		coat.set_shader_parameter(&"emission",1.3 if i==4 else .0)
		var metal := Trinkets.mount(parent,_parts[i].commit(),Vector3.ZERO,coat,false)
		metal.name = "Ironwork%d" % i
	_parts.clear()


func _rail(origin: Vector3) -> void:
	for side: float in [-.583,.431]:
		var at := origin + Vector3.BACK*side
		_bar(2,at+Vector3.UP*.033,Vector3(END*2.,.068,.21))
		_bar(0,at+Vector3.UP*.165,Vector3(END*2.,.215,.122))
		_bar(2,at+Vector3.UP*.276,Vector3(END*2.,.064,.219))
		for end in [-END,END]:
			_cylinder(1,at+Vector3.RIGHT*(end-.09)+Vector3.UP*.15,
					at+Vector3.RIGHT*(end+.09)+Vector3.UP*.15,.304)
	for i in range(-4,5):
		var at := origin + Vector3(i*3.98,.303,-.076)
		_bar(0,at+Vector3.UP*.067,Vector3(.34,.14,1.58))
		for side: float in [-.636,.636]:
			var peg := at + Vector3.BACK*side
			_cylinder(2,peg+Vector3.UP*.142,peg+Vector3.DOWN*.23,.115)
			_cylinder(4,peg+Vector3.DOWN*.21,peg+Vector3.DOWN*.304,.084)
		if i%2==0:
			_bolt(at+Vector3.UP*.137,.25)


func _bolt(origin: Vector3, r: float) -> void:
	_cylinder(3,origin,origin+Vector3.UP*30.,r*.35)
	_cylinder(0,origin,origin+Vector3.UP*1.745,r)
	for step in [.09,.25,1.45,1.79]:
		_cylinder(2,origin+Vector3.UP*(step-.07),origin+Vector3.UP*(step+.055),r*1.15)
	_cylinder(1,origin+Vector3.UP*1.73,origin+Vector3.UP*2.07,r*.68)
	for top in [3.11,8.1,12.87]:
		_cylinder(2,origin+Vector3.UP*top,origin+Vector3.UP*(top+.25),r*.52)


func _cylinder(finish: int, a: Vector3, b: Vector3, r: float) -> void:
	var shaft := CylinderMesh.new()
	shaft.height = a.distance_to(b)
	shaft.bottom_radius = r
	shaft.top_radius = r
	shaft.radial_segments = 12
	shaft.rings = 0
	var turn := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	_parts[finish].append_from(shaft,0,Transform3D(turn,(a+b)*.5))


func _bar(finish: int, at: Vector3, size: Vector3) -> void:
	var bar := BoxMesh.new()
	bar.size = size
	_parts[finish].append_from(bar,0,Transform3D(Basis.IDENTITY,at))
