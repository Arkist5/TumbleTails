class_name SnowBall
extends StrikeTarget
## Walk into it to roll it. It grows. A fist sends it flying, and anything
## as big as a plushie can scoop one up. Moves by its own rules at 120 Hz.

enum State { AWAY, LOBBED, FREE }

const SMALL := .5
const GIANT := 1.28
const MOST := 1.36
const SCOOP := 1.0
## As far as one grows with nobody pushing.
const LOOSE := 1.1
## From here to the edge a loose ball rolls back.
const BANK := 10.6

var state := State.AWAY
var radius := SMALL
var flow := Vector3.ZERO
## Seconds since a fist sent it. While hot, it can hurt the yeti.
var hot := .0
var sender: Fighter
var rider: Fighter
## Who rolled it last, and how long they stay safe from their own snowball.
var keeper: Fighter
var kept := .0
var ride := .0
var wriggle := .0
var wait := .0
var from := Vector3.ZERO
var goal := Vector3.ZERO
var age := .0
var flight := 1.
var body: MeshInstance3D
var mark: MeshInstance3D
var _shape := SphereShape3D.new()
var _spin := Basis.IDENTITY


func build(stage: Node3D, mesh: Mesh, ink: Material) -> void:
	var part := CollisionShape3D.new()
	part.shape = _shape
	add_child(part)
	body = Trinkets.mount(self,mesh,Vector3.ZERO,ink)
	mark = RoyalInsignia.seal(stage,RoyalInsignia.Shape.WISH,Vector2.ONE*3.84)
	vanish(.0)


func vanish(delay: float) -> void:
	state = State.AWAY
	wait = delay
	rider = null
	sender = null
	keeper = null
	kept = .0
	hot = .0
	flow = Vector3.ZERO
	visible = false
	enabled = false
	collision_layer = 0
	mark.hide()


func lob(origin: Vector3, spot: Vector3, seconds: float, size := SMALL) -> void:
	vanish(.0)
	state = State.LOBBED
	from = origin
	goal = spot
	flight = seconds
	age = .0
	radius = size
	visible = true
	position = origin
	mark.position = spot+Vector3.UP*.06
	dress()
	reset_physics_interpolation()


func settle(push := Vector3.ZERO) -> void:
	state = State.FREE
	position = Vector3(position.x,radius,position.z)
	flow = push
	visible = true
	enabled = true
	collision_layer = Layers.PROP
	mark.hide()
	dress()


func giant() -> bool:
	return radius>=GIANT


func arriving() -> float:
	return flight-age if state==State.LOBBED else INF


func fly(dt: float) -> bool:
	age += dt
	var u := clampf(age/flight,.0,1.)
	position = from.lerp(goal+Vector3.UP*radius,u)+Vector3.UP*4.*u*(1.-u)*4.3
	_spin = Basis(Vector3(.8,.2,.5).normalized(),dt*7.)*_spin
	RoyalInsignia.stamp(mark,Vector4(FlurryMove.SPLAT,.0,.0,.0),0,u,.0)
	dress()
	return age>=flight


## Returns true when it has bumped into the bank.
func roll(dt: float, pull: Vector3, edge: float) -> bool:
	hot = maxf(.0,hot-dt)
	kept = maxf(.0,kept-dt)
	flow += pull*dt
	# The snowy bank slopes back towards the middle.
	var out_by := position.slide(Vector3.UP).length()-BANK
	if out_by>.0 and hot<=.0:
		flow -= position.slide(Vector3.UP).normalized()*minf(out_by,2.6)*3.4*dt
	flow *= exp(-dt*(.32 if hot>.0 else .85))
	if flow.length_squared()<.0025 and pull==Vector3.ZERO:
		flow = Vector3.ZERO
		return false
	var step := flow*dt
	position += step
	var bumped := false
	var flat := position.slide(Vector3.UP)
	var limit := edge-radius*.55
	if flat.length()>limit:
		var out := flat.normalized()
		position = out*limit
		var into := flow.dot(out)
		if into>.0:
			flow -= out*into*1.52
			bumped = into>3.
	position.y = radius
	if step.length_squared()>.0:
		_spin = (Basis(Vector3.UP.cross(step.normalized()),step.length()/radius)*_spin).orthonormalized()
	dress()
	return bumped


func pack(distance: float) -> bool:
	var before := giant()
	radius = minf(MOST,radius+distance*.056)
	return giant() and not before


func dress() -> void:
	_shape.radius = radius
	body.basis = _spin.scaled_local(Vector3.ONE*radius)
	body.set_instance_shader_parameter(&"whole",rider!=null)
