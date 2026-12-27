class_name DeckStation
extends Node3D
## Everything fixed to a gunwale points local +Z over the rail. The
## working side of the machine and its floor tell are inboard.

enum Sign { NONE, SEAL, FIRE, SHELL, SHARK }
enum Lamp { TEAL, GOLD, RED, DARK }

const ORDERS := "res://adventure/bay/orders.gdshader"
const BEACON := "res://adventure/bay/station_lamp.gdshader"
var id := -1
var side := 1
var target := StrikeTarget.new()
var sign_kind := Sign.NONE
var glass: MeshInstance3D
var tell: MeshInstance3D
var _lit := -1
var _flash := -1.
var _progress := -1.
var _glass: ShaderMaterial
var _base: ShaderMaterial


func install(slot: int, at: Vector3, radius: float) -> void:
	id = slot
	side = int(signf(at.z))
	position = at
	rotation.y = PI if side < 0 else .0
	add_child(target)
	target.name = "Handle"
	var badge := PlaneMesh.new()
	badge.size = Vector2.ONE*radius*2.
	badge.subdivide_width = 27
	_base = ShaderMaterial.new()
	_base.shader = load(ORDERS)
	_base.set_shader_parameter(&"station",Vector2(at.x,side))
	_base.render_priority = 2
	tell = Trinkets.mount(self,badge,Vector3(0.,.034,-1.29),_base,false)
	tell.name = "Order"
	tell.visible = false
	tell.set_instance_shader_parameter(&"heat",0.)
	tell.set_instance_shader_parameter(&"warn",0.)
	tell.set_instance_shader_parameter(&"ring",0.)
	tell.set_instance_shader_parameter(&"grow",0.)


func light_on(item: MeshInstance3D, key: String) -> void:
	glass = item
	for i in item.mesh.get_surface_count():
		var material := item.mesh.surface_get_material(i)
		if material.resource_name.ends_with(key):
			_glass = ShaderMaterial.new()
			_glass.shader = load(BEACON)
			item.set_surface_override_material(i,_glass)
			return
	assert(false,"A station is missing its signal light")


func porch(stand_off := 1.46) -> Vector3:
	return to_global(Vector3(0.,.02,-stand_off))


func distance(who: Fighter) -> float:
	var p := to_local(who.global_position)
	if p.y < -.56 or p.y > 1.66:
		return INF
	return Vector2(p.x,p.z).length()


func mark(kind: Sign, amount := 0., clock := 0.) -> void:
	if kind != sign_kind:
		sign_kind = kind
		tell.visible = kind != Sign.NONE
		tell.set_instance_shader_parameter(&"heat",float(kind))
		tell.set_instance_shader_parameter(&"warn",1. if kind == Sign.SHARK else .0)
		tell.position.z = -1.38 if kind == Sign.FIRE else -1.29
	if kind != Sign.NONE:
		tell.set_instance_shader_parameter(&"grow",clock)
		if amount != _progress:
			_progress = amount
			tell.set_instance_shader_parameter(&"ring",amount)


func light(kind: Lamp, strength: float) -> void:
	if _lit != kind:
		_lit = kind
		glass.set_instance_shader_parameter(&"heat",float(kind))
	if strength != _flash:
		_flash = strength
		glass.set_instance_shader_parameter(&"warn",strength)
