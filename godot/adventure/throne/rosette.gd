class_name RosetteDeck
extends Node3D
## A solid spool under the king and 24 working drawers around it. The
## spokes are shared by the mesh, the floor, the warning lights and the
## crew's route home. Index zero points towards the hero camera, +Z.

signal cracking(id: int)
signal released(id: int, at: Vector3, out: Vector3)

const DIR := "res://adventure/throne/"
const HUB := 4.20
const BAND := 9.80
const LIP := 15.75
const BLOCK := 2.16
const MID := 8
const OUTER := 16
const ALL := MID + OUTER
const ROAD := 3.42
const STAY := .48
const GRAVITY := 19.67
const NAP := "res://animals/fur/strands.png"

enum Condition { SAFE, MARKED, DROPPING, LOST }


class Drawer extends AnimatableBody3D:
	var id: int
	var state := Condition.SAFE
	var rest := Transform3D.IDENTITY
	var piece: MeshInstance3D
	var out: Vector3
	var tilt: Vector3
	var roll := 0.
	var clock := .0
	var length := 0.
	var flash := .0

	func install(index: int, node: MeshInstance3D, material: Material) -> void:
		id = index
		piece = node
		rest = piece.transform
		piece.transform = Transform3D.IDENTITY
		out = rest.origin.slide(Vector3.UP).normalized()
		tilt = Vector3.UP.cross(out)
		roll = .18 * ((index*19+2)%3-1)
		sync_to_physics = false
		collision_mask = 0
		name = piece.name
		piece.name = "Fabric"
		piece.material_override = material
		var pole := Vector4(rest.origin.x,rest.origin.z,out.x,out.z)
		piece.set_instance_shader_parameter(&"ring",pole)
		add_child(piece)
		var inner := index < MID
		var span := TAU / (MID if inner else OUTER)
		var n := 8 if inner else 4
		var a := HUB if inner else BAND
		var b := BAND if inner else LIP
		# Convex strips follow the circular edge. A single chord under a
		# whole 45 degree drawer would support feet out over empty air.
		var step := span / n
		var d := out.rotated(Vector3.UP,-span*.5)
		for i in n:
			var e := d.rotated(Vector3.UP,step)
			var vertices := PackedVector3Array()
			for point: Vector3 in [d*a,e*a,e*b,d*b]:
				vertices.append(point - rest.origin)
				vertices.append(point - rest.origin - Vector3.UP*.97)
			var slab := ConvexPolygonShape3D.new()
			slab.margin = .002
			slab.points = vertices
			var collider := CollisionShape3D.new()
			collider.shape = slab
			add_child(collider)
			d = e
		restore()

	func restore() -> void:
		state = Condition.SAFE
		transform = rest
		collision_layer = Layers.WORLD
		show()
		clock = .0
		length = .0
		flash = .0
		piece.set_instance_shader_parameter(&"warn",.0)
		piece.set_instance_shader_parameter(&"grow",.0)
		piece.set_instance_shader_parameter(&"heat",.0)
		reset_physics_interpolation()

	func available(ahead := .0) -> bool:
		return state == Condition.SAFE or state == Condition.MARKED and clock + ahead < length

	func highlight(amount: float) -> void:
		if flash != amount:
			flash = amount
			piece.set_instance_shader_parameter(&"heat",amount)

	func mark(delay: float) -> void:
		highlight(.0)
		state = Condition.MARKED
		clock = .0
		length = maxf(delay,.001)
		piece.set_instance_shader_parameter(&"warn",.007)

	func step(dt: float) -> bool:
		var dropped := false
		clock += dt
		if state == Condition.MARKED:
			var t := clampf(clock/length,0.,1.)
			piece.set_instance_shader_parameter(&"warn",t)
			position.y = t * (.013*sin(clock*31.+id) + .02*sin(clock*49.))
			if t >= 1.:
				state = Condition.DROPPING
				clock -= length
				dropped = true
		if state == Condition.DROPPING:
			var d := .5 * GRAVITY * clock * clock
			var angle := minf(1.9, .024*d*d)
			basis = Basis(tilt,angle) * Basis(out,roll*angle)
			position = rest.origin + out * (3.2*angle) - Vector3.UP*d
			if d>.13 and collision_layer:
				collision_layer = 0
			piece.set_instance_shader_parameter(&"warn",1.-smoothstep(.02,.75,clock))
			if d>=52.:
				hide()
				state = Condition.LOST
		return dropped


var hub: MeshInstance3D
var drawers: Array[Drawer] = []
var cracks := 0
var gone := 0
var holes := 0
var lane := -1
var _active: Array[Drawer] = []
var _trim: ShaderMaterial


