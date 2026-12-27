class_name Islander
extends AnimatableBody3D
## A single moving ship. Deck, collision, spawn points, and the two banks
## of deck equipment share the same sections in the shipwright's plan.

const PAPER := "res://adventure/bay/islander.json"
const CANVAS := "res://adventure/bay/canvas.gdshader"
const HEIGHT := .49

var layout: Dictionary
var stern: float
var bow: float
var pumps: Array[Vector3] = []
var guns: Array[Vector3] = []
var obstructions: Array[Vector3] = []
var _stations: Array[Vector3] = []
var _lamps: Array[Node3D] = []
var _aloft: Array[GeometryInstance3D] = []
var _helm: Node3D
var _tiller: Node3D
var _canvas := {}
var _weather := -1.
var _reef := -1.


static func vec(row: Array) -> Vector3:
	return Vector3(row[0],row[1],row[2])


func build(art: Trinkets) -> void:
	name = "Islander"
	sync_to_physics = false
	collision_layer = Layers.WORLD
	collision_mask = 0
	layout = JSON.parse_string(FileAccess.get_file_as_string(PAPER))
	for row in layout.deck:
		_stations.append(vec(row))
	stern = _stations[0].x
	bow = _stations[-1].x
	for row in layout.cannons:
		guns.append(vec(row))
	for row in layout.repairs:
		pumps.append(vec(row))
	_collision()
	art.load_models("res://adventure/bay/islander.glb")
	for group: String in layout.groups:
		var aloft := group in ["upper","rigging","sails","flags"]
		for key: String in layout.groups[group]:
			var at := Vector3.ZERO
			if layout.pivots.has(key):
				at = vec(layout.pivots[key])
			var prop := art.prop(self,key,at,0.,1.,group in ["stern","bow","feet"])
			if aloft:
				_rig(prop,key)
			elif key == "wheel":
				_helm = prop
			elif key == "rudder":
				_tiller = prop
			elif key.begins_with("lantern"):
				_lamps.append(prop)


func _rig(prop: MeshInstance3D, key: String) -> void:
	var kind := 0
	if key in ["mainsail","foresail"]:
		kind = 1
	elif key in ["jib","pennants"]:
		kind = 2
	for i in prop.mesh.get_surface_count():
		var old := prop.mesh.surface_get_material(i) as BaseMaterial3D
		var dye := [kind,old]
		if not _canvas.has(dye):
			var ink := ShaderMaterial.new()
			ink.shader = load(CANVAS)
			ink.set_shader_parameter(&"sail",kind)
			if old:
				ink.set_shader_parameter(&"paint",old.albedo_color)
				ink.set_shader_parameter(&"brass",old.metallic)
				ink.set_shader_parameter(&"gloss",old.roughness)
			_canvas[dye] = ink
		prop.set_surface_override_material(i,_canvas[dye])
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.extra_cull_margin = .55
	_aloft.append(prop)


## The cross-section is stored as (x, half width, height).
func section(x: float) -> Vector3:
	if x < stern:
		return _stations[0]
	for i in range(1,_stations.size()):
		var here := _stations[i]
		if x <= here.x:
			var prev := _stations[i-1]
			return prev.lerp(here,(x-prev.x)/(here.x-prev.x))
	return _stations[-1]


func level(at: Vector3) -> Vector3:
	# Intersect a world vertical with the two sloping stretches underfoot.
	# Two corrections keep the contact at the right x even during a list.
	var local := to_local(at)
	var up := basis.y.y
	for i in 2:
		local += basis.inverse().y * ((section(local.x).z - local.y) / up)
	local.y = section(local.x).z
	return local


func within(p: Vector3, border := 0.) -> bool:
	return (p.x >= stern + border and p.x <= bow - border
			and absf(p.z) <= section(p.x).y - border)


func _collision() -> void:
	for i in range(1,_stations.size()):
		var a := _stations[i-1]
		var b := _stations[i]
		var vertices := PackedVector3Array()
		for place in [a,b]:
			for side: float in [-1.,1.]:
				var lip := Vector3(place.x,place.z,side*place.y)
				vertices.append(lip)
				vertices.append(lip + Vector3.DOWN * 1.1)
		var plank := ConvexPolygonShape3D.new()
		plank.points = vertices
		plank.margin = .006
		var shape := CollisionShape3D.new()
		shape.shape = plank
		add_child(shape)
	_rails()
	for mast in layout.masts:
		var foot := vec(mast.at)
		var radius: float = mast.radius
		Playset.drum(self,foot+Vector3.UP*1.57,radius,3.14)
		obstructions.append(Vector3(foot.x,radius,foot.z))
	var size: Array = layout.helm.half
	var post := vec(layout.helm.at)
	Playset.block(self,post+Vector3.UP*.93,Vector3(2.*size[0],1.86,2.*size[1]))
	obstructions.append(Vector3(post.x,size[1],post.z))


func _rails() -> void:
	var cuts: Array[float] = []
	for station in _stations:
		cuts.append(station.x)
	var gap: float = layout.opening * .5
	for gun in guns:
		if gun.z < 0.:
			cuts.append(gun.x - gap)
			cuts.append(gun.x + gap)
	cuts.sort()
	for i in range(1,cuts.size()):
		var a := section(cuts[i-1])
		var b := section(cuts[i])
		var x := (a.x + b.x) * .5
		if absf(x-guns[0].x) < gap or absf(x-guns[1].x) < gap:
			continue
		for side: float in [-1.,1.]:
			_beam(Vector3(a.x,a.z,side*(a.y-.12)),Vector3(b.x,b.z,side*(b.y-.12)))
	for end in [_stations[0],_stations[-1]]:
		_beam(Vector3(end.x,end.z,end.y-.12),Vector3(end.x,end.z,.12-end.y))


func _beam(a: Vector3, b: Vector3) -> void:
	var x := (b-a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var shape := Playset.block(self,(a+b+Vector3.UP*HEIGHT)*.5,Vector3(a.distance_to(b)+.09,HEIGHT,.205))
	shape.basis = Basis(x,z.cross(x),z)


## The keel averages out short ripples. Push adds a damped heel towards a
## breach, then rebounds. Down and list track the amount of water on board.
func pose(sea: BayWater, down: float, list: float, push: Vector3, reef: float) -> void:
	var t := sea.clock
	var wind := sea.weather
	var roll := (sea.crest(0.,-4.85) - sea.crest(0.,4.85))*.075
	var pitch := (sea.crest(11.,0.) - sea.crest(-11.,0.))*.027
	var wave := .053*sin(1.56*t+.37) + .036*cos(2.57*t)
	position = Vector3(.148*sin(.59*t),wave*(1.+wind*.41)+push.y-down,.132*cos(.784*t))
	rotation = Vector3(roll+list+push.x+.017*sin(1.68*t), .012*sin(.736*t), pitch+push.z+.007*sin(1.37*t))
	_helm.rotation.x = .794*sin(t*.928)+.27*cos(2.04*t)
	_tiller.rotation.y = -.34*_helm.rotation.x
	for i in _lamps.size():
		_lamps[i].rotation = Vector3(-rotation.x + .17*sin(2.63*t+i),0.,.131*cos(1.81*t-.24*i))
	for prop in _aloft:
		prop.set_instance_shader_parameter(&"grow",t)
		if _weather != wind:
			prop.set_instance_shader_parameter(&"warn",wind)
		if _reef != reef:
			prop.set_instance_shader_parameter(&"ring",reef)
	_weather = wind
	_reef = reef