func build() -> void:
	var scene := (load(DIR+"rosette.glb") as PackedScene).instantiate()
	_trim = Clockwork.wash(DIR+"court.gdshader")
	_trim.set_shader_parameter(&"strands",load(NAP))
	hub = scene.get_node("hub")
	hub.owner = null
	scene.remove_child(hub)
	hub.material_override = _trim
	add_child(hub)
	var foot := StaticBody3D.new()
	foot.collision_mask = 0
	foot.collision_layer = Layers.WORLD
	foot.name = "Spool"
	add_child(foot)
	Playset.drum(foot,Vector3.DOWN*.68,HUB,1.36)
	for id in ALL:
		var tag := "middle_%d"%id if id < MID else "outer_%d"%(id-MID)
		var art: MeshInstance3D = scene.get_node(tag)
		art.owner = null
		scene.remove_child(art)
		var drawer := Drawer.new()
		add_child(drawer)
		drawer.install(id,art,_trim)
		drawers.append(drawer)
	scene.free()
	reset()


func reset() -> void:
	_active.clear()
	lane = -1
	cracks = 0
	gone = 0
	holes = 0
	for drawer in drawers:
		drawer.restore()
	hub.set_instance_shader_parameter(&"grow",.0)
	hub.set_instance_shader_parameter(&"glow",Vector4.ZERO)


func advance(dt: float) -> void:
	for i in range(_active.size()-1,-1,-1):
		var drawer := _active[i]
		if drawer.step(dt):
			gone += 1
			holes |= 1 << drawer.id
			released.emit(drawer.id, drawer.rest.origin, drawer.out)
		if drawer.state == Condition.LOST:
			_active.remove_at(i)


func mark(id: int, delay: float) -> bool:
	var drawer := drawers[id]
	if drawer.state != Condition.SAFE or id == lane:
		return false
	# Leave a clear path out for the under-hanging tassels.
	if id < MID and not outside_clear():
		return false
	drawer.mark(delay)
	_active.append(drawer)
	cracks += 1
	cracking.emit(id)
	return true


func outside_clear() -> bool:
	for i in range(MID,ALL):
		if drawers[i].state < Condition.DROPPING or drawers[i].position.y > -6.:
			return false
	return true


func light(id: int, amount: float, elapsed := .0) -> void:
	if lane >= 0 and id != lane:
		drawers[lane].highlight(.0)
	lane = id
	var lead := Vector4.ZERO
	if lane>=0:
		drawers[lane].highlight(amount)
		var dir := drawers[lane].out
		lead = Vector4(dir.x,dir.z,elapsed,amount)
	hub.set_instance_shader_parameter(&"glow",lead)
	hub.set_instance_shader_parameter(&"grow",amount)


static func polar(heading: float, radius: float) -> Vector3:
	return Vector3(sin(heading)*radius,0.,cos(heading)*radius)


static func number(at: Vector3, outer := false) -> int:
	var n := OUTER if outer else MID
	return (MID if outer else 0) + posmod(roundi(atan2(at.x,at.z)*n/TAU),n)


func nearest_lane(aim: Vector3) -> int:
	var best := -INF
	var slot := -1
	var dir := aim.slide(Vector3.UP).normalized()
	for i in MID:
		var pad := drawers[i]
		if pad.state != Condition.SAFE:
			continue
		var score := pad.out.dot(dir)
		if score>best:
			best = score
			slot = i
	return slot


func present(at: Vector3, ahead := .0) -> bool:
	var r := at.x*at.x + at.z*at.z
	if r <= HUB*HUB:
		return true
	if r > LIP*LIP:
		return false
	return drawers[number(at,r > BAND*BAND)].available(ahead)


func safe(at: Vector3, ahead := 1., margin := STAY) -> bool:
	var r := at.slide(Vector3.UP).length()
	if r > LIP-margin or r < BLOCK+margin or not present(at,ahead):
		return false
	if cracks == 0 or r < HUB-margin:
		return true
	for side: Vector3 in [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]:
		if not present(at + side*margin, ahead):
			return false
	return true


## A constant-radius route round the centre. Only the last metres of
## an approach use a drawer, so a missing wedge cannot divide the team.
func step_to(from: Vector3, goal: Vector3) -> Vector3:
	var start := from.slide(Vector3.UP)
	var end := goal.slide(Vector3.UP)
	var path := Geometry3D.get_closest_point_to_segment(Vector3.ZERO,start,end)
	var direct := path.length() > BLOCK+.68
	if direct and cracks:
		var steps := ceili(start.distance_to(end)/.29)
		for n in range(1,steps+1):
			if not safe(start.lerp(end,float(n)/steps),1.,STAY+.147):
				direct = false
				break
	if direct:
		return goal
	var radius := start.length()
	var first := atan2(start.x,start.z)
	var last := atan2(end.x,end.z)
	if radius > HUB+.58:
		return polar(first,ROAD)
	if absf(angle_difference(first,last)) < .166:
		return goal
	# A fresh tangent on each step converges on ROAD*cos(step).
	# Keep that orbit well outside the collision radius plus one body.
	return polar(rotate_toward(first,last,.41),ROAD)
